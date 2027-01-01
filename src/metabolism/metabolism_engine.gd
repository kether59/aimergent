# AIMERGENT M1 — Moteur métabolique (03 §2.D, 03 §6 ; 05 §6.2 ; 01 T-06 à T-08).
#
# Périmètre de cette version : compute_xi_max, build_request (demande individuelle) et compute_productions
# (production par allocation, 03 §2.D). Hors périmètre : build_requests (dépend d'Organism, non implémenté),
# allocation concurrentielle (ResourceAllocator), consommation, énergie, cycle.
#
# Fonctions pures : aucune modification de la cellule ni de la réaction. Aucun clamp, aucune tolérance :
# une valeur invalide ou un intermédiaire non fini produit une erreur catégorisée.
#
# Précondition : la réaction doit avoir été validée par ReactionValidator (03 §2.B). Ce moteur ne
# revalide pas l'unicité des substances dans les réactifs (interdite par le validateur, test
# test_reaction_validator.gd), ni la déclaration des substances (nécessite le registre).

class_name MetabolismEngine
extends RefCounted


## Avancement maximal ξ_max(i,r) en UR/cycle (05 §6.2).
## limite_debit = 0 -> 0 (aucune division). Sinon ξ_max = min(limite_debit, min_s Q(s) / a(s)),
## où Q(s) est le stock exploitable de s dans la cellule (0 si la clé est absente, 05 §5 point 3).
## Les produits n'entrent pas dans le calcul.
##
## Catégories d'erreur :
##   INVALID_VALUE     : réaction nulle ; limite de débit invalide ; coefficient non fini.
##   INVALID_CELL      : cellule nulle.
##   INVALID_CONFIG    : aucun réactif ; entrée de réactif mal formée ; coefficient ≤ 0 ; identifiant de substance < 1 (arbitrage M-B.2).
##   INVALID_TYPE      : identifiant de substance non entier ; coefficient non numérique.
##   INVARIANT_VIOLATION : stock enregistré dans la cellule négatif, NaN ou infini (jamais corrigé).
##   NUMERIC_OVERFLOW  : quotient Q / a non fini.
func compute_xi_max(reaction: MetabolicReaction, cell: Cell) -> OpResult:
	if reaction == null:
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "réaction nulle")
	if cell == null:
		return OpResult.error(OpResult.ErrorCategory.INVALID_CELL, "cellule nulle")
	var rid: int = reaction.reaction_id

	if not is_finite(reaction.limite_debit) or reaction.limite_debit < 0.0:
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "limite_debit non finie ou négative (réaction %d)" % rid)
	if reaction.reactants.is_empty():
		return OpResult.error(OpResult.ErrorCategory.INVALID_CONFIG, "aucun réactif (réaction %d)" % rid)

	# Validation de forme et de valeur de chaque réactif, avant tout accès au dictionnaire de stocks.
	for entry: Variant in reaction.reactants:
		if typeof(entry) != TYPE_ARRAY or (entry as Array).size() != 2:
			return OpResult.error(OpResult.ErrorCategory.INVALID_CONFIG, "entrée de réactif mal formée (réaction %d)" % rid)
		var sid: Variant = (entry as Array)[0]
		if typeof(sid) != TYPE_INT:
			return OpResult.error(OpResult.ErrorCategory.INVALID_TYPE, "identifiant de substance non entier (réaction %d)" % rid)
		if int(sid) < 1:
			return OpResult.error(OpResult.ErrorCategory.INVALID_CONFIG, "identifiant de substance inférieur à 1 (réaction %d)" % rid)
		var coef: Variant = (entry as Array)[1]
		if typeof(coef) != TYPE_FLOAT and typeof(coef) != TYPE_INT:
			return OpResult.error(OpResult.ErrorCategory.INVALID_TYPE, "coefficient non numérique (réaction %d)" % rid)
		# Catégories par contexte (arbitrage M-B.1) : valeur non finie = INVALID_VALUE (03 §2.B) ;
		# coefficient ≤ 0 dans une réaction = INVALID_CONFIG.
		if not is_finite(float(coef)):
			return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "coefficient non fini (réaction %d)" % rid)
		if float(coef) <= 0.0:
			return OpResult.error(OpResult.ErrorCategory.INVALID_CONFIG, "coefficient non strictement positif (réaction %d)" % rid)

	# Réaction inactive : aucune lecture de stock, aucune division.
	if reaction.limite_debit == 0.0:
		return OpResult.ok(0.0)

	var xi_max: float = reaction.limite_debit
	for entry: Variant in reaction.reactants:
		var sid: int = (entry as Array)[0]
		var coef: float = float((entry as Array)[1])
		# Absence de clé = 0 UQS (05 §5 point 3). Un stock enregistré corrompu n'est jamais ramené à zéro.
		var stock: float = float(cell.substances.get(sid, 0.0))
		if not is_finite(stock) or stock < 0.0:
			return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock enregistré invalide (substance %d, réaction %d)" % [sid, rid])
		var reading: OpResult = EnvironmentGrid.read_stock(stock)
		if reading.is_error():
			# Non atteignable après la vérification ci-dessus ; erreur explicite, sans propager INVALID_VALUE.
			return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "lecture de stock refusée (substance %d, réaction %d)" % [sid, rid])
		var exploitable: float = (reading.get_value() as StockReading).exploitable
		var ratio: float = exploitable / coef
		if not is_finite(ratio):
			return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "quotient Q/a non fini (réaction %d, substance %d)" % [rid, sid])
		xi_max = minf(xi_max, ratio)
	return OpResult.ok(xi_max)


