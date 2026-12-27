# AIMERGENT — Runner des tests headless (SceneTree, convention identique au runner principal).
# Usage : Godot --headless --path <projet> --script res://tests/test_runner.gd
#
# Convention : chaque test expose `run_test(t: TestHarness)`.
# Le runner compte les assertions réelles (pass/fail), pas seulement l'appel à _ready().
#
# Garanties du runner :
#   - les assertions réelles sont comptées via TestHarness (pass/fail) ;
#   - un script impossible à charger est un échec ;
#   - un script non instanciable est un échec ;
#   - un script sans méthode run_test() est un échec ;
#   - un test sans aucune assertion est invalide (échec) ;
#   - le code de sortie est 0 uniquement si aucun échec, 1 sinon.
#
# Limite documentée : GDScript 4.x n'a pas de mécanisme d'exceptions. Une
# erreur d'exécution dans un test interrompt la fonction en cours ; les
# assertions déjà enregistrées restent comptées, et un test interrompu avant
# toute assertion est rejeté comme invalide (aucune assertion enregistrée).
# Le runner ne peut pas déclarer « réussi » un test dont l'exécution a été
# interrompue avant la fin de son déroulé prévu.
#
# Note : pour un script étendant SceneTree, le point d'entrée est _initialize()
# (et _ready() n'est pas appelé sur SceneTree).

extends SceneTree

class_name TestRunner

var _total_passed: int = 0
var _total_failed: int = 0
var _failed_tests: Array[String] = []

func _initialize() -> void:
	run_tests()


func run_tests() -> void:
	var tests: Array[Array] = [
		["TestSubstances", "res://tests/unit/data/test_substances.gd"],
		["TestReactionValidator", "res://tests/unit/validation/test_reaction_validator.gd"],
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
		var harness = TestHarness.new()
		var instance = script.new()
		if instance.has_method("run_test"):
			instance.run_test(harness)
			var total: int = harness.get_total()
			var expected_from_test: int = -1
			if instance.has_method("expected_assertions"):
				expected_from_test = instance.expected_assertions()
			var declared_ok: bool = (expected_from_test < 0) or (total == expected_from_test)
			var p: int = harness.get_passed()
			var f: int = harness.get_failed()
			if total == 0 or not declared_ok:
				var msg: String = "n'a enregistré aucune assertion ou le compte ne correspond pas au déclaré (" + str(total) + " / " + str(expected_from_test) + ")"
				print("INVALID: " + test_name + " " + msg)
				_total_failed += 1
				_failed_tests.append(test_name)
				continue
			_total_passed += p
			_total_failed += f
			if f > 0:
				print("FAIL: " + test_name + " (" + str(f) + " échec(s))")
				for failure in harness.get_failures():
					print("  - " + failure)
				_failed_tests.append(test_name)
			else:
				print("PASS: " + test_name + " (" + str(p) + " assertion(s))")
		else:
			print("ERROR: " + test_name + " n'expose pas run_test()")
			_total_failed += 1
			_failed_tests.append(test_name)

	print("Résumé: " + str(_total_passed) + " assertion(s) réussie(s), " + str(_total_failed) + " assertion(s) échouée(s)")
	if _failed_tests.size() > 0:
		print("Tests en échec: " + ", ".join(_failed_tests))
		quit(1)
	else:
		print("Tous les tests ont réussi.")
		quit(0)