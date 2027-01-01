# AIMERGENT M1 — Tests de EnvironmentGrid.commit_reactions (03 §2.C, §6 ; 04 §5.3.G ; CR-01 à CR-17 ; D1).
# Convention : expose `run_test(t: TestHarness)` et `expected_assertions()`.
#
# Contrat : Q_final = (Q − C) + P, C ≤ Q exact, aucun epsilon, aucun clamp, validation complète puis écriture
# unique. Valeur de succès : OpResult.ok(n) avec n = couples (cell_id, substance_id) dont le stock final diffère
# exactement du stock initial ; OpResult.ok_empty() si n = 0.
#
# Littéraux : 15 chiffres significatifs au plus. Les valeurs limites utilisent des expressions exactes
# (pow pour les minima denormaux, somme de littéraux) ; 1.7e308 est un littéral valide.

class_name TestCommitReactions
extends RefCounted


# Cellules 0..n-1 ; stocks[i] = {substance_id: quantité} de la cellule i.
func _cells(stocks: Array) -> Array[Cell]:
	var cells: Array[Cell] = []
	for i in stocks.size():
		var c := Cell.new(i)
		var s: Dictionary = stocks[i]
		for sid in s:
			c.substances[sid] = s[sid]
		cells.append(c)
	return cells


# Flux aplatis : liste de [cell_id, substance_id, quantité] -> dictionnaire imbriqué.
func _flows(list: Array) -> Dictionary[int, Dictionary]:
	var d: Dictionary[int, Dictionary] = {}
	for e in list:
		if not d.has(e[0]):
			d[e[0]] = {}
		var inner: Dictionary = d[e[0]]
		inner[e[1]] = e[2]
	return d


func _stock(cells: Array[Cell], cid: int, sid: int) -> Variant:
	return cells[cid].substances.get(sid, null)


# Instantané exact des cellules (var_to_str distingue les valeurs float, y compris NaN).
func _snapshot(cells: Array[Cell]) -> Array:
	var snap: Array = []
	for c in cells:
		snap.append(var_to_str(c.substances))
	return snap


func _unchanged(cells: Array[Cell], snap: Array) -> bool:
	return _snapshot(cells) == snap


func _check_ok(t: TestHarness, r: OpResult, n: int, label: String) -> void:
	t.ok(r.get_status() == OpResult.OpStatus.OK, label + " : statut OK")
	t.eq(r.get_value(), n, label + " : nombre de couples modifiés")


func _check_empty(t: TestHarness, r: OpResult, label: String) -> void:
	t.ok(r.get_status() == OpResult.OpStatus.OK_EMPTY, label + " : statut OK_EMPTY")
	t.eq(r.get_value(), null, label + " : aucune valeur")


func _check_error(t: TestHarness, r: OpResult, category: int, label: String) -> void:
	t.ok(r.is_error(), label + " : erreur")
	t.eq(r.get_error_category(), category, label + " : catégorie")
	t.eq(r.get_value(), null, label + " : aucun résultat partiel")


