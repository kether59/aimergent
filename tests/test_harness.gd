# AIMERGENT — Harness de test minimal (sans dépendance externe)
#
# Fournit des assertions qui enregistrent pass/fail sans interrompre le script.
# Les runners (test_runner.gd, test_runner_main.gd) utilisent cet objet pour
# compter réellement les assertions réussies et échouées.
#
# Convention (obligatoire) : chaque test expose une méthode
# `run_test(t: TestHarness) -> void` ET une méthode
# `expected_assertions() -> int` déclarant le nombre d'assertions qu'il doit
# enregistrer lors de son déroulé complet. Les runners comparent ce nombre
# aux assertions réellement enregistrées ; tout écart (dont interruption
# avant la fin) rend le test invalide.

class_name TestHarness
extends RefCounted

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func ok(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		_failures.append(label)
		print("  FAIL: " + label)


func eq(actual: Variant, expected: Variant, label: String) -> void:
	var success: bool = actual == expected
	if success:
		_passed += 1
	else:
		_failed += 1
		var msg: String = label + " (attendu: " + str(expected) + ", obtenu: " + str(actual) + ")"
		_failures.append(msg)
		print("  FAIL: " + msg)


func get_passed() -> int:
	return _passed


func get_failed() -> int:
	return _failed


func get_failures() -> Array[String]:
	return _failures


func get_total() -> int:
	return _passed + _failed