# AIMERGENT M1 — Tests de l'environnement : géométrie, indexation, renouvellement, invariants
# (production : src/data/aquatic_environment.gd, src/data/cell.gd, src/environment/environment_grid.gd)
# Référence : 01 §9.1, T-11, T-18 ; 02 §5.5 (cell_id) ; 05 §5 et §7.3 ; décision D (cell_id = x + nx·(y + ny·z)).
# Hors périmètre : read_stock, commit_reactions (bloqués par la politique de tolérance, 05 §13).
# Convention : expose `run_test(t: TestHarness)` et `expected_assertions()`.
# Chaque test construit ses propres objets : indépendant de l'ordre d'exécution.

class_name TestEnvironmentGrid
extends RefCounted


func run_test(t: TestHarness) -> void:
	_test_geometry(t)
	_test_cell_index(t)
	_test_renewal(t)
	_test_invariants(t)


func _test_geometry(t: TestHarness) -> void:
	# --- Géométrie valide de référence ---
	var base: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(0, 0, 0), 1.0, Vector3i(4, 2, 3))
	_expect_ok(t, EnvironmentGrid.validate_geometry(base), "géométrie valide acceptée")

	# --- T-18 : ordre des bornes ---
	var equal_axis: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 0), Vector3(0, 0, 0), 1.0, Vector3i(4, 2, 1))
	_expect_error(t, EnvironmentGrid.validate_geometry(equal_axis), OpResult.ErrorCategory.INVALID_CONFIG, "world_min = world_max sur un axe")

	var inverted: AquaticEnvironment = _make_env(Vector3(5, 0, 0), Vector3(4, 2, 3), Vector3(5, 0, 0), 1.0, Vector3i(4, 2, 3))
	_expect_error(t, EnvironmentGrid.validate_geometry(inverted), OpResult.ErrorCategory.INVALID_CONFIG, "world_min > world_max")

	# --- T-18 : origine de grille ≤ world_min ---
	var origin_inside: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(0.5, 0, 0), 1.0, Vector3i(4, 2, 3))
	_expect_error(t, EnvironmentGrid.validate_geometry(origin_inside), OpResult.ErrorCategory.INVALID_CONFIG, "grid_origin > world_min")

	# --- T-18 : couverture de la grille ---
	var not_covered: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(0, 0, 0), 1.0, Vector3i(3, 2, 3))
	_expect_error(t, EnvironmentGrid.validate_geometry(not_covered), OpResult.ErrorCategory.INVALID_CONFIG, "grille ne couvrant pas world_max")

	# --- T-18 : cell_size > 0 et fini ---
	var zero_size: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(0, 0, 0), 0.0, Vector3i(4, 2, 3))
	_expect_error(t, EnvironmentGrid.validate_geometry(zero_size), OpResult.ErrorCategory.INVALID_VALUE, "cell_size nul")

	var negative_size: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(0, 0, 0), -1.0, Vector3i(4, 2, 3))
	_expect_error(t, EnvironmentGrid.validate_geometry(negative_size), OpResult.ErrorCategory.INVALID_VALUE, "cell_size négatif")

	var nan_size: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(0, 0, 0), NAN, Vector3i(4, 2, 3))
	_expect_error(t, EnvironmentGrid.validate_geometry(nan_size), OpResult.ErrorCategory.INVALID_VALUE, "cell_size NaN")

	# --- T-18 : coordonnées finies ---
	var nan_min: AquaticEnvironment = _make_env(Vector3(NAN, 0, 0), Vector3(4, 2, 3), Vector3(0, 0, 0), 1.0, Vector3i(4, 2, 3))
	_expect_error(t, EnvironmentGrid.validate_geometry(nan_min), OpResult.ErrorCategory.INVALID_VALUE, "world_min NaN")

	var inf_max: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(INF, 2, 3), Vector3(0, 0, 0), 1.0, Vector3i(4, 2, 3))
	_expect_error(t, EnvironmentGrid.validate_geometry(inf_max), OpResult.ErrorCategory.INVALID_VALUE, "world_max infini")

	# --- T-18 : dimensions ≥ 1 ---
	var no_cells: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(0, 0, 0), 1.0, Vector3i(0, 2, 3))
	_expect_error(t, EnvironmentGrid.validate_geometry(no_cells), OpResult.ErrorCategory.INVALID_VALUE, "dimension nulle")

	# --- T-18 : débordement intermédiaire (dims × cell_size non fini) ---
	var overflow: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(0, 0, 0), 1e308, Vector3i(10, 2, 3))
	_expect_error(t, EnvironmentGrid.validate_geometry(overflow), OpResult.ErrorCategory.NUMERIC_OVERFLOW, "dims × cell_size infini")

	# --- Valeurs très grandes mais finies : valides ---
	# world_max proche de la limite float 32 bits (Vector3) ; cell_size (float 64 bits) au-delà de cette limite, finie.
	var huge: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(3e38, 1, 1), Vector3(0, 0, 0), 4e38, Vector3i(1, 1, 1))
	_expect_ok(t, EnvironmentGrid.validate_geometry(huge), "valeurs très grandes mais finies acceptées")

	# --- Environnement nul ---
	_expect_error(t, EnvironmentGrid.validate_geometry(null), OpResult.ErrorCategory.INVALID_VALUE, "environnement nul")

	# --- Origine décalée (valide si la couverture est suffisante) ---
	var shifted: AquaticEnvironment = _make_env(Vector3(-1, -0.5, 0), Vector3(3, 1.5, 3), Vector3(-2, -1, 0), 1.0, Vector3i(5, 3, 3))
	_expect_ok(t, EnvironmentGrid.validate_geometry(shifted), "origine décalée valide")


