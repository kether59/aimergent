# AIMERGENT M1 — Tests de l'environnement : géométrie, indexation, renouvellement, invariants
# (production : src/data/aquatic_environment.gd, src/data/cell.gd, src/environment/environment_grid.gd)
# Référence : 01 §9.1, T-11, T-18 ; 02 §5.5 (cell_id) ; 05 §5 et §7.3 ; décision D (cell_id = x + nx·(y + ny·z)).
# commit_reactions est testé dans test_commit_reactions.gd ; read_stock dans test_stock_reading.gd.
# Convention : expose `run_test(t: TestHarness)` et `expected_assertions()`.
# Chaque test construit ses propres objets : indépendant de l'ordre d'exécution.

class_name TestEnvironmentGrid
extends RefCounted


func run_test(t: TestHarness) -> void:
	_test_geometry(t)
	_test_origin_rule(t)
	_test_cell_index(t)
	_test_renewal(t)
	_test_renewal_structures(t)
	_test_float_boundaries(t)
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

	# --- Origine égale à world_min, valeurs négatives (convention M1, correction B) ---
	var shifted: AquaticEnvironment = _make_env(Vector3(-2, -1, 0), Vector3(3, 2, 3), Vector3(-2, -1, 0), 1.0, Vector3i(5, 3, 3))
	_expect_ok(t, EnvironmentGrid.validate_geometry(shifted), "origine égale à world_min (valeurs négatives) valide")


