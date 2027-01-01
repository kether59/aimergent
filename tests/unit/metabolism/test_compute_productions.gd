# AIMERGENT M1 — Tests de MetabolismEngine.compute_productions (03 §2.D, §6 ; 04 §5.3 cas 16, 19, 20, 23 ;
# CR-04, CR-13, CR-14 ; D6, D9).
# Convention : expose `run_test(t: TestHarness)` et `expected_assertions()`.
#
# Périmètre : production par allocation uniquement. Aucune consommation, aucun stock lu ou écrit.
# Valeurs exactement représentables (0.5, 2.0, 1.0...), sauf le cas d'ordre (0.1, 0.2, 0.3) dont
# l'attendu est écrit dans le même ordre d'addition que le contrat : (0.1 + 0.2) + 0.3.

class_name TestComputeProductions
extends RefCounted


# Réaction de test : products = [[substance_id, coefficient], ...].
func _rx(rid: int, products: Array) -> MetabolicReaction:
	var rx := MetabolicReaction.new(rid)
	for entry in products:
		rx.products.append(entry)
	return rx


# Entrées : tableau de [organism_id, reaction_id, cell_id, xi_effective].
func _result(entries: Array) -> AllocationResult:
	var res := AllocationResult.new()
	for e in entries:
		res.allocations.append(ReactionAllocation.new(e[0], e[1], e[2], e[3]))
	return res


func _reactions(list: Array) -> Dictionary[int, MetabolicReaction]:
	var d: Dictionary[int, MetabolicReaction] = {}
	for rx in list:
		d[rx.reaction_id] = rx
	return d


func _dict(v: Variant) -> Dictionary:
	if typeof(v) == TYPE_DICTIONARY:
		return v
	return {}


# Valeur P(cell_id, substance_id), ou null si absente.
func _value(prod: Variant, cid: int, sid: int) -> Variant:
	return _dict(_dict(prod).get(cid, {})).get(sid, null)


func _org_ids(res: AllocationResult) -> Array:
	var ids: Array = []
	for a in res.allocations:
		ids.append(a.organism_id)
	return ids


func _check_error(t: TestHarness, r: OpResult, category: int, label: String) -> void:
	t.ok(r.is_error(), label + " : erreur")
	t.eq(r.get_error_category(), category, label + " : catégorie")
	t.eq(r.get_value(), null, label + " : aucun résultat partiel")