func run_test(t: TestHarness) -> void:
	var empty: Dictionary[int, Dictionary] = {}
	# Plus petit flottant positif exact. Les littéraux denormaux (5e-324) sont lus comme 0.0 par le parseur
	# de Godot 4.8 : ils rendraient les tests vides. pow(2, −1074) est exact.
	var tiny: float = pow(2.0, -1074.0)
	var tiny2: float = pow(2.0, -1073.0)

	# --- 5.1 Cas nominaux -----------------------------------------------------------------

	# N1. Consommation seule : 5.0 − 2.0 = 3.0.
	var c1 := _cells([{1: 5.0}])
	_check_ok(t, EnvironmentGrid.commit_reactions(c1, _flows([[0, 1, 2.0]]), empty), 1, "N1 consommation seule")
	t.eq(_stock(c1, 0, 1), 3.0, "N1 stock final 3.0")

	# N2. Production seule, cellule sans entrée : la clé est créée, 0 + 1.5 = 1.5.
	var c2 := _cells([{}])
	_check_ok(t, EnvironmentGrid.commit_reactions(c2, empty, _flows([[0, 2, 1.5]])), 1, "N2 production seule")
	t.eq(_stock(c2, 0, 2), 1.5, "N2 stock créé à 1.5")

	# N3. Consommation et production de la même substance : (5.0 − 2.0) + 1.0 = 4.0, une seule mise à jour.
	var c3 := _cells([{1: 5.0}])
	_check_ok(t, EnvironmentGrid.commit_reactions(c3, _flows([[0, 1, 2.0]]), _flows([[0, 1, 1.0]])), 1, "N3 consommation et production")
	t.eq(_stock(c3, 0, 1), 4.0, "N3 stock final 4.0")

	# N4. Plusieurs substances dans une cellule : s1 = 5 − 2 = 3, s2 = 3 + 1 = 4, deux couples.
	var c4 := _cells([{1: 5.0, 2: 3.0}])
	_check_ok(t, EnvironmentGrid.commit_reactions(c4, _flows([[0, 1, 2.0]]), _flows([[0, 2, 1.0]])), 2, "N4 deux substances")
	t.eq(_stock(c4, 0, 1), 3.0, "N4 substance 1")
	t.eq(_stock(c4, 0, 2), 4.0, "N4 substance 2")

	# N5. Plusieurs cellules : cellule 0 consomme 1.0 (stock 1.0 -> 0.0), cellule 1 produit 2.0 (4.0 -> 6.0).
	var c5 := _cells([{1: 1.0}, {1: 4.0}])
	_check_ok(t, EnvironmentGrid.commit_reactions(c5, _flows([[0, 1, 1.0]]), _flows([[1, 1, 2.0]])), 2, "N5 deux cellules")
	t.eq(_stock(c5, 0, 1), 0.0, "N5 cellule 0 à zéro (clé conservée)")
	t.eq(_stock(c5, 1, 1), 6.0, "N5 cellule 1")

	# N6. Stock initial nul (absent) : production seule, clé créée. Compté une fois.
	var c6 := _cells([{}])
	_check_ok(t, EnvironmentGrid.commit_reactions(c6, empty, _flows([[0, 1, 2.0]])), 1, "N6 stock initial absent")
	t.eq(_stock(c6, 0, 1), 2.0, "N6 stock créé")

	# N7. Consommation nulle : aucune modification.
	var c7 := _cells([{1: 5.0}])
	_check_empty(t, EnvironmentGrid.commit_reactions(c7, _flows([[0, 1, 0.0]]), empty), "N7 consommation nulle")
	t.eq(_stock(c7, 0, 1), 5.0, "N7 stock inchangé")

	# N8. Production nulle sur cellule sans entrée : aucune clé créée.
	var c8 := _cells([{}])
	_check_empty(t, EnvironmentGrid.commit_reactions(c8, empty, _flows([[0, 1, 0.0]])), "N8 production nulle")
	t.ok(not c8[0].substances.has(1), "N8 clé absente non créée")

	# N9. Aucun flux : sortie OK_EMPTY, stocks inchangés.
	var c9 := _cells([{1: 5.0}])
	_check_empty(t, EnvironmentGrid.commit_reactions(c9, empty, empty), "N9 aucun flux")
	t.eq(_stock(c9, 0, 1), 5.0, "N9 stock inchangé")

	# N10. Stock final exactement nul : la clé existe à 0.0 et le couple est compté.
	var c10 := _cells([{1: 2.0}])
	_check_ok(t, EnvironmentGrid.commit_reactions(c10, _flows([[0, 1, 2.0]]), empty), 1, "N10 stock final nul")
	t.eq(_stock(c10, 0, 1), 0.0, "N10 stock final 0.0")

	# N11. Production qui augmente un stock existant : 1.0 + 3.0 = 4.0.
	var c11 := _cells([{1: 1.0}])
	_check_ok(t, EnvironmentGrid.commit_reactions(c11, empty, _flows([[0, 1, 3.0]])), 1, "N11 production sur stock existant")
	t.eq(_stock(c11, 0, 1), 4.0, "N11 stock 4.0")

	# N12. Flux non nuls qui se compensent exactement : stock final identique, donc OK_EMPTY.
	var c12 := _cells([{1: 1.0}])
	_check_empty(t, EnvironmentGrid.commit_reactions(c12, _flows([[0, 1, 0.5]]), _flows([[0, 1, 0.5]])), "N12 flux compensés")
	t.eq(_stock(c12, 0, 1), 1.0, "N12 stock identique")

	# --- 5.2 Cas limites numériques ------------------------------------------------------

	# L1. Consommation exactement égale au stock (décimaux non représentables) : 0.1 + 0.2 − (0.1 + 0.2) = 0.
	var q1: float = 0.1 + 0.2
	var c13 := _cells([{1: q1}])
	_check_ok(t, EnvironmentGrid.commit_reactions(c13, _flows([[0, 1, q1]]), empty), 1, "L1 C = Q exact")
	t.eq(_stock(c13, 0, 1), 0.0, "L1 stock final 0.0")

	# L2. Consommation d'un ULP au-delà du stock : refusée (comparaison stricte).
	var c14 := _cells([{1: 1.0}])
	var snap14 := _snapshot(c14)
	_check_error(t, EnvironmentGrid.commit_reactions(c14, _flows([[0, 1, 1.0 + pow(2.0, -52.0)]]), empty),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "L2 C = Q + 1 ULP")
	t.ok(_unchanged(c14, snap14), "L2 stock inchangé")

	# L2b. Une production ne finance pas une consommation du même cycle : C > Q est refusé même si Q + P ≥ C.
	var c14b := _cells([{1: 1.0}])
	var snap14b := _snapshot(c14b)
	_check_error(t, EnvironmentGrid.commit_reactions(c14b, _flows([[0, 1, 2.0]]), _flows([[0, 1, 5.0]])),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "L2b production ne finance pas la consommation")
	t.ok(_unchanged(c14b, snap14b), "L2b stock inchangé")

	# L2c. Dépassement d'un ULP compensé par une production : Q_final reste positif, donc seule la comparaison
	# exacte C ≤ Q peut rejeter le cas (un epsilon l'accepterait). Le contrôle Q_final < 0 ne suffit pas ici.
	var c14c := _cells([{1: 1.0}])
	var snap14c := _snapshot(c14c)
	_check_error(t, EnvironmentGrid.commit_reactions(c14c, _flows([[0, 1, 1.0 + pow(2.0, -52.0)]]), _flows([[0, 1, 1.0]])),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "L2c dépassement d'un ULP compensé")
	t.ok(_unchanged(c14c, snap14c), "L2c stock inchangé")

	# Précondition : tiny est strictement positif et tiny2 = 2 × tiny (sinon les tests L3 à L6 seraient vides).
	t.ok(tiny > 0.0 and tiny * 2.0 == tiny2, "L précondition : plus petit flottant positif exact")

	# L3. Consommation supérieure au plus petit flottant positif du stock : refusée.
	var c15 := _cells([{1: tiny}])
	var snap15 := _snapshot(c15)
	_check_error(t, EnvironmentGrid.commit_reactions(c15, _flows([[0, 1, tiny2]]), empty),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "L3 C = 2 × Q minimal")
	t.ok(_unchanged(c15, snap15), "L3 stock inchangé")

	# L4. Stock initial très faible mais strictement positif, entièrement consommé : tiny − tiny = 0.
	var c16 := _cells([{1: tiny}])
	_check_ok(t, EnvironmentGrid.commit_reactions(c16, _flows([[0, 1, tiny]]), empty), 1, "L4 stock minimal consommé")
	t.eq(_stock(c16, 0, 1), 0.0, "L4 stock final 0.0")

	# L5. Production très faible strictement positive sur stock nul : créée telle quelle.
	var c17 := _cells([{}])
	_check_ok(t, EnvironmentGrid.commit_reactions(c17, empty, _flows([[0, 1, tiny]])), 1, "L5 production minimale")
	t.eq(_stock(c17, 0, 1), tiny, "L5 valeur minimale conservée")

	# L6. Production très faible sur stock 1.0 : 1.0 + tiny = 1.0 en float64 ; pas de modification, donc OK_EMPTY.
	var c18 := _cells([{1: 1.0}])
	_check_empty(t, EnvironmentGrid.commit_reactions(c18, empty, _flows([[0, 1, tiny]])), "L6 production négligeable")
	t.eq(_stock(c18, 0, 1), 1.0, "L6 stock inchangé (arrondi exact IEEE 754)")

	# L7. Somme finale non finie : (1.7e308 − 0) + 1.7e308 = +inf.
	var c19 := _cells([{1: 1.7e308}])
	var snap19 := _snapshot(c19)
	_check_error(t, EnvironmentGrid.commit_reactions(c19, empty, _flows([[0, 1, 1.7e308]])),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "L7 débordement du stock final")
	t.ok(_unchanged(c19, snap19), "L7 stock inchangé")

	# L8. Ordre (Q − C) + P : Q = P = C = 1.7e308 donne 1.7e308 ; Q + P déborderait.
	# Le stock final égale le stock initial : aucun couple modifié, donc OK_EMPTY (D1), sans débordement.
	var c20 := _cells([{1: 1.7e308}])
	_check_empty(t, EnvironmentGrid.commit_reactions(c20, _flows([[0, 1, 1.7e308]]), _flows([[0, 1, 1.7e308]])), "L8 pas de débordement faux")
	t.eq(_stock(c20, 0, 1), 1.7e308, "L8 stock inchangé 1.7e308")

	# L9. Différence exacte entre stock initial et final, dans l'ordre contractuel : (1.0 − 0.1) + 0.2.
	var c21 := _cells([{1: 1.0}])
	_check_ok(t, EnvironmentGrid.commit_reactions(c21, _flows([[0, 1, 0.1]]), _flows([[0, 1, 0.2]])), 1, "L9 ordre (Q − C) + P")
	t.eq(_stock(c21, 0, 1), (1.0 - 0.1) + 0.2, "L9 valeur exacte (Q − C) + P")

	# --- 5.3 Atomicité ------------------------------------------------------------------

	# A1. Première opération valide, dernière invalide (cellule 1 : C > Q).
	var a1 := _cells([{1: 5.0}, {1: 1.0}])
	var sa1 := _snapshot(a1)
	_check_error(t, EnvironmentGrid.commit_reactions(a1, _flows([[0, 1, 1.0], [1, 1, 9.0]]), empty),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "A1 dernière invalide")
	t.ok(_unchanged(a1, sa1), "A1 aucune cellule modifiée")

	# A2. Première opération invalide, dernière valide.
	var a2 := _cells([{1: 1.0}, {1: 5.0}])
	var sa2 := _snapshot(a2)
	_check_error(t, EnvironmentGrid.commit_reactions(a2, _flows([[0, 1, 9.0], [1, 1, 1.0]]), empty),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "A2 première invalide")
	t.ok(_unchanged(a2, sa2), "A2 aucune cellule modifiée")

	# A3. Erreur dans une substance après une substance valide de la même cellule.
	var a3 := _cells([{1: 5.0, 2: 1.0}])
	var sa3 := _snapshot(a3)
	_check_error(t, EnvironmentGrid.commit_reactions(a3, _flows([[0, 1, 1.0], [0, 2, 9.0]]), empty),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "A3 erreur de substance tardive")
	t.ok(_unchanged(a3, sa3), "A3 aucune substance modifiée")

	# A4. Débordement tardif sur une cellule, après une cellule valide.
	var a4 := _cells([{1: 5.0}, {1: 1.7e308}])
	var sa4 := _snapshot(a4)
	_check_error(t, EnvironmentGrid.commit_reactions(a4, _flows([[0, 1, 1.0]]), _flows([[1, 1, 1.7e308]])),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "A4 débordement tardif")
	t.ok(_unchanged(a4, sa4), "A4 aucune cellule modifiée")

	# A5. Stock initial invalide (NaN) dans une cellule touchée, après une cellule valide.
	var a5 := _cells([{1: 5.0}, {1: NAN}])
	var sa5 := _snapshot(a5)
	_check_error(t, EnvironmentGrid.commit_reactions(a5, _flows([[0, 1, 1.0], [1, 1, 0.0]]), empty),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "A5 stock initial NaN")
	t.ok(_unchanged(a5, sa5), "A5 aucune cellule modifiée")

	# A6. Valeur négative dans un dictionnaire, après une écriture valide ailleurs.
	var a6 := _cells([{1: 5.0}, {1: 1.0}])
	var sa6 := _snapshot(a6)
	_check_error(t, EnvironmentGrid.commit_reactions(a6, _flows([[0, 1, 1.0]]), _flows([[1, 1, -1.0]])),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "A6 quantité négative")
	t.ok(_unchanged(a6, sa6), "A6 aucune cellule modifiée")

	# A7. Valeur infinie dans un dictionnaire, après une écriture valide ailleurs.
	var a7 := _cells([{1: 5.0}, {1: 1.0}])
	var sa7 := _snapshot(a7)
	_check_error(t, EnvironmentGrid.commit_reactions(a7, _flows([[0, 1, 1.0]]), _flows([[1, 1, INF]])),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "A7 quantité infinie")
	t.ok(_unchanged(a7, sa7), "A7 aucune cellule modifiée")

	# --- 3.2 Validation des entrées -------------------------------------------------------

	# V1. Consommation négative.
	var v1 := _cells([{1: 5.0}])
	var sv1 := _snapshot(v1)
	_check_error(t, EnvironmentGrid.commit_reactions(v1, _flows([[0, 1, -1.0]]), empty),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "V1 consommation négative")
	t.ok(_unchanged(v1, sv1), "V1 stock inchangé")

	# V2. Consommation NaN.
	var v2 := _cells([{1: 5.0}])
	_check_error(t, EnvironmentGrid.commit_reactions(v2, _flows([[0, 1, NAN]]), empty),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "V2 consommation NaN")

	# V3. Production +infini.
	var v3 := _cells([{1: 5.0}])
	_check_error(t, EnvironmentGrid.commit_reactions(v3, empty, _flows([[0, 1, INF]])),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "V3 production infinie")

	# V4. Cellule hors plage.
	var v4 := _cells([{1: 5.0}])
	_check_error(t, EnvironmentGrid.commit_reactions(v4, _flows([[3, 1, 1.0]]), empty),
		OpResult.ErrorCategory.INVALID_CELL, "V4 cell_id hors plage")

	# V5. Cellule nulle dans le tableau.
	var v5: Array[Cell] = [Cell.new(0), null]
	v5[0].substances[1] = 5.0
	_check_error(t, EnvironmentGrid.commit_reactions(v5, _flows([[1, 1, 1.0]]), empty),
		OpResult.ErrorCategory.INVALID_CELL, "V5 cellule nulle")

	# V7. Identifiant de substance nul.
	var v7 := _cells([{1: 5.0}])
	_check_error(t, EnvironmentGrid.commit_reactions(v7, _flows([[0, 0, 1.0]]), empty),
		OpResult.ErrorCategory.INVALID_VALUE, "V7 substance 0")

	# V8. Identifiant de substance de type chaîne.
	var v8 := _cells([{1: 5.0}])
	var bad_key: Dictionary[int, Dictionary] = {0: {"1": 1.0}}
	_check_error(t, EnvironmentGrid.commit_reactions(v8, bad_key, empty),
		OpResult.ErrorCategory.INVALID_TYPE, "V8 substance non entière")

	# V9. Quantité de type entier au lieu de flottant.
	var v9 := _cells([{1: 5.0}])
	var bad_value: Dictionary[int, Dictionary] = {0: {1: 2}}
	_check_error(t, EnvironmentGrid.commit_reactions(v9, bad_value, empty),
		OpResult.ErrorCategory.INVALID_TYPE, "V9 quantité entière")

	# V10. Stock initial négatif dans une cellule touchée.
	var v10 := _cells([{1: -1.0}])
	_check_error(t, EnvironmentGrid.commit_reactions(v10, _flows([[0, 1, 0.0]]), empty),
		OpResult.ErrorCategory.INVARIANT_VIOLATION, "V10 stock initial négatif")

	# --- 5.4 Intégrité des entrées et déterminisme ----------------------------------------

	# I1. Les dictionnaires d'entrée et leurs sous-dictionnaires restent inchangés après succès.
	var i1 := _cells([{1: 5.0}])
	var consumed_i1: Dictionary[int, Dictionary] = _flows([[0, 1, 2.0]])
	var produced_i1: Dictionary[int, Dictionary] = _flows([[0, 1, 1.0]])
	var before_c := var_to_str(consumed_i1)
	var before_p := var_to_str(produced_i1)
	EnvironmentGrid.commit_reactions(i1, consumed_i1, produced_i1)
	t.eq(var_to_str(consumed_i1), before_c, "I1 consommation d'entrée inchangée")
	t.eq(var_to_str(produced_i1), before_p, "I1 production d'entrée inchangée")

	# I2. Aucun alias : modifier l'entrée après l'appel ne change pas le stock.
	var i2 := _cells([{1: 5.0}])
	var consumed_i2: Dictionary[int, Dictionary] = _flows([[0, 1, 2.0]])
	EnvironmentGrid.commit_reactions(i2, consumed_i2, empty)
	var inner_i2: Dictionary = consumed_i2[0]
	inner_i2[1] = 99.0
	t.eq(_stock(i2, 0, 1), 3.0, "I2 stock indépendant de l'entrée")

	# I3. Appels successifs cohérents : 5 − 1 = 4 puis 4 − 1 = 3.
	var i3 := _cells([{1: 5.0}])
	var flow_i3: Dictionary[int, Dictionary] = _flows([[0, 1, 1.0]])
	_check_ok(t, EnvironmentGrid.commit_reactions(i3, flow_i3, empty), 1, "I3 premier appel")
	_check_ok(t, EnvironmentGrid.commit_reactions(i3, flow_i3, empty), 1, "I3 second appel")
	t.eq(_stock(i3, 0, 1), 3.0, "I3 stock après deux appels")

	# I4. Déterminisme : deux exécutions sur des copies identiques donnent le même état.
	var ia := _cells([{1: 5.0, 2: 1.0}, {1: 2.0}])
	var ib := _cells([{1: 5.0, 2: 1.0}, {1: 2.0}])
	EnvironmentGrid.commit_reactions(ia, _flows([[0, 1, 1.0], [1, 1, 0.5]]), _flows([[0, 2, 0.25]]))
	EnvironmentGrid.commit_reactions(ib, _flows([[0, 1, 1.0], [1, 1, 0.5]]), _flows([[0, 2, 0.25]]))
	t.eq(_snapshot(ia), _snapshot(ib), "I4 déterminisme")


func expected_assertions() -> int:
	return 142