func _test_origin_rule(t: TestHarness) -> void:
	# Convention M1 (05 V2.6.0) : grid_origin doit être exactement égal à world_min, composante par composante.
	# Pas de tolérance : comparaison float exacte par composante (Vector3 == utilise is_equal_approx).
	var lower_x: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(-0.5, 0, 0), 1.0, Vector3i(5, 2, 3))
	_expect_error(t, EnvironmentGrid.validate_geometry(lower_x), OpResult.ErrorCategory.INVALID_CONFIG, "origine inférieure à world_min sur X rejetée")

	var lower_y: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(0, -0.5, 0), 1.0, Vector3i(4, 3, 3))
	_expect_error(t, EnvironmentGrid.validate_geometry(lower_y), OpResult.ErrorCategory.INVALID_CONFIG, "origine inférieure à world_min sur Y rejetée")

	var lower_z: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(0, 0, -0.5), 1.0, Vector3i(4, 2, 4))
	_expect_error(t, EnvironmentGrid.validate_geometry(lower_z), OpResult.ErrorCategory.INVALID_CONFIG, "origine inférieure à world_min sur Z rejetée")

	var higher_x: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(0.5, 0, 0), 1.0, Vector3i(4, 2, 3))
	_expect_error(t, EnvironmentGrid.validate_geometry(higher_x), OpResult.ErrorCategory.INVALID_CONFIG, "origine supérieure à world_min sur X rejetée")

	var higher_y: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(0, 0.5, 0), 1.0, Vector3i(4, 2, 3))
	_expect_error(t, EnvironmentGrid.validate_geometry(higher_y), OpResult.ErrorCategory.INVALID_CONFIG, "origine supérieure à world_min sur Y rejetée")

	var higher_z: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(0, 0, 0.5), 1.0, Vector3i(4, 2, 3))
	_expect_error(t, EnvironmentGrid.validate_geometry(higher_z), OpResult.ErrorCategory.INVALID_CONFIG, "origine supérieure à world_min sur Z rejetée")

	# Écart infime : rejeté, aucune tolérance.
	var tiny: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(4, 2, 3), Vector3(-0.000001, 0, 0), 1.0, Vector3i(5, 2, 3))
	_expect_error(t, EnvironmentGrid.validate_geometry(tiny), OpResult.ErrorCategory.INVALID_CONFIG, "écart de 1e-6 sur X rejeté (aucune tolérance)")

	# Rejet sans état partiel : la validation ne modifie ni l'environnement ni ses cellules.
	var before_origin: Vector3 = lower_x.grid_origin
	_expect_error(t, EnvironmentGrid.validate_geometry(lower_x), OpResult.ErrorCategory.INVALID_CONFIG, "rejet répété de la même géométrie")
	t.eq(lower_x.grid_origin, before_origin, "rejet : origine inchangée")
	t.eq(lower_x.cells.size(), 0, "rejet : aucune cellule créée")

	# Égalité exacte sur les trois axes, valeurs non nulles : acceptée.
	var equal_all: AquaticEnvironment = _make_env(Vector3(-1, 2, -3), Vector3(3, 4, 0), Vector3(-1, 2, -3), 1.0, Vector3i(4, 2, 3))
	_expect_ok(t, EnvironmentGrid.validate_geometry(equal_all), "origine exactement égale à world_min sur les trois axes acceptée")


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

	# Origine égale à world_min, valeurs négatives : indices calculés depuis (-2, -1, 0), dims (5, 3, 3).
	var shifted: AquaticEnvironment = _make_env(Vector3(-2, -1, 0), Vector3(3, 2, 3), Vector3(-2, -1, 0), 1.0, Vector3i(5, 3, 3))
	_expect_cell(t, shifted, Vector3(-2.0, -1.0, 0.0), 0, "world_min négatif -> cellule 0")
	_expect_cell(t, shifted, Vector3(-1.5, -0.5, 0.5), 0, "position proche de world_min -> cellule 0")
	# (-0.5 + 2, 0.5 + 1, 1.5) -> indices (1, 1, 1) -> id 1 + 5·(1 + 3·1) = 21
	_expect_cell(t, shifted, Vector3(-0.5, 0.5, 1.5), 21, "position interne -> cellule (1,1,1) -> id 21")
	# world_max -> indices bornés (4, 2, 2) -> id 4 + 5·(2 + 3·2) = 44 (dernière cellule)
	_expect_cell(t, shifted, Vector3(3.0, 2.0, 3.0), 44, "world_max négatif-origine -> dernière cellule id 44")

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

	# --- Cellule nulle ciblée : erreur catégorisée, aucune mutation partielle (correction A) ---
	var null_cells: Array[Cell] = _make_cells(2)
	null_cells[0].substances[1] = 2.0
	null_cells[1] = null
	var null_target: Dictionary[int, Dictionary] = {0: {1: 1.0}, 1: {1: 1.0}}
	_expect_error(t, EnvironmentGrid.apply_renewal(null_cells, null_target), OpResult.ErrorCategory.INVALID_CELL, "renouvellement sur cellule nulle refusé")
	t.eq(null_cells[0].substances[1], 2.0, "cellule nulle : cellule valide non modifiée (aucune mutation partielle)")
	t.eq(null_cells[1], null, "cellule nulle : référence non remplacée")
	var null_only: Dictionary[int, Dictionary] = {1: {1: 0.5}}
	_expect_error(t, EnvironmentGrid.apply_renewal(null_cells, null_only), OpResult.ErrorCategory.INVALID_CELL, "cellule nulle seule refusée")
	# Renouvellement valide après refus : toujours fonctionnel.
	var valid_after: Dictionary[int, Dictionary] = {0: {1: 0.5}}
	t.eq(EnvironmentGrid.apply_renewal(null_cells, valid_after).get_status(), OpResult.OpStatus.OK_EMPTY, "renouvellement valide après refus : OK_EMPTY")
	t.eq(null_cells[0].substances[1], 2.5, "renouvellement valide après refus : stock 2.0 + 0.5")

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


