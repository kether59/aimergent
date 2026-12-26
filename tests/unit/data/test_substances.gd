# AIMERGENT M1 — Tests de données (unité)
# Convention : expose `run_test(t: TestHarness)` utilisée par les runners.
# Ne s'appuie PAS sur assert() GDScript (soft, non vérifiable par le runner).

class_name TestSubstances
extends RefCounted

func run_test(t: TestHarness) -> void:
	var registry = SubstanceRegistry.new()

	# --- Création et enregistrement d'une substance ---
	var glucose = Substance.new()
	glucose.id = 1
	glucose.name = "glucose"
	glucose.formula = "C6H12O6"
	glucose.unit = "UQS"

	# Enregistrer dans le registre
	var reg_result = registry.register(glucose)
	t.eq(reg_result, "OK", "enregistrement OK")

	t.eq(glucose.id, 1, "glucose.id == 1")
	t.eq(glucose.name, "glucose", "glucose.name == 'glucose'")
	t.eq(glucose.formula, "C6H12O6", "glucose.formula == 'C6H12O6'")
	t.eq(glucose.unit, "UQS", "glucose.unit == 'UQS'")

	# --- Unicité des identifiants ---
	var other = Substance.new()
	other.id = 2
	other.name = "oxygen"
	var dup_result = registry.register(other)
	t.eq(dup_result, "OK", "enregistrement ID unique OK")
	t.ok(other.id != 1, "other.id != 1")

	# --- Duplicate registration ---
	var third = Substance.new()
	third.id = 1
	third.name = "duplicate_glucose"
	var dup_check = registry.register(third)
	t.eq(dup_check, "ID duplicate", "doit détecter doublon")

	# --- Référence valide ---
	t.ok(registry.get_substance(1) != null, "substance 1 trouvée via get_substance")
	t.ok(registry.get_substance(999) == null, "substance inexistante retourne null")

	# --- Validation de référence ---
	t.ok(registry.validate_reference(0, 101, 1), "référence valide acceptée")
	t.ok(not registry.validate_reference(0, 101, 999), "référence inconnue rejetée")

	# --- ID inexistant ---
	t.ok(registry.get_substance(0) == null, "ID 0 inexistant")