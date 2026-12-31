# AIMERGENT M1 — Tests de MetabolismEngine.build_request (03 §6 ; 02 §3.8 ; 05 §6.2).
# Convention : expose `run_test(t: TestHarness)` et `expected_assertions()`.
#
# Contrat : build_request(organism_id, reaction, cell_id, cells) -> OpResult, value : ReactionRequest.
# xi_max vient de compute_xi_max (non dupliqué). required_quantity = xi_max × coefficient.
# Cellule hors plage : INVALID_REQUEST (03 §2.E). Cellule nulle dans le tableau : INVALID_CELL.
# Aucune mutation de la cellule ni de la réaction. Aucun stock consommé.

class_name TestBuildRequest
extends RefCounted


func _reaction(reactants: Array, limite: float) -> MetabolicReaction:
	var rx := MetabolicReaction.new()
	rx.reaction_id = 4
	for entry in reactants:
		rx.reactants.append(entry)
	rx.products.append([3, 1.0])
	rx.limite_debit = limite
	return rx


func _cell(cell_id: int, stocks: Dictionary) -> Cell:
	var c := Cell.new(cell_id)
	for key in stocks:
		c.substances[key] = stocks[key]
	return c


func _cells(list: Array) -> Array[Cell]:
	var out: Array[Cell] = []
	for c in list:
		out.append(c)
	return out


# Retourne la demande si succès, sinon null (jamais d'exception).
func _request(r: OpResult) -> ReactionRequest:
	if r.is_error():
		return null
	return r.get_value() as ReactionRequest


func _expect_error(t: TestHarness, r: OpResult, category: int, label: String) -> void:
	t.ok(r.is_error(), label + " : erreur")
	t.eq(r.get_error_category(), category, label + " : catégorie")


