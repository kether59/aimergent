# AIMERGENT M1 — Tests de ResourceAllocator.resolve_concurrent (03 §2.E, §6 ; 05 §6.2 à §6.9).
# Convention : expose `run_test(t: TestHarness)` et `expected_assertions()`.
#
# Références numériques : exemples 05 §6.6 (A), §6.7 (B), §6.8 (C), §6.9 (D = C inversé).
# Tolérance de TEST uniquement (1e-12 relatif) pour les fractions rationnelles non représentables
# exactement (40/11, 24/11, 188/33) : elle ne figure pas dans le code. Les comparaisons exactes
# (==) sont utilisées partout où le résultat attendu est exact en flottant.
# Décision ouverte (03 §10.1) : aucune tolérance n'est admise dans le code pour C_total ≤ Q.

class_name TestResourceAllocator
extends RefCounted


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


# Demande normale : required_quantity = xi × coefficient, pour chaque couple [substance_id, coefficient].
func _req(org: int, rid: int, cell: int, xi: float, pairs: Array) -> ReactionRequest:
	var req := ReactionRequest.new(org, rid, cell, xi)
	for p in pairs:
		req.reactants.append(ReactantDemand.new(p[0], p[1], xi * p[1]))
	return req


func _reqs(list: Array) -> Array[ReactionRequest]:
	var out: Array[ReactionRequest] = []
	for r in list:
		out.append(r)
	return out


func _result(r: OpResult) -> AllocationResult:
	if r.is_error():
		return null
	return r.get_value() as AllocationResult


func _xi_for(res: AllocationResult, org: int) -> float:
	for a in res.allocations:
		if a.organism_id == org:
			return a.xi_effective
	return NAN


func _consumed(res: AllocationResult, cell: int, sid: int) -> float:
	if not res.consumed_by_cell.has(cell):
		return NAN
	return res.consumed_by_cell[cell].get(sid, NAN)


func _close(actual: float, expected: float) -> bool:
	return absf(actual - expected) <= 1e-12 * maxf(1.0, absf(expected))


func _expect_error(t: TestHarness, r: OpResult, category: int, label: String) -> void:
	t.ok(r.is_error(), label + " : erreur")
	t.eq(r.get_error_category(), category, label + " : catégorie")


