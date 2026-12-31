# AIMERGENT M1 — Allocation concurrente des ressources (03 §2.E, §6 ; 05 §6.2 à §6.7 ; 01 §9.3).
#
# Fonction pure : lecture des cellules et des demandes uniquement. Aucune mutation, aucun état interne.
# Aucune écriture dans Cell.substances (commit_reactions n'est pas implémenté ici).
#
# Données de référence : xi_max et coefficient. La demande d(r,s) = xi_max × coefficient est RECALCULÉE ici
# (05 §6.2) ; ReactantDemand.required_quantity est informatif et n'est jamais lu (arbitrage M-B.1, option c).
#
# Algorithme (05 §6.3 à §6.6) pour chaque couple (cell_id, substance_id) :
#   D = somme des d(r,s) (ordre canonique cell_id, organism_id, reaction_id) ;
#   Q = stock exploitable lu (EnvironmentGrid.read_stock) ; f = 0 si D = 0, 1 si D ≤ Q, Q/D sinon.
# Pour chaque demande : xi_alloué = xi_max × f ; xi_effectif = min des xi_alloué sur les réactifs.
# Consommation : C = xi_effectif × coefficient ; C_total = somme des consommations.
#
# Recalage numérique (arbitrages M-B.1 et M-B.2) : si C_total(c,s) > Q(c,s) après un calcul complet, le facteur f(c,s)
# est réduit (reduce_factor), puis tout le calcul est refait. Un facteur ne croît jamais ; réduire un facteur ne peut
# jamais augmenter une consommation (monotonie des opérations arrondies). Le nombre de passes est borné par pass_bound.
# La sortie n'est acceptée que si C_total ≤ Q est vérifié exactement. Échec de la borne : INVARIANT_VIOLATION, jamais un succès.

class_name ResourceAllocator
extends RefCounted


## Réduction stricte d'un facteur d'allocation f ≥ 0 (recalage, 05 §6.5).
## - f normal (f ≥ 2^-1022) : f × (1 - 2^-52). Le produit exact f - f·2^-52 est au moins à un ulp sous f ;
##   l'arrondi au plus proche ne peut donc pas revenir à f.
## - f subnormal : f - 2^-1074. La soustraction est exacte (écart constant dans la plage subnormale) : un pas exact.
## - f = 0 : 0 (aucune réduction possible, et aucune nécessaire : une consommation nulle respecte Q ≥ 0).
## Contrat : pour tout f > 0, reduce_factor(f) < f.
static func reduce_factor(f: float) -> float:
	if f <= 0.0:
		return 0.0
	if f >= pow(2.0, -1022.0):
		return f * (1.0 - pow(2.0, -52.0))
	return f - pow(2.0, -1074.0)


## Borne opérationnelle de passes de recalage : max sur les couples (cellule, substance) de 2·N + 4, avec N le nombre de réactifs
## touchant le couple. Ce n'est pas une preuve générale de convergence : au dépassement, l'erreur est INVARIANT_VIOLATION. Justification : l'erreur relative d'arrondi d'une consommation est de l'ordre de (2N+3)·2^-53 ;
## chaque réduction abaisse le facteur d'environ 2·2^-53 ; il faut donc environ N+2 réductions. La borne en prend le double.
## Les demandes doivent avoir été validées avant appel.
static func pass_bound(requests: Array[ReactionRequest]) -> int:
	var counts: Dictionary[Vector2i, int] = {}
	for req: ReactionRequest in requests:
		for d: ReactantDemand in req.reactants:
			var key := Vector2i(req.cell_id, d.substance_id)
			counts[key] = counts.get(key, 0) + 1
	var bound: int = 0
	for key: Vector2i in counts:
		bound = maxi(bound, 2 * counts[key] + 4)
	return bound


## Résout simultanément les demandes d'un cycle (03 §6), avec la borne calculée par pass_bound.
## Valeur de succès : AllocationResult. Liste vide : succès avec résultat vide.
##
## Catégories d'erreur (contexte « demande déjà construite », arbitrages M-B.1 et M-B.2) :
##   INVALID_REQUEST     : demande nulle, sans réactif, réactif nul, réactif ou demande dupliqué, cell_id hors plage,
##                         xi_max négatif ou non fini, coefficient NaN, infini ou ≤ 0, identifiant de substance < 1.
##   INVALID_CELL        : cellule nulle dans le tableau.
##   INVALID_TYPE        : identifiant de substance non entier (inatteignable : champ typé int).
##   INVARIANT_VIOLATION : stock enregistré négatif, NaN ou infini ; C_total > Q non résorbé dans la borne.
##   NUMERIC_OVERFLOW    : somme, produit ou facteur non fini.
func resolve_concurrent(requests: Array[ReactionRequest], cells: Array[Cell]) -> OpResult:
	return _resolve(requests, cells, -1)


## Variante de test : même algorithme avec une borne de passes imposée (≥ 0). Ne doit pas être appelée en production.
## max_passes = 0 : tout dépassement de C_total est refusé. Résultat sinon identique à resolve_concurrent.
func _resolve_bounded(requests: Array[ReactionRequest], cells: Array[Cell], max_passes: int) -> OpResult:
	return _resolve(requests, cells, max_passes)


