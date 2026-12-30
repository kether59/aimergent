# AIMERGENT M1 — Tests unitaires de Substance (production : src/data/substance.gd)
# Convention : expose `run_test(t: TestHarness)` et `expected_assertions()`.
# Teste la vraie classe de production, sans stub.

class_name TestSubstances
extends RefCounted

func run_test(t: TestHarness) -> void:
	# --- Création d'une substance valide, formule renseignée ---
	var glucose: Substance = Substance.new(1, "glucose", "C6H12O6")
	t.eq(glucose.id, 1, "glucose.id == 1")
	t.eq(glucose.name, "glucose", "glucose.name == 'glucose'")
	t.eq(glucose.formula, "C6H12O6", "glucose.formula renseignée")
	t.eq(glucose.unit, "UQS", "unité par défaut == 'UQS'")

	var glucose_check: OpResult = Substance.validate(glucose)
	t.eq(glucose_check.get_status(), OpResult.OpStatus.OK_EMPTY, "substance valide : validate OK_EMPTY")

	# --- Formule chimique vide : valide, la formule est facultative ---
	var oxygen: Substance = Substance.new(2, "oxygène")
	t.eq(oxygen.formula, "", "formule absente == ''")
	var oxygen_check: OpResult = Substance.validate(oxygen)
	t.eq(oxygen_check.get_status(), OpResult.OpStatus.OK_EMPTY, "formule vide : validate OK_EMPTY")

	# --- Identifiant invalide : zéro et négatif rejetés (entier positif) ---
	var zero_id: Substance = Substance.new(0, "sans_id")
	var zero_check: OpResult = Substance.validate(zero_id)
	t.eq(zero_check.get_status(), OpResult.OpStatus.ERROR, "id 0 : validate ERROR")
	t.eq(zero_check.get_error_category(), OpResult.ErrorCategory.INVALID_VALUE, "id 0 : catégorie INVALID_VALUE")

	var negative_id: Substance = Substance.new(-3, "negatif")
	var negative_check: OpResult = Substance.validate(negative_id)
	t.eq(negative_check.get_status(), OpResult.OpStatus.ERROR, "id négatif : validate ERROR")
	t.eq(negative_check.get_error_category(), OpResult.ErrorCategory.INVALID_VALUE, "id négatif : catégorie INVALID_VALUE")

	# --- Nom absent : champ obligatoire ---
	var nameless: Substance = Substance.new(4, "   ")
	var nameless_check: OpResult = Substance.validate(nameless)
	t.eq(nameless_check.get_status(), OpResult.OpStatus.ERROR, "nom vide : validate ERROR")
	t.eq(nameless_check.get_error_category(), OpResult.ErrorCategory.MISSING_FIELD, "nom vide : catégorie MISSING_FIELD")

	# --- Cohérence de l'unité : seule l'unité UQS est admise ---
	var wrong_unit: Substance = Substance.new(5, "acide")
	wrong_unit.unit = "mol"
	var unit_check: OpResult = Substance.validate(wrong_unit)
	t.eq(unit_check.get_status(), OpResult.OpStatus.ERROR, "unité 'mol' : validate ERROR")
	t.eq(unit_check.get_error_category(), OpResult.ErrorCategory.INVALID_VALUE, "unité 'mol' : catégorie INVALID_VALUE")

	# --- Référence nulle : refusée sans exception ---
	var null_check: OpResult = Substance.validate(null)
	t.eq(null_check.get_status(), OpResult.OpStatus.ERROR, "substance nulle : validate ERROR")
	t.eq(null_check.get_error_category(), OpResult.ErrorCategory.INVALID_VALUE, "substance nulle : catégorie INVALID_VALUE")

	# --- Substance non initialisée (id 0, nom vide) : refusée ---
	var empty_check: OpResult = Substance.validate(Substance.new())
	t.eq(empty_check.get_status(), OpResult.OpStatus.ERROR, "Substance.new() vide : validate ERROR")
	t.eq(empty_check.get_error_category(), OpResult.ErrorCategory.INVALID_VALUE, "Substance.new() vide : catégorie INVALID_VALUE")

func expected_assertions() -> int:
	return 19
