# AIMERGENT M1 — Opérations statiques sur la grille environnementale (03 §2.C, 01 §9.1).
#
# Périmètre de cette version :
#   - validation de la géométrie (T-18) ;
#   - indexation position -> cell_id (T-11, décision D : cell_id = x + nx·(y + ny·z)) ;
#   - renouvellement appliqué en fin de cycle (05 §7.3) ;
#   - vérification des invariants de stock (05 §5).
#
# read_stock : implémenté selon τ = 0 (ADR-0002) ; lecture pure, sans seuil de neutralisation.
# commit_reactions : implémenté selon le contrat 03 §2.C (CR-01 à CR-17, D1) ; sans tolérance ni clamp.
#
# Toutes les opérations sont statiques : aucun état interne. Une erreur ne modifie
# jamais les cellules (atomicité : calcul complet, puis écriture).

class_name EnvironmentGrid
extends RefCounted


# Valide la géométrie de l'environnement (01 §9.1, T-18).
static func validate_geometry(env: AquaticEnvironment) -> OpResult:
	if env == null:
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "environnement nul")
	if not _is_finite_vec3(env.world_min) or not _is_finite_vec3(env.world_max) or not _is_finite_vec3(env.grid_origin):
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "coordonnées non finies")
	if not is_finite(env.cell_size) or env.cell_size <= 0.0:
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "cell_size doit être fini et > 0")
	if env.grid_dims.x < 1 or env.grid_dims.y < 1 or env.grid_dims.z < 1:
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "grid_dims doit être ≥ 1 sur chaque axe")
	if not (env.world_min.x < env.world_max.x and env.world_min.y < env.world_max.y and env.world_min.z < env.world_max.z):
		return OpResult.error(OpResult.ErrorCategory.INVALID_CONFIG, "world_min doit être strictement inférieur à world_max")
	# Convention M1 (05 V2.6.0) : grid_origin = world_min exactement, composante par composante.
	# Comparaison float exacte, sans tolérance : Vector3 == utiliserait is_equal_approx.
	for axis: int in 3:
		if env.grid_origin[axis] != env.world_min[axis]:
			return OpResult.error(OpResult.ErrorCategory.INVALID_CONFIG, "grid_origin doit être égal à world_min (convention M1)")

	# Débordements intermédiaires (01 §9.1) : calcul en float 64 bits par composante, car
	# Vector3 est en float 32 bits et ne doit pas servir à détecter un débordement de cell_size.
	var grid_end: Array[float] = []
	for axis: int in 3:
		var span: float = float(env.grid_dims[axis]) * env.cell_size
		if not is_finite(span):
			return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "grid_dims × cell_size non fini")
		var end: float = env.grid_origin[axis] + span
		if not is_finite(end):
			return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "grid_origin + grid_dims × cell_size non fini")
		grid_end.append(end)

	for axis: int in 3:
		if grid_end[axis] < env.world_max[axis]:
			return OpResult.error(OpResult.ErrorCategory.INVALID_CONFIG, "la grille ne couvre pas world_max")
	return OpResult.ok_empty()


# Retourne le cell_id (int) de la cellule contenant la position p (01 §9.1).
# La position doit être finie et située dans [world_min, world_max] ; aucun clamp n'est appliqué.
static func cell_for_position(p: Vector3, env: AquaticEnvironment) -> OpResult:
	var geometry: OpResult = validate_geometry(env)
	if geometry.is_error():
		return geometry
	if not _is_finite_vec3(p):
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "position non finie")
	if not (p.x >= env.world_min.x and p.y >= env.world_min.y and p.z >= env.world_min.z \
			and p.x <= env.world_max.x and p.y <= env.world_max.y and p.z <= env.world_max.z):
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "position hors du volume aquatique")

	var ix: int = _clamped_index(p.x, env.grid_origin.x, env.cell_size, env.grid_dims.x)
	var iy: int = _clamped_index(p.y, env.grid_origin.y, env.cell_size, env.grid_dims.y)
	var iz: int = _clamped_index(p.z, env.grid_origin.z, env.cell_size, env.grid_dims.z)
	var cell_id: int = ix + env.grid_dims.x * (iy + env.grid_dims.y * iz)
	return OpResult.ok(cell_id)