func run_test(t: TestHarness) -> void:
	var engine := MetabolismEngine.new()

	# --- Calculs normaux -------------------------------------------------------------------

	# 1. Une allocation, un produit : 0.5 × 2.0 = 1.0 dans la cellule 1.
	var r1: OpResult = engine.compute_productions(_result([[1, 1, 1, 0.5]]), _reactions([_rx(1, [[3, 2.0]])]))
	t.ok(not r1.is_error(), "1 : une allocation, un produit : succès")
	t.eq(_value(r1.get_value(), 1, 3), 1.0, "1 : P(1, 3) = 0.5 × 2.0")
	t.eq(_dict(r1.get_value()).size(), 1, "1 : une seule cellule produite")

	# 2. Plusieurs produits : 2.0 × 1.0 et 2.0 × 0.5.
	var r2: OpResult = engine.compute_productions(_result([[1, 1, 1, 2.0]]), _reactions([_rx(1, [[3, 1.0], [4, 0.5]])]))
	t.ok(not r2.is_error(), "2 : plusieurs produits : succès")
	t.eq(_value(r2.get_value(), 1, 3), 2.0, "2 : P(1, 3)")
	t.eq(_value(r2.get_value(), 1, 4), 1.0, "2 : P(1, 4)")
	t.eq(_dict(_dict(r2.get_value()).get(1, {})).size(), 2, "2 : deux substances dans la cellule 1")

	# 3. Deux organismes, même réaction, même cellule et même substance : 1.0 + 0.5 = 1.5.
	var r3: OpResult = engine.compute_productions(
		_result([[1, 1, 1, 1.0], [2, 1, 1, 0.5]]),
		_reactions([_rx(1, [[3, 1.0]])]))
	t.ok(not r3.is_error(), "3 : deux allocations, même substance, même cellule : succès")
	t.eq(_value(r3.get_value(), 1, 3), 1.5, "3 : contributions additionnées")

	# 4. Même substance dans deux cellules : pas de propagation entre cellules.
	var r4: OpResult = engine.compute_productions(
		_result([[1, 1, 1, 1.0], [1, 1, 2, 2.0]]),
		_reactions([_rx(1, [[3, 1.0]])]))
	t.ok(not r4.is_error(), "4 : même substance, deux cellules : succès")
	t.eq(_value(r4.get_value(), 1, 3), 1.0, "4 : P(1, 3) cellule 1")
	t.eq(_value(r4.get_value(), 2, 3), 2.0, "4 : P(2, 3) cellule 2")

	# 5. Deux réactions du même organisme, produits différents, même cellule.
	var r5: OpResult = engine.compute_productions(
		_result([[1, 1, 1, 1.0], [1, 2, 1, 2.0]]),
		_reactions([_rx(1, [[3, 1.0]]), _rx(2, [[4, 1.0]])]))
	t.ok(not r5.is_error(), "5 : deux réactions, deux substances : succès")
	t.eq(_value(r5.get_value(), 1, 3), 1.0, "5 : P(1, 3)")
	t.eq(_value(r5.get_value(), 1, 4), 2.0, "5 : P(1, 4)")

	# 6. Deux réactions du même organisme produisant la même substance : 2.0 × 1.0 + 2.0 × 0.5 = 3.0.
	var r6: OpResult = engine.compute_productions(
		_result([[1, 1, 1, 2.0], [1, 2, 1, 2.0]]),
		_reactions([_rx(1, [[3, 1.0]]), _rx(2, [[3, 0.5]])]))
	t.ok(not r6.is_error(), "6 : deux réactions, même substance : succès")
	t.eq(_value(r6.get_value(), 1, 3), 3.0, "6 : contributions de deux réactions additionnées")

	# 7. xi_effective = 0 : les clés des produits existent avec 0.0.
	var r7: OpResult = engine.compute_productions(
		_result([[1, 1, 1, 0.0]]),
		_reactions([_rx(1, [[3, 1.0], [4, 2.0]])]))
	t.ok(not r7.is_error(), "7 : xi nul : succès")
	t.eq(_value(r7.get_value(), 1, 3), 0.0, "7 : clé 3 présente avec 0.0")
	t.eq(_value(r7.get_value(), 1, 4), 0.0, "7 : clé 4 présente avec 0.0")
	t.eq(_dict(_dict(r7.get_value()).get(1, {})).size(), 2, "7 : aucune clé supprimée")

	# 8. Aucune allocation : succès avec dictionnaire vide.
	var r8: OpResult = engine.compute_productions(_result([]), _reactions([]))
	t.ok(not r8.is_error(), "8 : aucune allocation : succès")
	t.ok(typeof(r8.get_value()) == TYPE_DICTIONARY and (r8.get_value() as Dictionary).is_empty(), "8 : dictionnaire vide")

	# --- Ordre et reproductibilité ---------------------------------------------------------

	# Trois contributions dans la même cellule et la même substance : attendu (0.1 + 0.2) + 0.3,
	# soit l'ordre canonique organism_id 1, 2, 3.
	var reactions_abc: Dictionary[int, MetabolicReaction] = _reactions([_rx(1, [[3, 1.0]])])
	var expected_sum: float = (0.1 + 0.2) + 0.3

	# 9. Ordre canonique et ordre inversé donnent la même valeur, bit à bit.
	var r9_asc: OpResult = engine.compute_productions(
		_result([[1, 1, 1, 0.1], [2, 1, 1, 0.2], [3, 1, 1, 0.3]]), reactions_abc)
	var r9_desc: OpResult = engine.compute_productions(
		_result([[3, 1, 1, 0.3], [2, 1, 1, 0.2], [1, 1, 1, 0.1]]), reactions_abc)
	t.eq(_value(r9_asc.get_value(), 1, 3), expected_sum, "9 : ordre canonique : somme attendue")
	t.eq(_value(r9_desc.get_value(), 1, 3), expected_sum, "9 : ordre inversé : même somme bit à bit")

	# 10. Les six permutations d'entrée donnent exactement la même valeur.
	var base: Array = [[1, 1, 1, 0.1], [2, 1, 1, 0.2], [3, 1, 1, 0.3]]
	var perms: Array = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
	for p: Array in perms:
		var entries: Array = []
		for i: int in p:
			entries.append(base[i])
		var rp: OpResult = engine.compute_productions(_result(entries), reactions_abc)
		t.eq(_value(rp.get_value(), 1, 3), expected_sum, "10 : permutation " + str(p) + " : même valeur bit à bit")

	# 11. Le tableau d'allocations reçu n'est pas réordonné.
	var res11: AllocationResult = _result([[3, 1, 1, 0.3], [1, 1, 1, 0.1], [2, 1, 1, 0.2]])
	engine.compute_productions(res11, reactions_abc)
	t.eq(_org_ids(res11), [3, 1, 2], "11 : ordre d'entrée des allocations conservé")

	# 12. Entrées inchangées après succès : allocations, réactions, dictionnaire.
	var res12: AllocationResult = _result([[2, 1, 1, 0.5], [1, 1, 1, 1.5]])
	var reactions12: Dictionary[int, MetabolicReaction] = _reactions([_rx(1, [[3, 2.0], [4, 1.0]])])
	var products_before: Array = reactions12[1].products.duplicate(true)
	var xi_before: Array = [res12.allocations[0].xi_effective, res12.allocations[1].xi_effective]
	var ids_before: Array = _org_ids(res12)
	var size_before: int = reactions12.size()
	engine.compute_productions(res12, reactions12)
	t.eq(reactions12[1].products, products_before, "12 : produits de la réaction inchangés")
	t.eq([res12.allocations[0].xi_effective, res12.allocations[1].xi_effective] == xi_before and _org_ids(res12) == ids_before, true, "12 : allocations inchangées")
	t.eq(reactions12.size(), size_before, "12 : dictionnaire de réactions inchangé")

	# 13. Déterminisme : deux appels identiques, même résultat et même statut.
	var r13a: OpResult = engine.compute_productions(res12, reactions12)
	var r13b: OpResult = engine.compute_productions(res12, reactions12)
	t.ok(not r13a.is_error() and not r13b.is_error(), "13 : deux appels : succès")
	t.eq(r13a.get_value(), r13b.get_value(), "13 : deux appels : résultat identique")

	# --- Erreurs de configuration (INVALID_CONFIG, INVALID_VALUE, INVALID_TYPE) ---

	# 14. Réaction référencée absente.
	_check_error(t,
		engine.compute_productions(_result([[1, 9, 1, 1.0]]), _reactions([_rx(1, [[3, 1.0]])])),
		OpResult.ErrorCategory.INVALID_CONFIG, "14 : réaction absente")

	# 15. Clé de dictionnaire 5 associée à une réaction dont le reaction_id vaut 7.
	var mismatch: Dictionary[int, MetabolicReaction] = {5: _rx(7, [[3, 1.0]])}
	_check_error(t,
		engine.compute_productions(_result([[1, 5, 1, 1.0]]), mismatch),
		OpResult.ErrorCategory.INVALID_CONFIG, "15 : clé et reaction_id incohérents")

	# 16. Produit mal formé (une seule valeur).
	_check_error(t,
		engine.compute_productions(_result([[1, 1, 1, 1.0]]), _reactions([_rx(1, [[3]])])),
		OpResult.ErrorCategory.INVALID_CONFIG, "16 : produit mal formé")

	# 17. Identifiant de substance produit nul.
	_check_error(t,
		engine.compute_productions(_result([[1, 1, 1, 1.0]]), _reactions([_rx(1, [[0, 1.0]])])),
		OpResult.ErrorCategory.INVALID_CONFIG, "17 : identifiant de substance 0")

	# 18. Identifiant de substance de type chaîne.
	_check_error(t,
		engine.compute_productions(_result([[1, 1, 1, 1.0]]), _reactions([_rx(1, [["3", 1.0]])])),
		OpResult.ErrorCategory.INVALID_TYPE, "18 : identifiant non entier")

	# 19. Coefficient de type chaîne.
	_check_error(t,
		engine.compute_productions(_result([[1, 1, 1, 1.0]]), _reactions([_rx(1, [[3, "2"]])])),
		OpResult.ErrorCategory.INVALID_TYPE, "19 : coefficient non numérique")

	# 20. Coefficient NaN.
	_check_error(t,
		engine.compute_productions(_result([[1, 1, 1, 1.0]]), _reactions([_rx(1, [[3, NAN]])])),
		OpResult.ErrorCategory.INVALID_VALUE, "20 : coefficient NaN")

	# 21. Coefficient nul (le validateur impose un coefficient strictement positif).
	_check_error(t,
		engine.compute_productions(_result([[1, 1, 1, 1.0]]), _reactions([_rx(1, [[3, 0.0]])])),
		OpResult.ErrorCategory.INVALID_CONFIG, "21 : coefficient nul")

	# 22. Coefficient négatif.
	_check_error(t,
		engine.compute_productions(_result([[1, 1, 1, 1.0]]), _reactions([_rx(1, [[3, -1.0]])])),
		OpResult.ErrorCategory.INVALID_CONFIG, "22 : coefficient négatif")

	# 23. result nul : incohérence d'un résultat interne de confiance (D9) -> INVARIANT_VIOLATION.
	_check_error(t,
		engine.compute_productions(null, _reactions([_rx(1, [[3, 1.0]])])),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "23 : result nul")

	# 24. Allocation nulle dans la liste : même classification (D9).
	var res24 := AllocationResult.new()
	res24.allocations.append(null)
	_check_error(t,
		engine.compute_productions(res24, _reactions([_rx(1, [[3, 1.0]])])),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "24 : allocation nulle")

	# --- Invariants internes (INVARIANT_VIOLATION) -----------------------------------------

	var reactions_ok: Dictionary[int, MetabolicReaction] = _reactions([_rx(1, [[3, 1.0]])])

	# 25. xi_effective négatif.
	_check_error(t,
		engine.compute_productions(_result([[1, 1, 1, -1.0]]), reactions_ok),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "25 : xi négatif")

	# 26. xi_effective NaN.
	_check_error(t,
		engine.compute_productions(_result([[1, 1, 1, NAN]]), reactions_ok),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "26 : xi NaN")

	# 27. xi_effective +infini.
	_check_error(t,
		engine.compute_productions(_result([[1, 1, 1, INF]]), reactions_ok),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "27 : xi +infini")

	# 28. xi_effective -infini.
	_check_error(t,
		engine.compute_productions(_result([[1, 1, 1, -INF]]), reactions_ok),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "28 : xi -infini")

	# --- Débordements (NUMERIC_OVERFLOW) ----------------------------------------------------

	# 29. Produit arithmétique non fini : 1e308 × 10.0 = +infini (xi fini).
	_check_error(t,
		engine.compute_productions(_result([[1, 1, 1, 1e308]]), _reactions([_rx(1, [[3, 10.0]])])),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "29 : débordement du produit")

	# 30. Accumulation non finie de deux contributions finies : 1.7e308 + 1.7e308 = +infini.
	_check_error(t,
		engine.compute_productions(
			_result([[1, 1, 1, 1.7e308], [2, 1, 1, 1.7e308]]),
			_reactions([_rx(1, [[3, 1.0]])])),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "30 : débordement de l'accumulation")

	# 31. Témoin : la même contribution seule reste finie, donc le cas 30 vient bien de l'accumulation.
	var r31: OpResult = engine.compute_productions(_result([[1, 1, 1, 1.7e308]]), _reactions([_rx(1, [[3, 1.0]])]))
	t.ok(not r31.is_error(), "31 : contribution seule : succès")
	t.eq(_value(r31.get_value(), 1, 3), 1.7e308, "31 : valeur finie conservée")

	# --- Atomicité --------------------------------------------------------------------------

	# 32. Erreur tardive : la dernière allocation en ordre canonique (cellule 2) est invalide.
	# Aucun résultat partiel ne doit être retourné, même si les allocations précédentes étaient valides.
	_check_error(t,
		engine.compute_productions(
			_result([[1, 1, 2, -1.0], [1, 1, 1, 1.0]]),
			reactions_ok),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "32 : erreur tardive sans résultat partiel")


func expected_assertions() -> int:
	return 93
