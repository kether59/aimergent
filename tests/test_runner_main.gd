# AIMERGENT — Runner SceneTree principal pour les tests headless.
# Usage : Godot --headless --path <projet> --script res://tests/test_runner_main.gd
#
# Convention : chaque test expose `run_test(t: TestHarness)`.
# Le runner compte les assertions réelles (pass/fail), pas seulement l'appel à _ready().
#
# Note : pour un script étendant SceneTree, le point d'entrée est _initialize()
# (et _ready() n'est pas appelé sur SceneTree).

extends SceneTree

class_name TestMainRunner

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