func _resolve(requests: Array[ReactionRequest], cells: Array[Cell], max_passes: int) -> OpResult:
	if requests == null:
		return OpResult.error(OpResult.ErrorCategory.INVALID_REQUEST, "liste de demandes nulle")
	if cells == null:
		return OpResult.error(OpResult.ErrorCategory.INVALID_CELL, "tableau de cellules nul")
	for req: ReactionRequest in requests:
		if req == null:
			return OpResult.error(OpResult.ErrorCategory.INVALID_REQUEST, "demande nulle")

	# Copie triée : l'entrée n'est jamais modifiée. Tri canonique (cell_id, organism_id, reaction_id).
	var sorted: Array[ReactionRequest] = requests.duplicate()
	sorted.sort_custom(_is_before)

	var check: OpResult = _validate(sorted, cells)
	if check.is_error():
		return check
	var limit: int = max_passes if max_passes >= 0 else pass_bound(sorted)
	return _allocate(sorted, cells, limit)


func _allocate(sorted: Array[ReactionRequest], cells: Array[Cell], max_passes: int) -> OpResult:
	# Lecture des stocks : une fois par couple (cell_id, substance_id) demandé.
	var stock_q: Dictionary[Vector2i, float] = {}
	var stock_n: Dictionary[Vector2i, float] = {}
	for req: ReactionRequest in sorted:
		for d: ReactantDemand in req.reactants:
			var key := Vector2i(req.cell_id, d.substance_id)
			if stock_q.has(key):
				continue
			var read: OpResult = _read(cells[req.cell_id], d.substance_id)
			if read.is_error():
				return read
			var reading: StockReading = read.get_value() as StockReading
			stock_q[key] = reading.exploitable
			stock_n[key] = reading.neutralized

	# Agrégation D(c,s) à partir de d = xi_max × coefficient (recalculée), dans l'ordre canonique.
	var demand: Dictionary[Vector2i, float] = {}
	for req: ReactionRequest in sorted:
		for d: ReactantDemand in req.reactants:
			var key := Vector2i(req.cell_id, d.substance_id)
			var amount: float = req.xi_max * d.coefficient
			if not is_finite(amount):
				return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "demande xi_max × coefficient non finie (réaction %d, substance %d)" % [req.reaction_id, d.substance_id])
			var total: float = demand.get(key, 0.0) + amount
			if not is_finite(total):
				return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "agrégation non finie (cellule %d, substance %d)" % [req.cell_id, d.substance_id])
			demand[key] = total

	# Facteur de disponibilité f(c,s) (05 §6.3) : pas de division si D = 0.
	var factors: Dictionary[Vector2i, float] = {}
	for key: Vector2i in demand:
		var d_total: float = demand[key]
		var q: float = stock_q[key]
		if d_total == 0.0:
			factors[key] = 0.0
		elif d_total <= q:
			factors[key] = 1.0
		else:
			factors[key] = q / d_total
			if not is_finite(factors[key]):
				return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "facteur de disponibilité non fini (cellule %d, substance %d)" % [key.x, key.y])

	# Passes de calcul complet, avec recalage explicite des seuls facteurs qui violent C_total ≤ Q.
	var xi_effective: Array[float] = []
	var consumed: Dictionary[Vector2i, float] = {}
	var iteration: int = 0
	while true:
		var pass_result: OpResult = _pass(sorted, factors, xi_effective, consumed)
		if pass_result.is_error():
			return pass_result
		var violated: Array[Vector2i] = []
		for key: Vector2i in consumed:
			if consumed[key] > stock_q[key]:
				violated.append(key)
		if violated.is_empty():
			break
		if iteration >= max_passes:
			return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "consommation supérieure au stock non résorbée après %d recalages (cellule %d, substance %d)" % [max_passes, violated[0].x, violated[0].y])
		for key: Vector2i in violated:
			var previous: float = factors[key]
			var reduced: float = reduce_factor(previous)
			if not (reduced < previous):
				return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "recalage sans progression (cellule %d, substance %d)" % [key.x, key.y])
			factors[key] = reduced
		iteration += 1

	# Construction du résultat (aucune écriture dans les cellules).
	var result := AllocationResult.new()
	for i in sorted.size():
		var req: ReactionRequest = sorted[i]
		result.allocations.append(ReactionAllocation.new(req.organism_id, req.reaction_id, req.cell_id, xi_effective[i]))
	for key: Vector2i in consumed:
		var cid: int = key.x
		var sid: int = key.y
		if not result.consumed_by_cell.has(cid):
			result.consumed_by_cell[cid] = {}
			result.neutralized_by_cell[cid] = {}
		result.consumed_by_cell[cid][sid] = consumed[key]
		result.neutralized_by_cell[cid][sid] = stock_n[key]
	return OpResult.ok(result)