func _test_renewal_structures(t: TestHarness) -> void:
	# Entrées internes atteignables : le dictionnaire interne est non typé, donc clé et valeur sont vérifiées à l'exécution.
	# (Les null et non-dictionnaires au niveau des paramètres ou des valeurs sont refusés par le moteur avant l'appel,
	# voir le rapport : non testables sans bloquer le runner.)
	var cells_a: Array[Cell] = _make_cells(1)
	var text_key: Dictionary[int, Dictionary] = {0: {"x": 1.0}}
	_expect_error(t, EnvironmentGrid.apply_renewal(cells_a, text_key), OpResult.ErrorCategory.INVALID_TYPE, "clé de substance de type texte : INVALID_TYPE")
	var int_rate: Dictionary[int, Dictionary] = {0: {1: 1}}
	_expect_error(t, EnvironmentGrid.apply_renewal(cells_a, int_rate), OpResult.ErrorCategory.INVALID_TYPE, "taux de type entier (contrat float) : INVALID_TYPE")
	t.eq(cells_a[0].substances.size(), 0, "entrée mal typée : aucune clé créée")

	# Stock existant invalide : déclaré comme violation d'invariant, jamais réécrit (05 §5).
	var negative_stock: Array[Cell] = _make_cells(2)
	negative_stock[0].substances[1] = -1.0
	negative_stock[1].substances[1] = 1.0
	_expect_error(t, EnvironmentGrid.apply_renewal(negative_stock, {0: {1: 0.5}, 1: {1: 0.5}}), OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock existant négatif : INVARIANT_VIOLATION")
	t.eq(negative_stock[0].substances[1], -1.0, "stock négatif existant : non réécrit")
	t.eq(negative_stock[1].substances[1], 1.0, "stock négatif existant (autre cellule) : aucune mutation partielle")

	var nan_stock: Array[Cell] = _make_cells(1)
	nan_stock[0].substances[1] = NAN
	_expect_error(t, EnvironmentGrid.apply_renewal(nan_stock, {0: {1: 0.5}}), OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock existant NaN : INVARIANT_VIOLATION")
	t.ok(is_nan(nan_stock[0].substances[1]), "stock NaN existant : non remplacé")


func _test_float_boundaries(t: TestHarness) -> void:
	# Comparaison grid_end (float 64 bits) avec world_max (composante float 32 bits), sans tolérance.
	# ulp_up = 2^-23 : un pas float32 au-dessus de 1.0 (exact dans les deux précisions).
	# half_down = 2^-24 : la valeur float64 immédiatement sous 1.0 et représentable en float64.
	var ulp_up: float = pow(2.0, -23)
	var half_down: float = pow(2.0, -24)
	var axes: Array[int] = [0, 1, 2]
	for axis: int in axes:
		var dims: Vector3i = Vector3i(2, 2, 2)
		dims[axis] = 1
		var max_v: Vector3 = Vector3(1.0, 1.0, 1.0)
		max_v[axis] = 1.0 + ulp_up
		var min_v: AquaticEnvironment = _make_env(Vector3(0, 0, 0), max_v, Vector3(0, 0, 0), 1.0, dims)
		_expect_error(t, EnvironmentGrid.validate_geometry(min_v), OpResult.ErrorCategory.INVALID_CONFIG, "axe %d : world_max = 1 + 1 ulp, grille couvrant 1.0 : rejeté" % axis)

		var exact_v: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(1.0, 1.0, 1.0), Vector3(0, 0, 0), 1.0, dims)
		_expect_ok(t, EnvironmentGrid.validate_geometry(exact_v), "axe %d : couverture exacte de world_max = 1.0 acceptée" % axis)

		var just_below: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(1.0, 1.0, 1.0), Vector3(0, 0, 0), 1.0 - half_down, dims)
		_expect_error(t, EnvironmentGrid.validate_geometry(just_below), OpResult.ErrorCategory.INVALID_CONFIG, "axe %d : grille 1 - 2^-24 ne couvre pas 1.0 : rejeté" % axis)

		var above_v: AquaticEnvironment = _make_env(Vector3(0, 0, 0), max_v, Vector3(0, 0, 0), 1.0 + ulp_up, dims)
		_expect_ok(t, EnvironmentGrid.validate_geometry(above_v), "axe %d : grille 1 + 1 ulp couvre 1 + 1 ulp : acceptée" % axis)

	# Caractérisation (règle non tranchée) : 0.3 stocké en float 32 bits vaut 0.30000001192…,
	# alors que 3 × 0.1 en float 64 bits vaut 0.30000000000000004. La grille est donc rejetée
	# car elle ne couvre pas la valeur stockée. Ce comportement est observé, pas une règle validée.
	var decimal_edge: AquaticEnvironment = _make_env(Vector3(0, 0, 0), Vector3(0.3, 1, 1), Vector3(0, 0, 0), 0.1, Vector3i(3, 1, 1))
	_expect_error(t, EnvironmentGrid.validate_geometry(decimal_edge), OpResult.ErrorCategory.INVALID_CONFIG, "caractérisation : 3 × 0.1 ne couvre pas 0.3 stocké en float32 (règle à trancher)")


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
	return 150