# Applique le renouvellement de fin de cycle (05 §7.3) : renewal_rates[cell_id][substance_id] (UQS/cycle).
# Validation complète avant toute écriture ; un débordement abandonne le cycle sans modifier les cellules.
# L'existence des substance_id dans le registre est vérifiée avant le cycle (02 §8.2), pas ici.
# Godot 4.8 interdit les collections typées imbriquées : le dictionnaire interne est donc
# non typé et ses clés/valeurs sont vérifiées à l'exécution (type int, float fini ≥ 0).
static func apply_renewal(cells: Array[Cell], renewal_rates: Dictionary[int, Dictionary]) -> OpResult:
	# Phase 1 : validation complète, sans aucune mutation.
	for cell_id: int in renewal_rates:
		if cell_id < 0 or cell_id >= cells.size():
			return OpResult.error(OpResult.ErrorCategory.INVALID_CELL, "cell_id de renouvellement hors grille : %d" % cell_id)
		# Une cellule nulle ne doit jamais être déréférencée.
		if cells[cell_id] == null:
			return OpResult.error(OpResult.ErrorCategory.INVALID_CELL, "cellule nulle de renouvellement (cell_id %d)" % cell_id)
		var per_substance: Dictionary = renewal_rates[cell_id]
		for substance_id: Variant in per_substance:
			if typeof(substance_id) != TYPE_INT:
				return OpResult.error(OpResult.ErrorCategory.INVALID_TYPE, "substance_id de renouvellement non entier")
			if int(substance_id) < 1:
				return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "substance_id de renouvellement invalide (< 1)")
			var rate: Variant = per_substance[substance_id]
			if typeof(rate) != TYPE_FLOAT:
				return OpResult.error(OpResult.ErrorCategory.INVALID_TYPE, "taux de renouvellement non flottant")
			if not is_finite(rate) or rate < 0.0:
				return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "taux de renouvellement non fini ou négatif")

	# Phase 2 : calcul complet des nouvelles valeurs, sans écriture.
	var pending: Dictionary[int, Dictionary] = {}
	for cell_id: int in renewal_rates:
		var cell: Cell = cells[cell_id]
		var updated: Dictionary[int, float] = cell.substances.duplicate()
		var per_substance: Dictionary = renewal_rates[cell_id]
		for substance_id: int in per_substance:
			# Un stock existant invalide est une violation d'invariant : ni additionné, ni réécrit (05 §5).
			var current: float = float(updated.get(substance_id, 0.0))
			if not is_finite(current) or current < 0.0:
				return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock existant invalide avant renouvellement (cell_id %d, substance %d)" % [cell_id, substance_id])
			var new_value: float = current + float(per_substance[substance_id])
			if not is_finite(new_value):
				return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "stock non fini après renouvellement (cell_id %d)" % cell_id)
			updated[substance_id] = new_value
		pending[cell_id] = updated

	# Phase 3 : écriture, uniquement lorsque tout a été validé et calculé.
	for cell_id: int in pending:
		cells[cell_id].substances = pending[cell_id]
	return OpResult.ok_empty()


