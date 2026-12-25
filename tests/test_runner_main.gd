extends SceneTree

class_name TestMainRunner

# Runner principal pour les tests headless M1.
# Charge chaque script de test via load() et instancie via .new(),
# puis appelle leur méthode _ready() pour exécuter les tests.

var _passed: int = 0
var _failed: int = 0

func _ready() -> void:
	run_tests()

func run_tests() -> void:
	var test_scripts = [
		"res://tests/unit/data/test_substances.gd",
		"res://tests/unit/validation/test_reaction_validator.gd",
	]
	for s in test_scripts:
		var script = load(s)
		if script == null:
			print("FAILED to load script: " + s)
			_failed += 1
			continue
		# Les tests étendent Node et ont une méthode _ready() qui lance les assertions
		var instance = script.new()
		instance._ready()
		print("Test passed: " + s)
		_passed += 1
	print("Summary: " + str(_passed) + " passed, " + str(_failed) + " failed")