func _test_cell_index(t: TestHarness) -> void:
	# Grille 4 × 2 × 3, cellules de taille 1, origine = world_min = (0, 0, 0). Convention cell_id = x + 4·(y + 2·z).
	var base: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(0, 0, 0), 1.0, Vector3i(4, 2, 3))
	_expect_cell(t, base, Vector3(0.5, 0.5, 0.5), 0, "cellule (0,0,0) -> id 0")
	_expect_cell(t, base, Vector3(1.5, 0.5, 0.5), 1, "cellule (1,0,0) -> id 1")
	_expect_cell(t, base, Vector3(0.5, 1.5, 0.5), 4, "cellule (0,1,0) -> id 4")
	_expect_cell(t, base, Vector3(0.5, 0.5, 1.5), 8, "cellule (0,0,1) -> id 8")
	_expect_cell(t, base, Vector3(3.9, 1.9, 2.9), 23, "dernière cellule (3,1,2) -> id N-1 = 23")

	# Bornes semi-ouvertes : une frontière appartient à la cellule suivante.
	_expect_cell(t, base, Vector3(1.0, 0.0, 0.0), 1, "frontière x = 1.0 appartient à la cellule suivante")
	_expect_cell(t, base, Vector3(0.0, 0.0, 0.0), 0, "world_min appartient à la cellule 0")
	# Position exactement sur world_max : indice borné à la dernière cellule.
	_expect_cell(t, base, Vector3(4.0, 2.0, 3.0), 23, "world_max affectée à la dernière cellule")

	# Origine de grille inférieure à world_min.
	var shifted: AquaticEnvironment = _make_env(Vector3(-1, -0.5, 0), Vector3(3, 1.5, 3), Vector3(-2, -1, 0), 1.0, Vector3i(5, 3, 3))
	# world_min = -1 ; la cellule 0 de la grille (origine -2) est hors volume, donc world_min tombe dans la cellule 1.
	_expect_cell(t, shifted, Vector3(-1.0, -0.5, 0.0), 1, "origine décalée : world_min -> cellule 1 (cellule 0 hors volume)")
	# Position à l'intérieur du volume, dans la première cellule réelle : x ∈ [-1, -1+1[ -> indice 1 ; même valeur.
	_expect_cell(t, shifted, Vector3(-0.5, -0.25, 0.25), 1, "origine décalée : position interne -> cellule 1")

	# Position hors volume ou non finie : refus, sans clamp.
	_expect_error(t, EnvironmentGrid.cell_for_position(Vector3(-0.1, 0, 0), base), OpResult.ErrorCategory.INVALID_VALUE, "position sous world_min refusée")
	_expect_error(t, EnvironmentGrid.cell_for_position(Vector3(4.1, 0, 0), base), OpResult.ErrorCategory.INVALID_VALUE, "position au-delà de world_max refusée")
	_expect_error(t, EnvironmentGrid.cell_for_position(Vector3(NAN, 0, 0), base), OpResult.ErrorCategory.INVALID_VALUE, "position NaN refusée")
	_expect_error(t, EnvironmentGrid.cell_for_position(Vector3(0, INF, 0), base), OpResult.ErrorCategory.INVALID_VALUE, "position infinie refusée")

	# Géométrie invalide : pas d'indexation.
	var zero_size: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(0, 0, 0), 0.0, Vector3i(4, 2, 3))
	_expect_error(t, EnvironmentGrid.cell_for_position(Vector3(0.5, 0.5, 0.5), zero_size), OpResult.ErrorCategory.INVALID_VALUE, "indexation refusée si géométrie invalide")