# Application des échanges métaboliques d'un cycle (03 §2.C ; CR-01 à CR-17 ; D1).
# Q_final = (Q − C) + P, pour chaque couple (cell_id, substance_id) de l'union des clés de consumed et produced.
# C ≤ Q est vérifié exactement sur le stock initial : un produit ne finance jamais une consommation du cycle.
# Aucun epsilon, aucun clamp. Une clé absente vaut 0 et n'est pas créée si le stock final reste nul.
#
# Valeur de succès : OpResult.ok(n), n = nombre de couples dont le stock final diffère exactement du stock
# initial ; OpResult.ok_empty() si n = 0. Ne jamais utiliser ok() sans valeur.
#
# Atomicité : toutes les validations et tous les calculs précèdent l'unique écriture. Une erreur ne modifie
# aucune cellule. Les dictionnaires d'entrée ne sont jamais modifiés.
#
# Catégories : INVALID_CELL (tableau nul, cellule nulle, cell_id hors plage) ; INVALID_TYPE (clé ou valeur de
# mauvais type) ; INVALID_VALUE (substance_id < 1) ; INVARIANT_VIOLATION (quantité négative ou non finie,
# stock initial invalide, consommation supérieure au stock, Q_final < 0) ; NUMERIC_OVERFLOW (Q − C ou Q_final
# non fini).
static func commit_reactions(cells: Array[Cell], consumed_by_cell: Dictionary[int, Dictionary], produced_by_cell: Dictionary[int, Dictionary]) -> OpResult:
	# Phase 1 : validation structurelle et numérique des deux dictionnaires, sans mutation.
	var touched: Dictionary = {}
	var check_consumed: OpResult = _validate_flows(cells, consumed_by_cell, touched)
	if check_consumed.is_error():
		return check_consumed
	var check_produced: OpResult = _validate_flows(cells, produced_by_cell, touched)
	if check_produced.is_error():
		return check_produced

	# Stock initial de chaque cellule touchée : fini et ≥ 0 (parcours trié, erreur déterministe).
	var touched_ids: Array[int] = []
	for cid_key: Variant in touched:
		touched_ids.append(cid_key)
	touched_ids.sort()
	for cid: int in touched_ids:
		for sid_key: int in cells[cid].substances:
			var stock: float = cells[cid].substances[sid_key]
			if not is_finite(stock) or stock < 0.0:
				return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock initial invalide (cell_id %d, substance %d)" % [cid, sid_key])

	# Phase 2 : calcul de tous les couples et de tous les stocks finaux, sans écriture.
	var pairs: Dictionary = {}
	for flows: Dictionary in [consumed_by_cell, produced_by_cell]:
		for cid_key: Variant in flows:
			var per_substance: Dictionary = flows[cid_key]
			for sid_key: Variant in per_substance:
				pairs[Vector2i(int(cid_key), int(sid_key))] = true
	var ordered: Array[Vector2i] = []
	for pair_key: Variant in pairs:
		ordered.append(pair_key)
	ordered.sort()

	var pending: Dictionary[int, Dictionary] = {}
	var changed: int = 0
	for pair: Vector2i in ordered:
		var cid: int = pair.x
		var sid: int = pair.y
		var cell: Cell = cells[cid]
		var q: float = float(cell.substances.get(sid, 0.0))
		var c: float = _flow_value(consumed_by_cell, cid, sid)
		var p: float = _flow_value(produced_by_cell, cid, sid)
		if c > q:
			return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "consommation supérieure au stock (cell_id %d, substance %d)" % [cid, sid])
		var remaining: float = q - c
		if not is_finite(remaining):
			return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "Q − C non fini (cell_id %d, substance %d)" % [cid, sid])
		var final_value: float = remaining + p
		if not is_finite(final_value):
			return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "stock final non fini (cell_id %d, substance %d)" % [cid, sid])
		if final_value < 0.0:
			return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock final négatif (cell_id %d, substance %d)" % [cid, sid])
		# Couple non modifié (y compris clé absente dont le stock final reste nul) : rien à publier.
		if final_value == q:
			continue
		if not pending.has(cid):
			pending[cid] = cell.substances.duplicate()
		var target: Dictionary = pending[cid]
		target[sid] = final_value
		changed += 1

	# Phase 3 : écriture unique, uniquement lorsque tous les couples ont été validés et calculés.
	var written: Array[int] = []
	for cid_key: Variant in pending:
		written.append(cid_key)
	written.sort()
	for cid: int in written:
		cells[cid].substances = pending[cid]
	if changed == 0:
		return OpResult.ok_empty()
	return OpResult.ok(changed)