## Demande réactionnelle individuelle (03 §6 ; 02 §3.8 ; 05 §6.2).
## Valeur de succès : ReactionRequest. xi_max est calculé par compute_xi_max (non dupliqué) ;
## required_quantity = xi_max × coefficient pour chaque réactif. Aucune mutation de la cellule ni de la réaction.
##
## Catégories d'erreur :
##   INVALID_VALUE     : réaction nulle (comme compute_xi_max).
##   INVALID_CELL      : tableau de cellules nul, ou cellule nulle à l'indice demandé.
##   INVALID_CELL      : cell_id hors plage lors du lookup (arbitrage M-B.1).
##   NUMERIC_OVERFLOW  : xi_max × coefficient non fini.
##   Toute autre erreur de compute_xi_max est propagée telle quelle (03 §1.1).
func build_request(organism_id: int, reaction: MetabolicReaction, cell_id: int, cells: Array[Cell]) -> OpResult:
	if reaction == null:
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "réaction nulle")
	if cells == null:
		return OpResult.error(OpResult.ErrorCategory.INVALID_CELL, "tableau de cellules nul")
	if cell_id < 0 or cell_id >= cells.size():
		return OpResult.error(OpResult.ErrorCategory.INVALID_CELL, "cell_id hors plage (%d)" % cell_id)
	var cell: Cell = cells[cell_id]
	if cell == null:
		return OpResult.error(OpResult.ErrorCategory.INVALID_CELL, "cellule nulle à l'indice %d" % cell_id)

	var xi_result: OpResult = compute_xi_max(reaction, cell)
	if xi_result.is_error():
		return xi_result
	var xi_max: float = xi_result.get_value()

	var request := ReactionRequest.new(organism_id, reaction.reaction_id, cell_id, xi_max)
	for entry: Variant in reaction.reactants:
		var sid: int = (entry as Array)[0]
		var coef: float = float((entry as Array)[1])
		var required: float = xi_max * coef
		if not is_finite(required):
			return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "quantité demandée non finie (réaction %d, substance %d)" % [reaction.reaction_id, sid])
		request.reactants.append(ReactantDemand.new(sid, coef, required))
	return OpResult.ok(request)