# Une passe de calcul complet : avancements effectifs (05 §6.4) puis consommations agrégées (05 §6.6).
# Remplit xi_out et consumed_out (réinitialisés). Aucune lecture de stock, aucune écriture hors des sorties.
func _pass(sorted: Array[ReactionRequest], factors: Dictionary[Vector2i, float], xi_out: Array[float], consumed_out: Dictionary[Vector2i, float]) -> OpResult:
	xi_out.clear()
	consumed_out.clear()
	for key: Vector2i in factors:
		consumed_out[key] = 0.0
	for req: ReactionRequest in sorted:
		var xi: float = INF
		for d: ReactantDemand in req.reactants:
			var allocated: float = req.xi_max * factors[Vector2i(req.cell_id, d.substance_id)]
			if not is_finite(allocated):
				return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "avancement alloué non fini (réaction %d)" % req.reaction_id)
			xi = minf(xi, allocated)
		xi_out.append(xi)
	for i in sorted.size():
		var req: ReactionRequest = sorted[i]
		for d: ReactantDemand in req.reactants:
			var key := Vector2i(req.cell_id, d.substance_id)
			var c: float = xi_out[i] * d.coefficient
			if not is_finite(c):
				return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "consommation non finie (réaction %d, substance %d)" % [req.reaction_id, d.substance_id])
			var total: float = consumed_out[key] + c
			if not is_finite(total):
				return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "consommation totale non finie (cellule %d, substance %d)" % [req.cell_id, d.substance_id])
			consumed_out[key] = total
	return OpResult.ok_empty()


# Ordre canonique : cell_id, puis organism_id, puis reaction_id. Ne confère aucune priorité au calcul.
static func _is_before(a: ReactionRequest, b: ReactionRequest) -> bool:
	if a.cell_id != b.cell_id:
		return a.cell_id < b.cell_id
	if a.organism_id != b.organism_id:
		return a.organism_id < b.organism_id
	return a.reaction_id < b.reaction_id


# Validation de toutes les demandes, dans l'ordre canonique. Aucune donnée n'est modifiée.
# required_quantity n'est pas validé : il est ignoré (option c).
func _validate(sorted: Array[ReactionRequest], cells: Array[Cell]) -> OpResult:
	for i in sorted.size():
		var req: ReactionRequest = sorted[i]
		if i > 0 and not _is_before(sorted[i - 1], req) and not _is_before(req, sorted[i - 1]):
			return OpResult.error(OpResult.ErrorCategory.INVALID_REQUEST, "demande dupliquée (organisme %d, réaction %d, cellule %d)" % [req.organism_id, req.reaction_id, req.cell_id])
		if req.cell_id < 0 or req.cell_id >= cells.size():
			return OpResult.error(OpResult.ErrorCategory.INVALID_REQUEST, "cell_id hors plage (%d)" % req.cell_id)
		if cells[req.cell_id] == null:
			return OpResult.error(OpResult.ErrorCategory.INVALID_CELL, "cellule nulle à l'indice %d" % req.cell_id)
		if not is_finite(req.xi_max) or req.xi_max < 0.0:
			return OpResult.error(OpResult.ErrorCategory.INVALID_REQUEST, "xi_max négatif ou non fini (réaction %d)" % req.reaction_id)
		if req.reactants.is_empty():
			return OpResult.error(OpResult.ErrorCategory.INVALID_REQUEST, "aucun réactif (réaction %d)" % req.reaction_id)
		var seen: Dictionary[int, bool] = {}
		for d: ReactantDemand in req.reactants:
			if d == null:
				return OpResult.error(OpResult.ErrorCategory.INVALID_REQUEST, "réactif nul (réaction %d)" % req.reaction_id)
			if d.substance_id < 1:
				return OpResult.error(OpResult.ErrorCategory.INVALID_REQUEST, "identifiant de substance inférieur à 1 (réaction %d)" % req.reaction_id)
			if seen.has(d.substance_id):
				return OpResult.error(OpResult.ErrorCategory.INVALID_REQUEST, "réactif dupliqué (réaction %d, substance %d)" % [req.reaction_id, d.substance_id])
			seen[d.substance_id] = true
			if not is_finite(d.coefficient) or d.coefficient <= 0.0:
				return OpResult.error(OpResult.ErrorCategory.INVALID_REQUEST, "coefficient NaN, infini ou non strictement positif (réaction %d)" % req.reaction_id)
	return OpResult.ok_empty()


# Lecture d'un stock de cellule : absence = 0 UQS ; stock enregistré invalide = INVARIANT_VIOLATION.
func _read(cell: Cell, substance_id: int) -> OpResult:
	var stock: float = float(cell.substances.get(substance_id, 0.0))
	if not is_finite(stock) or stock < 0.0:
		return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock enregistré invalide (cellule %d, substance %d)" % [cell.cell_id, substance_id])
	var reading: OpResult = EnvironmentGrid.read_stock(stock)
	if reading.is_error():
		return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "lecture de stock refusée (cellule %d, substance %d)" % [cell.cell_id, substance_id])
	return reading