# Valide un dictionnaire de flux (cell_id -> substance_id -> quantité) sans le modifier.
# Enregistre dans touched les cell_id rencontrés.
static func _validate_flows(cells: Array[Cell], flows: Dictionary, touched: Dictionary) -> OpResult:
	for cell_key: Variant in flows:
		if typeof(cell_key) != TYPE_INT:
			return OpResult.error(OpResult.ErrorCategory.INVALID_TYPE, "cell_id non entier dans un flux")
		var cid: int = cell_key
		if cid < 0 or cid >= cells.size():
			return OpResult.error(OpResult.ErrorCategory.INVALID_CELL, "cell_id hors grille : %d" % cid)
		if cells[cid] == null:
			return OpResult.error(OpResult.ErrorCategory.INVALID_CELL, "cellule nulle (cell_id %d)" % cid)
		var per_substance: Variant = flows[cell_key]
		if typeof(per_substance) != TYPE_DICTIONARY:
			return OpResult.error(OpResult.ErrorCategory.INVALID_TYPE, "flux par cellule non dictionnaire (cell_id %d)" % cid)
		for sid_key: Variant in per_substance:
			if typeof(sid_key) != TYPE_INT:
				return OpResult.error(OpResult.ErrorCategory.INVALID_TYPE, "substance_id non entier (cell_id %d)" % cid)
			if int(sid_key) < 1:
				return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "substance_id inférieur à 1 (cell_id %d)" % cid)
			var quantity: Variant = per_substance[sid_key]
			if typeof(quantity) != TYPE_FLOAT:
				return OpResult.error(OpResult.ErrorCategory.INVALID_TYPE, "quantité non flottante (cell_id %d, substance %d)" % [cid, int(sid_key)])
			if not is_finite(quantity) or quantity < 0.0:
				return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "quantité négative ou non finie (cell_id %d, substance %d)" % [cid, int(sid_key)])
		touched[cid] = true
	return OpResult.ok_empty()


# Quantité d'un couple dans un flux déjà validé ; absence = 0.
static func _flow_value(flows: Dictionary, cid: int, sid: int) -> float:
	if not flows.has(cid):
		return 0.0
	var per_substance: Dictionary = flows[cid]
	return float(per_substance.get(sid, 0.0))


# Lecture pure d'un stock par la politique de tolérance centralisée (03 §6, 03 §9.5 ; τ = 0, ADR-0002).
# Toute quantité strictement positive, finie et valide est exploitable (exploitable = stock_real,
# neutralized = 0). Un stock nul donne 0 exploitable.
# Valeur argument négative, NaN ou infinie : INVALID_VALUE (décision utilisateur, catégorie d'argument).
# Sans correction ni clamp. Un stock enregistré corrompu est traité par MetabolismEngine.compute_xi_max
# (INVARIANT_VIOLATION).
static func read_stock(stock: float) -> OpResult:
	if not is_finite(stock) or stock < 0.0:
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "valeur de stock invalide : négative, NaN ou infinie")
	return OpResult.ok(StockReading.new(stock, stock, 0.0))


# Vérifie que chaque stock est fini et ≥ 0 (05 §5). Ne corrige jamais une valeur.
static func verify_invariants(cells: Array[Cell]) -> OpResult:
	for cell: Cell in cells:
		if cell == null:
			return OpResult.error(OpResult.ErrorCategory.INVALID_CELL, "cellule nulle")
		for substance_id: int in cell.substances:
			var quantity: float = cell.substances[substance_id]
			if not is_finite(quantity) or quantity < 0.0:
				return OpResult.error(OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock invalide (cell_id %d, substance %d)" % [cell.cell_id, substance_id])
	return OpResult.ok_empty()


static func _is_finite_vec3(v: Vector3) -> bool:
	return is_finite(v.x) and is_finite(v.y) and is_finite(v.z)


static func _clamped_index(coord: float, origin: float, size: float, dim: int) -> int:
	var raw: float = floorf((coord - origin) / size)
	return int(clampf(raw, 0.0, float(dim - 1)))
