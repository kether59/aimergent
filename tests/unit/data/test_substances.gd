# AIMERGENT M1 — Tests de données (unité)
# Convention : expose `run_test(t: TestHarness)` utilisée par les runners.
# assert() GDScript n'est pas utilisé : il est évalué seulement en mode debug
# et ne lève pas d'exception ; le TestHarness garantit le comptage pass/fail.

class_name TestSubstances
extends RefCounted

func run_test(t: TestHarness) -> void:
	var registry = SubstanceRegistry.new()

	# --- Création ---
	var glucose = Substance.new()
	glucose.id = 1
	glucose.name = "glucose"
	glucose.formula = "C6H12O6"
	glucose.unit = "UQS"
	t.eq(glucose.id, 1, "glucose.id == 1")
	t.eq(glucose.name, "glucose", "glucose.name == 'glucose'")
	t.eq(glucose.formula, "C6H12O6", "glucose.formula == 'C6H12O6'")
	t.eq(glucose.unit, "UQS", "glucose.unit == 'UQS'")

	# --- Enregistrement ---
	var reg_result = registry.register(glucose)
	t.eq(reg_result, "OK", "enregistrement OK")

	# --- Récupération ---
	t.ok(registry.get_substance(1) != null, "substance 1 trouvée via get_substance")

	# --- Identifiant inexistant ---
	t.ok(registry.get_substance(999) == null, "substance inexistante retourne null")
	t.ok(registry.get_substance(0) == null, "ID 0 inexistant")

	# --- Doublon ---
	var third = Substance.new()
	third.id = 1
	var dup_check = registry.register(third)
	t.eq(dup_check, "ID duplicate", "doit détecter doublon")

	# --- Validation de référence ---
	t.ok(registry.validate_reference(0, 101, 1), "référence valide acceptée")
	t.ok(not registry.validate_reference(0, 101, 999), "référence inconnue rejetée")

func expected_assertions() -> int:
	return 11