## Production effective par cellule (03 §2.D ; CR-04, CR-13, CR-14 ; D6, D9).
## Valeur de succès : Dictionary imbriqué non typé, cell_id -> substance_id -> quantité produite (float).
## Chaque allocation contribue xi_effective × coefficient à chaque produit de sa réaction.
## Ordre : copie triée par (cell_id, organism_id, reaction_id), puis produits dans l'ordre de reaction.products.
## L'ordre d'entrée n'influe pas sur le résultat. Aucune mutation de result, des allocations, des réactions
## ni de reactions_by_id ; en cas d'erreur, aucun résultat partiel n'est retourné.
## Aucune consommation, aucun stock lu ou écrit.
##
## Catégories d'erreur :
##   INVALID_CONFIG      : réaction absente ; clé de reactions_by_id ≠ reaction.reaction_id ;
##                         produit mal formé ; identifiant de substance < 1 ; coefficient ≤ 0.
##   INVALID_TYPE        : identifiant de substance non entier ; coefficient non numérique.
##   INVALID_VALUE       : coefficient non fini.
##   INVARIANT_VIOLATION : result nul ; allocation nulle ; xi_effective négatif, NaN ou infini (jamais corrigé).
##                         AllocationResult est un résultat interne de confiance (D9) : ces cas sont une incohérence, non une requête invalide.
##   NUMERIC_OVERFLOW    : produit xi × coefficient non fini ; somme cumulée non finie.
func compute_productions(result: AllocationResult, reactions_by_id: Dictionary[int, MetabolicReaction]) -> OpResult:
	if result == null:
		return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "résultat d'allocation nul")
	# Vérification des nuls avant tri : le comparateur ne sait pas traiter une entrée nulle.
	for alloc: ReactionAllocation in result.allocations:
		if alloc == null:
			return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "allocation nulle")

	var ordered: Array[ReactionAllocation] = result.allocations.duplicate()
	ordered.sort_custom(_is_before_allocation)

	var produced: Dictionary = {}
	for alloc: ReactionAllocation in ordered:
		var rid: int = alloc.reaction_id
		if not reactions_by_id.has(rid):
			return OpResult.error(OpResult.ErrorCategory.INVALID_CONFIG, "réaction absente de la configuration (réaction %d)" % rid)
		var reaction: MetabolicReaction = reactions_by_id[rid]
		if reaction == null or reaction.reaction_id != rid:
			return OpResult.error(OpResult.ErrorCategory.INVALID_CONFIG, "clé et reaction_id incohérents (réaction %d)" % rid)

		var xi: float = alloc.xi_effective
		if not is_finite(xi) or xi < 0.0:
			return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "xi_effective invalide (réaction %d)" % rid)

		for entry: Variant in reaction.products:
			if typeof(entry) != TYPE_ARRAY or (entry as Array).size() != 2:
				return OpResult.error(OpResult.ErrorCategory.INVALID_CONFIG, "entrée de produit mal formée (réaction %d)" % rid)
			var sid_value: Variant = (entry as Array)[0]
			if typeof(sid_value) != TYPE_INT:
				return OpResult.error(OpResult.ErrorCategory.INVALID_TYPE, "identifiant de substance non entier (réaction %d)" % rid)
			var sid: int = sid_value
			if sid < 1:
				return OpResult.error(OpResult.ErrorCategory.INVALID_CONFIG, "identifiant de substance inférieur à 1 (réaction %d)" % rid)
			var coef_value: Variant = (entry as Array)[1]
			if typeof(coef_value) != TYPE_FLOAT and typeof(coef_value) != TYPE_INT:
				return OpResult.error(OpResult.ErrorCategory.INVALID_TYPE, "coefficient non numérique (réaction %d)" % rid)
			var coef: float = float(coef_value)
			if not is_finite(coef):
				return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "coefficient non fini (réaction %d)" % rid)
			if coef <= 0.0:
				return OpResult.error(OpResult.ErrorCategory.INVALID_CONFIG, "coefficient non strictement positif (réaction %d)" % rid)

			var p: float = xi * coef
			if not is_finite(p):
				return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "produit non fini (réaction %d, substance %d)" % [rid, sid])
			if not produced.has(alloc.cell_id):
				produced[alloc.cell_id] = {}
			var cell_map: Dictionary = produced[alloc.cell_id]
			var total: float = float(cell_map.get(sid, 0.0)) + p
			if not is_finite(total):
				return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "somme cumulée non finie (cellule %d, substance %d)" % [alloc.cell_id, sid])
			cell_map[sid] = total
	return OpResult.ok(produced)


# Ordre canonique : cell_id, puis organism_id, puis reaction_id. Triplets uniques (contrat de ResourceAllocator).
static func _is_before_allocation(a: ReactionAllocation, b: ReactionAllocation) -> bool:
	if a.cell_id != b.cell_id:
		return a.cell_id < b.cell_id
	if a.organism_id != b.organism_id:
		return a.organism_id < b.organism_id
	return a.reaction_id < b.reaction_id
