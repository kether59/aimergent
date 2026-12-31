# AIMERGENT M1 — Tests de MetabolismEngine.compute_xi_max (03 §2.D, 03 §6 ; 05 §6.2, §11 ; 01 T-06 à T-08).
# Convention : expose `run_test(t: TestHarness)` et `expected_assertions()`.
#
# Périmètre : avancement maximal théorique uniquement. Aucune allocation, consommation, production,
# énergie. Les produits n'entrent pas dans le calcul.
# Règles : limite_debit = 0 -> 0 ; limite NaN, négative ou infinie -> INVALID_VALUE ; absence de clé = 0 UQS ;
# stock enregistré négatif, NaN ou infini -> INVARIANT_VIOLATION (jamais ramené à zéro) ;
# identifiant de substance < 1 -> INVALID_CONFIG (réaction) ; tout intermédiaire non fini -> NUMERIC_OVERFLOW.
# Précondition (non revérifiée ici) : réaction validée par ReactionValidator (doublons interdits).

class_name TestMetabolismEngine
extends RefCounted


# Construit une réaction de test : réactifs [[substance_id, coefficient], ...], produit fixe [3, 1.0].
func _reaction(reactants: Array, limite: float) -> MetabolicReaction:
	var rx := MetabolicReaction.new(1)
	for entry in reactants:
		rx.reactants.append(entry)
	rx.products.append([3, 1.0])
	rx.limite_debit = limite
	return rx


# Construit une cellule à partir d'un dictionnaire {substance_id: quantité en UQS}.
func _cell(stocks: Dictionary) -> Cell:
	var c := Cell.new(1)
	for key in stocks:
		c.substances[key] = stocks[key]
	return c


# Vérifie un résultat attendu en succès : 2 assertions (état puis valeur). Ne lit jamais une valeur d'erreur.
func _check_value(t: TestHarness, r: OpResult, expected: float, label: String) -> void:
	t.ok(not r.is_error(), label + " : résultat OK")
	t.eq(r.get_value() if not r.is_error() else null, expected, label + " : valeur")


# Vérifie une erreur attendue : 2 assertions (présence, catégorie exacte).
func _check_error(t: TestHarness, r: OpResult, category: int, label: String) -> void:
	t.ok(r.is_error(), label + " : erreur")
	t.eq(r.get_error_category(), category, label + " : catégorie")