func _test_renewal(t: TestHarness) -> void:
	# --- Application nominale : addition, création de clé, cellule non touchée ---
	var cells: Array[Cell] = _make_cells(2)
	cells[0].substances[1] = 2.0
	var rates: Dictionary[int, Dictionary] = {0: {1: 0.5, 2: 1.0}, 1: {1: 0.25}}
	t.eq(EnvironmentGrid.apply_renewal(cells, rates).get_status(), OpResult.OpStatus.OK_EMPTY, "renouvellement valide : statut OK_EMPTY")
	t.eq(cells[0].substances[1], 2.5, "renouvellement : stock existant augmenté (2.0 + 0.5)")
	t.eq(cells[0].substances[2], 1.0, "renouvellement : clé absente créée (0 + 1.0)")
	t.eq(cells[1].substances[1], 0.25, "renouvellement : cellule 1 alimentée")

	# --- Taux nul : accepté ---
	var zero_rates: Dictionary[int, Dictionary] = {0: {1: 0.0}}
	t.eq(EnvironmentGrid.apply_renewal(cells, zero_rates).get_status(), OpResult.OpStatus.OK_EMPTY, "taux nul accepté")

	# --- Liste vide : accepté ---
	var empty_rates: Dictionary[int, Dictionary] = {}
	t.eq(EnvironmentGrid.apply_renewal(cells, empty_rates).get_status(), OpResult.OpStatus.OK_EMPTY, "renouvellement vide accepté")

	# --- Cellule hors grille : refus sans modification (atomicité) ---
	var atomic_cells: Array[Cell] = _make_cells(2)
	atomic_cells[0].substances[1] = 2.0
	var bad_cell: Dictionary[int, Dictionary] = {0: {1: 1.0}, 7: {1: 1.0}}
	_expect_error(t, EnvironmentGrid.apply_renewal(atomic_cells, bad_cell), OpResult.ErrorCategory.INVALID_CELL, "cell_id hors grille refusé")
	t.eq(atomic_cells[0].substances[1], 2.0, "refus : cellule valide non modifiée (atomicité)")

	# --- Taux et identifiants invalides ---
	var one_cell: Array[Cell] = _make_cells(1)
	var negative_rate: Dictionary[int, Dictionary] = {0: {1: -0.5}}
	_expect_error(t, EnvironmentGrid.apply_renewal(one_cell, negative_rate), OpResult.ErrorCategory.INVALID_VALUE, "taux négatif refusé")
	var nan_rate: Dictionary[int, Dictionary] = {0: {1: NAN}}
	_expect_error(t, EnvironmentGrid.apply_renewal(one_cell, nan_rate), OpResult.ErrorCategory.INVALID_VALUE, "taux NaN refusé")
	var inf_rate: Dictionary[int, Dictionary] = {0: {1: INF}}
	_expect_error(t, EnvironmentGrid.apply_renewal(one_cell, inf_rate), OpResult.ErrorCategory.INVALID_VALUE, "taux infini refusé")
	var zero_id: Dictionary[int, Dictionary] = {0: {0: 1.0}}
	_expect_error(t, EnvironmentGrid.apply_renewal(one_cell, zero_id), OpResult.ErrorCategory.INVALID_VALUE, "substance_id 0 refusé")

	# --- Débordement : stock non fini après addition, cycle abandonné sans modification ---
	var overflow_cells: Array[Cell] = _make_cells(1)
	overflow_cells[0].substances[1] = 1e308
	var overflow_rates: Dictionary[int, Dictionary] = {0: {1: 1e308}}
	_expect_error(t, EnvironmentGrid.apply_renewal(overflow_cells, overflow_rates), OpResult.ErrorCategory.NUMERIC_OVERFLOW, "débordement de stock refusé")
	t.eq(overflow_cells[0].substances[1], 1e308, "débordement : stock inchangé (aucun clamp)")


