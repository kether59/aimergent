# AIMERGENT — Runner SceneTree principal pour les tests headless.
# Usage : Godot --headless --path <projet> --script res://tests/test_runner_main.gd
#
# Runner officiel des tests M1 (le runner test_runner.gd applique la
# même convention pour un usage avec une scène).
#
# Convention (obligatoire pour chaque test) :
#   - le test expose `run_test(t: TestHarness)` ;
#   - le test expose `expected_assertions() -> int` (nombre d'assertions
#     prévues par son déroulé complet) ; la valeur doit être un entier > 0.
#
# Garanties du runner :
#   - les assertions réelles sont comptées via TestHarness (pass/fail) ;
#   - un script impossible à charger est un échec ;
#   - un script non instanciable est un échec ;
#   - un test sans méthode run_test() est un échec ;
#   - un test sans méthode expected_assertions() est un échec (la
#     vérification du nombre attendu ne peut jamais être désactivée
#     implicitement lorsque la méthode est absente) ;
#   - un test dont expected_assertions() ne retourne pas un int > 0 est un
#     échec ;
#   - un test qui n'enregistre aucune assertion est invalide (échec) ;
#   - un test dont le nombre d'assertions enregistrées diffère du nombre
#     déclaré est invalide (échec) ;
#   - un test avec au moins une assertion en échec est un échec ;
#   - le code de sortie est 0 uniquement si aucun échec, 1 sinon.
#
# Limite documentée : GDScript 4.x n'a pas de mécanisme d'exceptions. Une
# erreur d'exécution dans un test interrompt la fonction en cours ; les
# assertions déjà enregistrées restent comptées. La comparaison des
# compteurs ne peut donc détecter qu'un test dont l'exécution s'est
# arrêtée AVANT d'avoir enregistré le nombre déclaré d'assertions
# (total != declared). Elle ne peut pas détecter une erreur runtime qui
# survient APRÈS l'enregistrement de toutes les assertions déclarées
# (le compteur correspond déjà au déclaré) ; c'est la limite de cette
# approche et elle est documentée ici, pas dans les tests.

extends SceneTree

class_name TestMainRunner

var _total_passed: int = 0
var _total_failed: int = 0
var _failed_tests: Array[String] = []

func _initialize() -> void:
	run_tests()


func run_tests() -> void:
	var tests: Array[Array] = [
		["TestOpResult", "res://tests/unit/core/test_op_result.gd"],
		["TestSubstances", "res://tests/unit/data/test_substances.gd"],
		["TestSubstanceRegistry", "res://tests/unit/data/test_substance_registry.gd"],
		["TestMetabolicReaction", "res://tests/unit/data/test_metabolic_reaction.gd"],
		["TestReactionValidator", "res://tests/unit/validation/test_reaction_validator.gd"],
		["TestEnvironmentGrid", "res://tests/unit/environment/test_environment_grid.gd"],
		["TestStockReading", "res://tests/unit/environment/test_stock_reading.gd"],
		["TestMetabolismEngine", "res://tests/unit/metabolism/test_metabolism_engine.gd"],
		["TestBuildRequest", "res://tests/unit/metabolism/test_build_request.gd"],
		["TestResourceAllocator", "res://tests/unit/metabolism/test_resource_allocator.gd"],
		["TestRecalage", "res://tests/unit/metabolism/test_resource_recalage.gd"],
		["TestComputeProductions", "res://tests/unit/metabolism/test_compute_productions.gd"],
		["TestCommitReactions", "res://tests/unit/environment/test_commit_reactions.gd"],
		["TestVec3d", "res://tests/unit/core/test_vec3d.gd"],
		["TestOrganism", "res://tests/unit/data/test_organism.gd"],
	]

	print("Running AIMERGENT M1 tests...")

	for entry in tests:
		var test_name: String = entry[0]
		var script_path: String = entry[1]
		var script = load(script_path)
		if script == null:
			print("FAILED to load script: " + script_path)
			_total_failed += 1
			_failed_tests.append(test_name)
			continue
		if not script.can_instantiate():
			print("ERROR: script non instanciable: " + script_path)
			_total_failed += 1
			_failed_tests.append(test_name)
			continue
		var instance = script.new()
		if not instance.has_method("run_test"):
			print("ERROR: " + test_name + " n'expose pas run_test()")
			_total_failed += 1
			_failed_tests.append(test_name)
			continue
		if not instance.has_method("expected_assertions"):
			print("ERROR: " + test_name + " n'expose pas expected_assertions()")
			_total_failed += 1
			_failed_tests.append(test_name)
			continue
		var declared: Variant = instance.expected_assertions()
		if typeof(declared) != TYPE_INT:
			print("ERROR: " + test_name + " expected_assertions() doit retourner un int")
			_total_failed += 1
			_failed_tests.append(test_name)
			continue
		if declared <= 0:
			print("ERROR: " + test_name + " a déclaré un nombre attendu d'assertions <= 0 : " + str(declared))
			_total_failed += 1
			_failed_tests.append(test_name)
			continue
		var harness = TestHarness.new()
		instance.run_test(harness)
		var total: int = harness.get_total()
		if total == 0:
			print("INVALID: " + test_name + " n'a enregistré aucune assertion")
			_total_failed += 1
			_failed_tests.append(test_name)
			continue
		if total != declared:
			print("INVALID: " + test_name + " n'a enregistré " + str(total) + " assertion(s) mais a déclaré " + str(declared) + " (interruption ou erreur runtime)")
			_total_failed += 1
			_failed_tests.append(test_name)
			continue
		var p: int = harness.get_passed()
		var f: int = harness.get_failed()
		_total_passed += p
		_total_failed += f
		if f > 0:
			print("FAIL: " + test_name + " (" + str(f) + " échec(s))")
			for failure in harness.get_failures():
				print("  - " + failure)
			_failed_tests.append(test_name)
		else:
			print("PASS: " + test_name + " (" + str(p) + " assertion(s))")

	print("Résumé: " + str(_total_passed) + " assertion(s) réussie(s), " + str(_total_failed) + " assertion(s)/test(s) échouée(s)")
	if _failed_tests.size() > 0:
		print("Tests en échec: " + ", ".join(_failed_tests))
		quit(1)
	else:
		print("Tous les tests ont réussi.")
		quit(0)