func run_test(t: TestHarness) -> void:
	var engine := MetabolismEngine.new()

	# 1. Un seul réactif disponible : min(10, 10/2) = 5.
	_check_value(t, engine.compute_xi_max(_reaction([[1, 2.0]], 10.0), _cell({1: 10.0})), 5.0, "réactif unique")

	# 2. Deux réactifs, non limitants (05 §6.6, exemple A) : min(10/2, 2/1, 10) = 2.
	var rx_ab: MetabolicReaction = _reaction([[1, 2.0], [2, 1.0]], 10.0)
	_check_value(t, engine.compute_xi_max(rx_ab, _cell({1: 10.0, 2: 2.0})), 2.0, "deux réactifs (05 §6.6)")

	# 3. Réactif limitant : B = 0.5 fixe min(5, 0.5) = 0.5.
	_check_value(t, engine.compute_xi_max(rx_ab, _cell({1: 10.0, 2: 0.5})), 0.5, "réactif limitant B")

	# 4. Stock insuffisant pour une unité d'avancement : A = 1 (coefficient 2) donne 0.5 UR.
	_check_value(t, engine.compute_xi_max(rx_ab, _cell({1: 1.0, 2: 5.0})), 0.5, "stock insuffisant pour 1 UR")

	# 5. Limite de débit inférieure à la disponibilité : min(1.5, 5, 2) = 1.5.
	_check_value(t, engine.compute_xi_max(_reaction([[1, 2.0], [2, 1.0]], 1.5), _cell({1: 10.0, 2: 2.0})), 1.5, "limite inférieure à la disponibilité")

	# 6. Limite de débit nulle : réaction inactive, même avec des stocks abondants.
	_check_value(t, engine.compute_xi_max(_reaction([[1, 2.0], [2, 1.0]], 0.0), _cell({1: 10.0, 2: 2.0})), 0.0, "limite de débit 0")

	# 7. Réactif absent de la cellule (absence = 0 UQS) : xi_max = 0.
	_check_value(t, engine.compute_xi_max(rx_ab, _cell({1: 10.0})), 0.0, "réactif absent")

	# 8. Plusieurs coefficients : min(12/3, 4/2, 1/0.5, 10) = 2.
	var rx_multi: MetabolicReaction = _reaction([[1, 3.0], [2, 2.0], [4, 0.5]], 10.0)
	_check_value(t, engine.compute_xi_max(rx_multi, _cell({1: 12.0, 2: 4.0, 4: 1.0})), 2.0, "plusieurs coefficients")

	# 9. Réactif présent avec stock nul : xi_max = 0.
	_check_value(t, engine.compute_xi_max(_reaction([[1, 2.0]], 10.0), _cell({1: 0.0})), 0.0, "stock nul d'un réactif")

	# 10. Produit absent de la cellule : sans effet sur xi_max.
	_check_value(t, engine.compute_xi_max(_reaction([[1, 2.0]], 10.0), _cell({1: 10.0})), 5.0, "produit absent de la cellule")

	# 11. Très petit stock positif : exploitable (τ = 0), xi_max conservé et strictement positif.
	# Garde-fou : 1e-308 est lu strictement positif par Godot 4.8 (voir test_stock_reading.gd).
	var tiny: float = 1e-308
	t.ok(tiny > 0.0, "garde : littéral 1e-308 strictement positif")
	var r11: OpResult = engine.compute_xi_max(_reaction([[1, 1.0]], 10.0), _cell({1: tiny}))
	_check_value(t, r11, tiny, "très petit stock positif")
	t.ok(not r11.is_error() and (r11.get_value() as float) > 0.0, "très petit stock positif : xi_max strictement positif")

	# 12. Débordement intermédiaire : 1.7e308 / 1e-308 n'est pas fini.
	_check_error(t, engine.compute_xi_max(_reaction([[1, 1e-308]], 10.0), _cell({1: 1.7e308})), OpResult.ErrorCategory.NUMERIC_OVERFLOW, "débordement intermédiaire")

	# 13-15. Limite de débit NaN, négative, infinie : INVALID_VALUE.
	_check_error(t, engine.compute_xi_max(_reaction([[1, 2.0]], NAN), _cell({1: 10.0})), OpResult.ErrorCategory.INVALID_VALUE, "limite NaN")
	_check_error(t, engine.compute_xi_max(_reaction([[1, 2.0]], -1.0), _cell({1: 10.0})), OpResult.ErrorCategory.INVALID_VALUE, "limite négative")
	_check_error(t, engine.compute_xi_max(_reaction([[1, 2.0]], INF), _cell({1: 10.0})), OpResult.ErrorCategory.INVALID_VALUE, "limite infinie")

	# 16-19. Coefficient nul ou négatif : INVALID_CONFIG (réaction) ; NaN ou infini : INVALID_VALUE (03 §2.B).
	_check_error(t, engine.compute_xi_max(_reaction([[1, 0.0]], 10.0), _cell({1: 10.0})), OpResult.ErrorCategory.INVALID_CONFIG, "coefficient 0")
	_check_error(t, engine.compute_xi_max(_reaction([[1, NAN]], 10.0), _cell({1: 10.0})), OpResult.ErrorCategory.INVALID_VALUE, "coefficient NaN")
	_check_error(t, engine.compute_xi_max(_reaction([[1, -1.0]], 10.0), _cell({1: 10.0})), OpResult.ErrorCategory.INVALID_CONFIG, "coefficient négatif")
	_check_error(t, engine.compute_xi_max(_reaction([[1, INF]], 10.0), _cell({1: 10.0})), OpResult.ErrorCategory.INVALID_VALUE, "coefficient infini")

	# 20. Coefficient d'un type non numérique : INVALID_TYPE.
	_check_error(t, engine.compute_xi_max(_reaction([[1, "2"]], 10.0), _cell({1: 10.0})), OpResult.ErrorCategory.INVALID_TYPE, "coefficient chaîne")

	# 21-24. Stock enregistré corrompu (négatif, NaN, +inf, -inf) : INVARIANT_VIOLATION, cellule intacte.
	var corrupt_values: Array = [-1.0, NAN, INF, -INF]
	var corrupt_labels: Array = ["négatif", "NaN", "+inf", "-inf"]
	for i in corrupt_values.size():
		var cell_bad: Cell = _cell({1: corrupt_values[i]})
		var before_bad: Dictionary = cell_bad.substances.duplicate()
		var rb: OpResult = engine.compute_xi_max(_reaction([[1, 2.0]], 10.0), cell_bad)
		_check_error(t, rb, OpResult.ErrorCategory.INVARIANT_VIOLATION, "stock enregistré " + corrupt_labels[i])
		# Comparaison textuelle : NaN != NaN, mais str(NaN) == str(NaN).
		t.ok(str(cell_bad.substances[1]) == str(before_bad[1]), "stock enregistré " + corrupt_labels[i] + " : valeur stockée non modifiée")

	# 25. Réaction nulle : INVALID_VALUE.
	_check_error(t, engine.compute_xi_max(null, _cell({1: 10.0})), OpResult.ErrorCategory.INVALID_VALUE, "réaction nulle")

	# 26. Cellule nulle : INVALID_CELL.
	_check_error(t, engine.compute_xi_max(_reaction([[1, 2.0]], 10.0), null), OpResult.ErrorCategory.INVALID_CELL, "cellule nulle")

	# 27. Aucun réactif : INVALID_CONFIG.
	_check_error(t, engine.compute_xi_max(_reaction([], 10.0), _cell({1: 10.0})), OpResult.ErrorCategory.INVALID_CONFIG, "aucun réactif")

	# 28. Identifiant non entier : INVALID_TYPE.
	_check_error(t, engine.compute_xi_max(_reaction([[1.0, 2.0]], 10.0), _cell({1: 10.0})), OpResult.ErrorCategory.INVALID_TYPE, "identifiant flottant")

	# 29-30. Identifiant nul ou négatif : INVALID_VALUE, dictionnaire non consulté (cellule intacte).
	var cell_id0: Cell = _cell({1: 10.0})
	_check_error(t, engine.compute_xi_max(_reaction([[0, 2.0]], 10.0), cell_id0), OpResult.ErrorCategory.INVALID_CONFIG, "identifiant 0")
	t.ok(cell_id0.substances == {1: 10.0}, "identifiant 0 : cellule non modifiée")
	var cell_idneg: Cell = _cell({1: 10.0})
	_check_error(t, engine.compute_xi_max(_reaction([[-1, 2.0]], 10.0), cell_idneg), OpResult.ErrorCategory.INVALID_CONFIG, "identifiant négatif")
	t.ok(cell_idneg.substances == {1: 10.0}, "identifiant négatif : cellule non modifiée")

	# 31. Entrée de réactif mal formée (trois éléments) : INVALID_CONFIG.
	_check_error(t, engine.compute_xi_max(_reaction([[1, 2.0, 3.0]], 10.0), _cell({1: 10.0})), OpResult.ErrorCategory.INVALID_CONFIG, "entrée mal formée")

	# 32. Absence de modification de la cellule après un calcul réussi.
	var cell_ref: Cell = _cell({1: 10.0, 2: 2.0})
	var before: Dictionary = cell_ref.substances.duplicate()
	engine.compute_xi_max(rx_ab, cell_ref)
	t.ok(cell_ref.substances == before, "calcul réussi : cellule non modifiée")
	t.eq(cell_ref.substances.size(), 2, "calcul réussi : aucune clé créée ni supprimée")

	# 33. Absence de modification de la réaction après le calcul.
	var reactants_before: Array = rx_ab.reactants.duplicate(true)
	var limite_before: float = rx_ab.limite_debit
	engine.compute_xi_max(rx_ab, cell_ref)
	t.ok(rx_ab.reactants == reactants_before, "calcul : réactifs de la réaction inchangés")
	t.eq(rx_ab.limite_debit, limite_before, "calcul : limite_debit inchangée")

	# 34. Déterminisme : deux appels identiques donnent le même résultat.
	var first: OpResult = engine.compute_xi_max(rx_ab, cell_ref)
	var second: OpResult = engine.compute_xi_max(rx_ab, cell_ref)
	t.ok(not first.is_error() and not second.is_error(), "deux appels : résultats OK")
	t.eq(second.get_value() if not second.is_error() else null, first.get_value() if not first.is_error() else null, "deux appels identiques : même xi_max")


func expected_assertions() -> int:
	return 76