func _test_invariants(t: TestHarness) -> void:
	# --- Stocks valides : accepté, sans modification ---
	var cells: Array[Cell] = _make_cells(2)
	cells[0].substances[1] = 0.0
	cells[0].substances[2] = 1e308
	_expect_ok(t, EnvironmentGrid.verify_invariants(cells), "stocks valides (0 et très grand fini) acceptés")

	# --- Violations : refus, sans correction ---
	var negative: Array[Cell] = _make_cells(1)
	negative[0].substances[1] = -1.0
	_expect_error(t, EnvironmentGrid.verify_invariants(negative), OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock négatif signalé")
	t.eq(negative[0].substances[1], -1.0, "stock négatif : valeur non corrigée (aucun clamp)")

	var nan_stock: Array[Cell] = _make_cells(1)
	nan_stock[0].substances[1] = NAN
	_expect_error(t, EnvironmentGrid.verify_invariants(nan_stock), OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock NaN signalé")

	var inf_stock: Array[Cell] = _make_cells(1)
	inf_stock[0].substances[1] = INF
	_expect_error(t, EnvironmentGrid.verify_invariants(inf_stock), OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock infini signalé")

	# --- Cellule nulle dans la grille ---
	var with_null: Array[Cell] = [Cell.new(0), null]
	_expect_error(t, EnvironmentGrid.verify_invariants(with_null), OpResult.ErrorCategory.INVALID_CELL, "cellule nulle signalée")


func _make_cells(count: int) -> Array[Cell]:
	var cells: Array[Cell] = []
	for i: int in count:
		cells.append(Cell.new(i))
	return cells


func _make_env(p_min: Vector3, p_max: Vector3, p_origin: Vector3, p_cell_size: float, p_dims: Vector3i) -> AquaticEnvironment:
	var env: AquaticEnvironment = AquaticEnvironment.new()
	env.world_min = p_min
	env.world_max = p_max
	env.grid_origin = p_origin
	env.cell_size = p_cell_size
	env.grid_dims = p_dims
	return env


# Deux assertions : statut OK et valeur attendue.
func _expect_cell(t: TestHarness, env: AquaticEnvironment, position: Vector3, expected_id: int, label: String) -> void:
	var result: OpResult = EnvironmentGrid.cell_for_position(position, env)
	t.eq(result.get_status(), OpResult.OpStatus.OK, label + " : statut OK")
	t.eq(result.get_value(), expected_id, label)


# Deux assertions : statut ERROR et catégorie attendue.
func _expect_error(t: TestHarness, result: OpResult, category: int, label: String) -> void:
	t.eq(result.get_status(), OpResult.OpStatus.ERROR, label + " : statut ERROR")
	t.eq(result.get_error_category(), category, label + " : catégorie attendue")


# Une assertion : statut OK_EMPTY.
func _expect_ok(t: TestHarness, result: OpResult, label: String) -> void:
	t.eq(result.get_status(), OpResult.OpStatus.OK_EMPTY, label)


func expected_assertions() -> int:
	return 87