func run_test(t: TestHarness) -> void:
	var alloc := ResourceAllocator.new()

	# 1. Demande isolée (05 §6.6, exemple A) : xi_eff = 2 ; consommations A = 4, B = 2 ; neutralisé = 0.
	var res1: AllocationResult = _result(alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 2.0, [[1, 2.0], [2, 1.0]])]), _cells([_cell(0, {1: 10.0, 2: 2.0})])))
	t.ok(res1 != null, "demande isolée : succès")
	t.ok(res1 != null and res1.allocations.size() == 1 and res1.allocations[0].xi_effective == 2.0, "demande isolée : xi_eff = 2")
	t.eq(_consumed(res1, 0, 1), 4.0, "demande isolée : consommation A = 4")
	t.eq(_consumed(res1, 0, 2), 2.0, "demande isolée : consommation B = 2")
	t.ok(res1 != null and res1.neutralized_by_cell[0][1] == 0.0 and res1.neutralized_by_cell[0][2] == 0.0, "demande isolée : neutralisé = 0 (τ = 0)")

	# 2. Concurrence sur A (05 §6.7, exemple B) : D = 11, f = 10/11 ; xi1 = 40/11, xi2 = 30/11 ; A consommé = 10.
	var res2: AllocationResult = _result(alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 4.0, [[1, 2.0]]), _req(2, 2, 0, 3.0, [[1, 1.0]])]), _cells([_cell(0, {1: 10.0})])))
	t.ok(res2 != null and res2.allocations.size() == 2, "concurrence (B) : deux allocations")
	t.ok(res2 != null and _close(_xi_for(res2, 1), 40.0 / 11.0), "concurrence (B) : xi1 = 40/11")
	t.ok(res2 != null and _close(_xi_for(res2, 2), 30.0 / 11.0), "concurrence (B) : xi2 = 30/11")
	t.ok(res2 != null and _close(_consumed(res2, 0, 1), 10.0), "concurrence (B) : consommation totale A = 10")

	# 3. Plusieurs réactifs limitants (05 §6.8, exemple C) : xi1 = 24/11, xi2 = 4/3 ; A = 24/11, B = 188/33, C = 4.
	var rq_c1: ReactionRequest = _req(1, 1, 0, 4.0, [[1, 1.0], [2, 2.0]])
	var rq_c2: ReactionRequest = _req(2, 2, 0, 3.0, [[2, 1.0], [3, 3.0]])
	var stocks_c: Dictionary = {1: 10.0, 2: 6.0, 3: 4.0}
	var res3: AllocationResult = _result(alloc.resolve_concurrent(_reqs([rq_c1, rq_c2]), _cells([_cell(0, stocks_c)])))
	t.ok(res3 != null and _close(_xi_for(res3, 1), 24.0 / 11.0), "limitants (C) : xi1 = 24/11")
	t.ok(res3 != null and _close(_xi_for(res3, 2), 4.0 / 3.0), "limitants (C) : xi2 = 4/3")
	t.ok(res3 != null and _close(_consumed(res3, 0, 1), 24.0 / 11.0), "limitants (C) : A consommé = 24/11")
	t.ok(res3 != null and _close(_consumed(res3, 0, 2), 188.0 / 33.0), "limitants (C) : B consommé = 188/33")
	t.ok(res3 != null and _close(_consumed(res3, 0, 3), 4.0), "limitants (C) : C consommé = 4")

	# 4. Inversion de l'ordre des demandes (05 §6.9) : résultats identiques bit à bit.
	var res4: AllocationResult = _result(alloc.resolve_concurrent(_reqs([rq_c2, rq_c1]), _cells([_cell(0, stocks_c)])))
	t.ok(res4 != null and _xi_for(res4, 1) == _xi_for(res3, 1) and _xi_for(res4, 2) == _xi_for(res3, 2), "inversion des demandes : xi identiques")
	t.ok(res4 != null and _consumed(res4, 0, 2) == _consumed(res3, 0, 2), "inversion des demandes : B identique")

	# 5. Inversion de l'ordre des réactifs d'une demande : résultats identiques.
	var rq_c1_rev: ReactionRequest = _req(1, 1, 0, 4.0, [[2, 2.0], [1, 1.0]])
	var res5: AllocationResult = _result(alloc.resolve_concurrent(_reqs([rq_c1_rev, rq_c2]), _cells([_cell(0, stocks_c)])))
	t.ok(res5 != null and _xi_for(res5, 1) == _xi_for(res3, 1), "inversion des réactifs : xi identique")
	t.ok(res5 != null and _consumed(res5, 0, 2) == _consumed(res3, 0, 2), "inversion des réactifs : B identique")
	t.ok(res5 != null and _consumed(res5, 0, 1) == _consumed(res3, 0, 1), "inversion des réactifs : A identique")

	# 6. Deux cellules indépendantes : pas de concurrence entre cellules (8 + 8 demandés, chacune a 10).
	var res6: AllocationResult = _result(alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 4.0, [[1, 2.0]]), _req(2, 1, 1, 4.0, [[1, 2.0]])]), _cells([_cell(0, {1: 10.0}), _cell(1, {1: 10.0})])))
	t.ok(res6 != null and _xi_for(res6, 1) == 4.0 and _xi_for(res6, 2) == 4.0, "cellules indépendantes : xi = 4 chacun")
	t.ok(res6 != null and _consumed(res6, 0, 1) == 8.0 and _consumed(res6, 1, 1) == 8.0, "cellules indépendantes : consommations séparées")
	t.ok(res6 != null and res6.allocations[0].cell_id == 0 and res6.allocations[1].cell_id == 1, "tri canonique : cellule 0 avant cellule 1")

	# 7. xi_max = 0 : aucune avancement, aucune consommation.
	var res7: AllocationResult = _result(alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 0.0, [[1, 2.0]])]), _cells([_cell(0, {1: 10.0})])))
	t.ok(res7 != null and res7.allocations[0].xi_effective == 0.0, "xi_max nul : xi_eff = 0")
	t.ok(res7 != null and _consumed(res7, 0, 1) == 0.0, "xi_max nul : aucune consommation")

	# 8. Stock nul et substance absente : avancement nul (D > 0, Q = 0, f = 0).
	var res8a: AllocationResult = _result(alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 2.0, [[1, 2.0]])]), _cells([_cell(0, {1: 0.0})])))
	t.ok(res8a != null and res8a.allocations[0].xi_effective == 0.0 and _consumed(res8a, 0, 1) == 0.0, "stock nul : xi_eff = 0, aucune consommation")
	var res8b: AllocationResult = _result(alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 2.0, [[1, 2.0]])]), _cells([_cell(0, {})])))
	t.ok(res8b != null and res8b.allocations[0].xi_effective == 0.0 and _consumed(res8b, 0, 1) == 0.0, "substance absente : xi_eff = 0, aucune consommation")

	# 9. Réactif non limitant et réactif limitant : A = 10 (f = 1), B = 0.5 (f = 0.25) ; xi_eff = 0.5.
	var res9: AllocationResult = _result(alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 2.0, [[1, 2.0], [2, 1.0]])]), _cells([_cell(0, {1: 10.0, 2: 0.5})])))
	t.ok(res9 != null and res9.allocations[0].xi_effective == 0.5, "non limitant + limitant : xi_eff = 0.5")
	t.ok(res9 != null and _consumed(res9, 0, 1) == 1.0 and _consumed(res9, 0, 2) == 0.5, "non limitant + limitant : A = 1, B = 0.5")

	# 10. Absence de priorité par identifiant : même facteur 10/11 pour les deux organismes, quel que soit leur id.
	var res10: AllocationResult = _result(alloc.resolve_concurrent(_reqs([_req(5, 1, 0, 4.0, [[1, 2.0]]), _req(2, 1, 0, 3.0, [[1, 1.0]])]), _cells([_cell(0, {1: 10.0})])))
	t.ok(res10 != null and _close(_xi_for(res10, 2), 30.0 / 11.0), "sans priorité : organisme 2 reçoit 30/11")
	t.ok(res10 != null and _close(_xi_for(res10, 5), 40.0 / 11.0), "sans priorité : organisme 5 reçoit 40/11")

	# 11. Demande vide : succès avec résultat vide.
	var res11: AllocationResult = _result(alloc.resolve_concurrent(_reqs([]), _cells([_cell(0, {1: 10.0})])))
	t.ok(res11 != null, "demande vide : succès")
	t.ok(res11 != null and res11.allocations.is_empty(), "demande vide : aucune allocation")
	t.ok(res11 != null and res11.consumed_by_cell.is_empty(), "demande vide : aucune consommation")
	t.ok(res11 != null and res11.neutralized_by_cell.is_empty(), "demande vide : aucune neutralisation")

	# 12. Erreurs de structure et de cohérence des demandes (INVALID_REQUEST et INVALID_CELL).
	var cells_ok: Array[Cell] = _cells([_cell(0, {1: 10.0})])
	var with_null_req: Array[ReactionRequest] = [null]
	_expect_error(t, alloc.resolve_concurrent(with_null_req, cells_ok), OpResult.ErrorCategory.INVALID_REQUEST, "demande nulle")
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 2.0, [])]), cells_ok), OpResult.ErrorCategory.INVALID_REQUEST, "aucun réactif")
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 2.0, [[1, 1.0], [1, 2.0]])]), cells_ok), OpResult.ErrorCategory.INVALID_REQUEST, "réactif dupliqué")
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 2.0, [[1, 1.0]]), _req(1, 1, 0, 2.0, [[1, 1.0]])]), cells_ok), OpResult.ErrorCategory.INVALID_REQUEST, "demande dupliquée (même triplet)")
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 3, 2.0, [[1, 1.0]])]), cells_ok), OpResult.ErrorCategory.INVALID_REQUEST, "cell_id hors plage")
	var cells_null: Array[Cell] = [null]
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 2.0, [[1, 1.0]])]), cells_null), OpResult.ErrorCategory.INVALID_CELL, "cellule nulle")

	# 13. Erreurs sur xi_max (INVALID_REQUEST, 03 §2.E) : négatif, NaN, +inf.
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 0, -1.0, [[1, 1.0]])]), cells_ok), OpResult.ErrorCategory.INVALID_REQUEST, "xi_max négatif")
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 0, NAN, [[1, 1.0]])]), cells_ok), OpResult.ErrorCategory.INVALID_REQUEST, "xi_max NaN")
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 0, INF, [[1, 1.0]])]), cells_ok), OpResult.ErrorCategory.INVALID_REQUEST, "xi_max +inf")

	# 14. Erreurs sur coefficients d'une demande construite : 0, négatif et NaN (INVALID_REQUEST, arbitrage M-B.1).
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 2.0, [[1, 0.0]])]), cells_ok), OpResult.ErrorCategory.INVALID_REQUEST, "coefficient nul")
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 2.0, [[1, -1.0]])]), cells_ok), OpResult.ErrorCategory.INVALID_REQUEST, "coefficient négatif")
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 2.0, [[1, NAN]])]), cells_ok), OpResult.ErrorCategory.INVALID_REQUEST, "coefficient NaN")

	# 15. Identifiant de substance nul ou négatif dans une demande : INVALID_REQUEST ; aucun accès au dictionnaire.
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 2.0, [[0, 1.0]])]), cells_ok), OpResult.ErrorCategory.INVALID_REQUEST, "substance_id nul")
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 2.0, [[-3, 1.0]])]), cells_ok), OpResult.ErrorCategory.INVALID_REQUEST, "substance_id négatif")

	# 16. required_quantity n'est pas une source de vérité (arbitrage M-B.1, option c) : elle est ignorée.
	# Résultat identique quelle que soit sa valeur (négative, NaN, incohérente) : D est recalculé à partir de xi_max × coefficient.
	var ignored_neg := ReactionRequest.new(1, 1, 0, 2.0)
	ignored_neg.reactants.append(ReactantDemand.new(1, 2.0, -1.0))
	var r16a: AllocationResult = _result(alloc.resolve_concurrent(_reqs([ignored_neg]), cells_ok))
	t.ok(r16a != null and _consumed(r16a, 0, 1) == 4.0, "required_quantity négative ignorée : consommation = xi × coefficient = 4")
	var ignored_nan := ReactionRequest.new(1, 1, 0, 2.0)
	ignored_nan.reactants.append(ReactantDemand.new(1, 2.0, NAN))
	var r16b: AllocationResult = _result(alloc.resolve_concurrent(_reqs([ignored_nan]), cells_ok))
	t.ok(r16b != null and _consumed(r16b, 0, 1) == 4.0, "required_quantity NaN ignorée : consommation = 4")
	var ignored_incoherent := ReactionRequest.new(1, 1, 0, 2.0)
	ignored_incoherent.reactants.append(ReactantDemand.new(1, 2.0, 5.0))
	var r16c: AllocationResult = _result(alloc.resolve_concurrent(_reqs([ignored_incoherent]), cells_ok))
	t.ok(r16c != null and _consumed(r16c, 0, 1) == 4.0, "required_quantity incohérente ignorée : consommation = 4")

	# 16b. Recalage numérique (arbitrage M-B.1, option 2) : cas minimal reproductible.
	# xi = 0.3, coefficient = 0.1, Q = 0.029999999999999992 (juste sous D = 0.03). Sans recalage : INVARIANT_VIOLATION.
	var rq_min := _req(1, 1, 0, 0.3, [[1, 0.1]])
	# Stock juste sous D = xi × coefficient, calculé comme dans la sonde (D × (1 - 2^-52)) : le littéral 0.02999... ne garantit pas le même double.
	var stock_min: float = (0.3 * 0.1) * (1.0 - 2.220446049250313e-16)
	t.ok(stock_min < 0.3 * 0.1, "garde : stock_min strictement inférieur à la demande")
	var r16d: AllocationResult = _result(alloc.resolve_concurrent(_reqs([rq_min]), _cells([_cell(0, {1: stock_min})])))
	t.ok(r16d != null, "recalage : cas minimal accepté")
	t.ok(r16d != null and r16d.allocations[0].xi_effective <= 0.3, "recalage : xi_eff ≤ xi_max (jamais augmenté)")
	t.ok(r16d != null and r16d.allocations[0].xi_effective > 0.3 * 0.999, "recalage : correction de l'ordre de l'arrondi seulement")
	t.ok(r16d != null and _consumed(r16d, 0, 1) <= stock_min, "recalage : consommation ≤ stock exact")
	# 16c. Second cas reproductible (coefficient 0.2) et cas limite où Q = D exactement (pas de correction).
	var r16e: AllocationResult = _result(alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 0.3, [[1, 0.2]])]), _cells([_cell(0, {1: (0.3 * 0.2) * (1.0 - 2.220446049250313e-16)})])))
	t.ok(r16e != null and _consumed(r16e, 0, 1) <= (0.3 * 0.2) * (1.0 - 2.220446049250313e-16), "recalage : second cas, consommation ≤ stock")
	var r16f: AllocationResult = _result(alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 0.3, [[1, 0.1]])]), _cells([_cell(0, {1: 0.3 * 0.1})])))
	t.ok(r16f != null and _consumed(r16f, 0, 1) <= 0.3 * 0.1, "Q = D : consommation ≤ stock sans recalage nécessaire")
	# 16d. Déterminisme du recalage.
	var r16g: AllocationResult = _result(alloc.resolve_concurrent(_reqs([rq_min]), _cells([_cell(0, {1: stock_min})])))
	t.ok(r16d != null and r16g != null and r16d.allocations[0].xi_effective == r16g.allocations[0].xi_effective, "recalage : déterministe")

	# 17. Stock interne corrompu : INVARIANT_VIOLATION (négatif, NaN, +inf).
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 2.0, [[1, 2.0]])]), _cells([_cell(0, {1: -1.0})])), OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock négatif")
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 2.0, [[1, 2.0]])]), _cells([_cell(0, {1: NAN})])), OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock NaN")
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 2.0, [[1, 2.0]])]), _cells([_cell(0, {1: INF})])), OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock +inf")

	# 18. Débordement dans une agrégation : D = 1e308 + 1e308 = +inf (NUMERIC_OVERFLOW).
	_expect_error(t, alloc.resolve_concurrent(_reqs([_req(1, 1, 0, 1e308, [[1, 1.0]]), _req(2, 2, 0, 1e308, [[1, 1.0]])]), _cells([_cell(0, {1: 1.7e308})])), OpResult.ErrorCategory.NUMERIC_OVERFLOW, "débordement d'agrégation")

	# 19. Absence de mutation : cellules et demandes inchangées après résolution.
	var cell_m: Cell = _cell(0, {1: 10.0, 2: 6.0, 3: 4.0})
	var before_m: Dictionary = cell_m.substances.duplicate()
	var rq_m: ReactionRequest = _req(1, 1, 0, 4.0, [[1, 1.0], [2, 2.0]])
	var xi_before: float = rq_m.xi_max
	var req_before: float = rq_m.reactants[1].required_quantity
	alloc.resolve_concurrent(_reqs([rq_m]), _cells([cell_m]))
	t.ok(cell_m.substances == before_m, "aucune mutation de la cellule")
	t.ok(rq_m.xi_max == xi_before and rq_m.reactants[1].required_quantity == req_before, "aucune mutation des demandes")

	# 20. Traçabilité neutralized_by_cell : clés présentes pour les substances demandées, valeur 0 en M1.
	t.ok(res3 != null and res3.neutralized_by_cell[0].has(1) and res3.neutralized_by_cell[0].has(3), "neutralisé : clés des substances demandées")
	t.ok(res3 != null and res3.neutralized_by_cell[0][2] == 0.0, "neutralisé : valeur 0 (τ = 0)")

	# 21. Déterminisme : deux résolutions identiques donnent les mêmes valeurs.
	var res21: AllocationResult = _result(alloc.resolve_concurrent(_reqs([rq_c1, rq_c2]), _cells([_cell(0, stocks_c)])))
	t.ok(res21 != null and _xi_for(res21, 1) == _xi_for(res3, 1) and _consumed(res21, 0, 2) == _consumed(res3, 0, 2), "déterminisme : résultats identiques")

	# 22. Ordre des allocations : cellule 0 avant cellule 1 quelle que soit l'entrée.
	var res22: AllocationResult = _result(alloc.resolve_concurrent(_reqs([_req(1, 1, 1, 4.0, [[1, 2.0]]), _req(2, 1, 0, 4.0, [[1, 2.0]])]), _cells([_cell(0, {1: 10.0}), _cell(1, {1: 10.0})])))
	t.ok(res22 != null and res22.allocations[0].cell_id == 0, "ordre : première allocation dans la cellule 0")

	# 23. Invariant C_total ≤ Q (exemple C) : aucun dépassement de stock. Comparaison exacte, sans tolérance.
	t.ok(res3 != null and _consumed(res3, 0, 1) <= 10.0, "invariant : A consommé ≤ 10")
	t.ok(res3 != null and _consumed(res3, 0, 2) <= 6.0, "invariant : B consommé ≤ 6")
	t.ok(res3 != null and _consumed(res3, 0, 3) <= 4.0, "invariant : C consommé ≤ 4")


func expected_assertions() -> int:
	return 90
