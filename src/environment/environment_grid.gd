# AIMERGENT M1 — Opérations statiques sur la grille environnementale (03 §2.C, 01 §9.1).
#
# Périmètre de cette version :
#   - validation de la géométrie (T-18) ;
#   - indexation position -> cell_id (T-11, décision D : cell_id = x + nx·(y + ny·z)) ;
#   - renouvellement appliqué en fin de cycle (05 §7.3) ;
#   - vérification des invariants de stock (05 §5).
#
# read_stock : implémenté selon τ = 0 (ADR-0002) ; lecture pure, sans seuil de neutralisation.
# Hors périmètre (bloqué) : commit_reactions dépend des tolérances d'arrondi non fixées
# (05 §13, 01 §9.3) et de l'allocation (non implémentée).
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