func run_test(t: TestHarness) -> void:
	var engine := MetabolismEngine.new()
	var rx_ab: MetabolicReaction = _reaction([[1, 2.0], [2, 1.0]], 10.0)

	# 1. Demande à un réactif : xi = min(10, 10/2) = 5 ; required = 5 × 2 = 10.
	var r1: ReactionRequest = _request(engine.build_request(7, _reaction([[1, 2.0]], 10.0), 0, _cells([_cell(0, {1: 10.0})])))
	t.ok(r1 != null, "un réactif : succès")
	t.ok(r1 != null and r1.organism_id == 7 and r1.reaction_id == 4 and r1.cell_id == 0, "un réactif : identifiants copiés")
	t.ok(r1 != null and r1.xi_max == 5.0, "un réactif : xi_max = 5")
	t.ok(r1 != null and r1.reactants.size() == 1, "un réactif : un ReactantDemand")
	t.ok(r1 != null and r1.reactants[0].substance_id == 1 and r1.reactants[0].coefficient == 2.0, "un réactif : substance et coefficient")
	t.ok(r1 != null and r1.reactants[0].required_quantity == 10.0, "un réactif : required_quantity = xi_max × coefficient = 10")

	# 2. Plusieurs réactifs (05 §6.6) : xi = min(10/2, 2/1) = 2 ; required A = 4, B = 2.
	var r2: ReactionRequest = _request(engine.build_request(1, rx_ab, 0, _cells([_cell(0, {1: 10.0, 2: 2.0})])))
	t.ok(r2 != null and r2.xi_max == 2.0, "deux réactifs : xi_max = 2")
	t.ok(r2 != null and r2.reactants.size() == 2, "deux réactifs : deux ReactantDemand")
	t.ok(r2 != null and r2.reactants[0].required_quantity == 4.0 and r2.reactants[1].required_quantity == 2.0, "deux réactifs : required 4 et 2")
	t.ok(r2 != null and r2.reactants[0].substance_id == 1 and r2.reactants[1].substance_id == 2, "deux réactifs : ordre de la réaction conservé")

	# 3. xi_max limité par le débit : min(1.5, 5, 2) = 1.5.
	var r3: ReactionRequest = _request(engine.build_request(1, _reaction([[1, 2.0], [2, 1.0]], 1.5), 0, _cells([_cell(0, {1: 10.0, 2: 2.0})])))
	t.ok(r3 != null and r3.xi_max == 1.5, "limité par le débit : xi_max = 1.5")

	# 4. xi_max limité par un réactif : B = 0.5 donne xi = 0.5.
	var r4: ReactionRequest = _request(engine.build_request(1, rx_ab, 0, _cells([_cell(0, {1: 10.0, 2: 0.5})])))
	t.ok(r4 != null and r4.xi_max == 0.5, "limité par un réactif : xi_max = 0.5")

	# 5. Stock absent : xi_max = 0, required = 0.
	var r5: ReactionRequest = _request(engine.build_request(1, rx_ab, 0, _cells([_cell(0, {1: 10.0})])))
	t.ok(r5 != null and r5.xi_max == 0.0, "stock absent : xi_max = 0")
	t.ok(r5 != null and r5.reactants[1].required_quantity == 0.0, "stock absent : required = 0")

	# 6. Stock nul : xi_max = 0.
	var r6: ReactionRequest = _request(engine.build_request(1, rx_ab, 0, _cells([_cell(0, {1: 10.0, 2: 0.0})])))
	t.ok(r6 != null and r6.xi_max == 0.0, "stock nul : xi_max = 0")

	# 7. Stock très faible positif : xi_max strictement positif (garde : 1e-308 > 0 dans Godot 4.8).
	var tiny: float = 1e-308
	t.ok(tiny > 0.0, "garde : littéral 1e-308 strictement positif")
	var r7: ReactionRequest = _request(engine.build_request(1, _reaction([[1, 1.0]], 10.0), 0, _cells([_cell(0, {1: tiny})])))
	t.ok(r7 != null and r7.xi_max > 0.0, "stock très faible : xi_max strictement positif")

	# 8. Cellule hors plage : INVALID_REQUEST (03 §2.E) ; identifiant négatif idem.
	_expect_error(t, engine.build_request(1, rx_ab, 5, _cells([_cell(0, {1: 10.0})])), OpResult.ErrorCategory.INVALID_CELL, "cell_id hors plage (lookup)")
	_expect_error(t, engine.build_request(1, rx_ab, -1, _cells([_cell(0, {1: 10.0})])), OpResult.ErrorCategory.INVALID_CELL, "cell_id négatif (lookup)")

	# 9. Réaction nulle : INVALID_VALUE (même catégorie que compute_xi_max).
	_expect_error(t, engine.build_request(1, null, 0, _cells([_cell(0, {1: 10.0})])), OpResult.ErrorCategory.INVALID_VALUE, "réaction nulle")

	# 10. Cellule nulle à l'indice demandé : INVALID_CELL.
	# (Un tableau typé nul ne peut pas être passé statiquement à Array[Cell] en Godot 4.8 : non testable.)
	var with_null: Array[Cell] = [null]
	_expect_error(t, engine.build_request(1, rx_ab, 0, with_null), OpResult.ErrorCategory.INVALID_CELL, "cellule nulle à l'indice")

	# 11. Propagation d'une erreur de compute_xi_max : stock enregistré négatif -> INVARIANT_VIOLATION.
	_expect_error(t, engine.build_request(1, rx_ab, 0, _cells([_cell(0, {1: -1.0, 2: 2.0})])), OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock négatif propagé")
	# Propagation : identifiant de substance nul dans la réaction -> INVALID_CONFIG.
	_expect_error(t, engine.build_request(1, _reaction([[0, 2.0]], 10.0), 0, _cells([_cell(0, {1: 10.0})])), OpResult.ErrorCategory.INVALID_CONFIG, "identifiant nul propagé")

	# 11b. Débordement de xi_max × coefficient : stock DBL_MAX, coefficient 3 -> xi = max/3, xi × 3 non fini.
	_expect_error(t, engine.build_request(1, _reaction([[1, 3.0]], 1e308), 0, _cells([_cell(0, {1: 1.7976931348623157e308})])), OpResult.ErrorCategory.NUMERIC_OVERFLOW, "xi × coefficient déborde")

	# 12. Aucune mutation de la cellule ni de la réaction.
	var cell_ref: Cell = _cell(0, {1: 10.0, 2: 2.0})
	var before_cell: Dictionary = cell_ref.substances.duplicate()
	var reactants_before: Array = rx_ab.reactants.duplicate(true)
	var limite_before: float = rx_ab.limite_debit
	engine.build_request(1, rx_ab, 0, _cells([cell_ref]))
	t.ok(cell_ref.substances == before_cell, "aucune mutation de la cellule")
	t.ok(rx_ab.reactants == reactants_before and rx_ab.limite_debit == limite_before, "aucune mutation de la réaction")

	# 13. Déterminisme : deux appels identiques donnent la même demande.
	var a1: ReactionRequest = _request(engine.build_request(1, rx_ab, 0, _cells([cell_ref])))
	var a2: ReactionRequest = _request(engine.build_request(1, rx_ab, 0, _cells([cell_ref])))
	t.ok(a1 != null and a2 != null and a1.xi_max == a2.xi_max, "déterminisme : même xi_max")


func expected_assertions() -> int:
	return 34
