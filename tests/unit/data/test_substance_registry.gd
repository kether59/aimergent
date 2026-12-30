# AIMERGENT M1 — Tests unitaires de SubstanceRegistry (production : src/data/substance_registry.gd)
# Convention : expose `run_test(t: TestHarness)` et `expected_assertions()`.
# Teste la vraie classe de production, sans stub. Chaque test crée son propre
# registre : aucune dépendance à l'ordre d'exécution.

class_name TestSubstanceRegistry
extends RefCounted

func run_test(t: TestHarness) -> void:
	var registry: SubstanceRegistry = SubstanceRegistry.new()
	var glucose: Substance = Substance.new(1, "glucose", "C6H12O6")

	# --- Enregistrement d'une substance valide ---
	var reg: OpResult = registry.register(glucose)
	t.eq(reg.get_status(), OpResult.OpStatus.OK_EMPTY, "enregistrement valide : OK_EMPTY")
	t.ok(registry.is_declared(1), "is_declared(1) vrai après enregistrement")

	# --- Recherche d'une substance existante : identité et données conservées ---
	var found: Substance = registry.get_substance(1)
	t.ok(found != null, "recherche existante : non nulle")
	t.eq(found.id, 1, "substance trouvée : id conservé")
	t.eq(found.name, "glucose", "substance trouvée : nom conservé")
	t.eq(found.formula, "C6H12O6", "substance trouvée : formule conservée")
	t.eq(found.unit, "UQS", "substance trouvée : unité conservée")
	var found_again: Substance = registry.get_substance(1)
	t.ok(is_same(found, found_again), "deux recherches donnent la même instance")

	# --- Recherche d'une substance inexistante ---
	t.ok(registry.get_substance(999) == null, "recherche inexistante : null")
	t.ok(not registry.is_declared(999), "is_declared(999) faux")

	# --- Formule vide : enregistrable ---
	var oxygen: Substance = Substance.new(2, "oxygène")
	t.eq(registry.register(oxygen).get_status(), OpResult.OpStatus.OK_EMPTY, "formule vide : enregistrement OK_EMPTY")
	t.eq(registry.get_substance(2).formula, "", "formule vide conservée telle quelle")

	# --- Refus d'un identifiant invalide ---
	var zero_result: OpResult = registry.register(Substance.new(0, "sans_id"))
	t.eq(zero_result.get_status(), OpResult.OpStatus.ERROR, "id 0 : refus ERROR")
	t.eq(zero_result.get_error_category(), OpResult.ErrorCategory.INVALID_VALUE, "id 0 : catégorie INVALID_VALUE")
	t.ok(not registry.is_declared(0), "id 0 non déclaré après refus")

	# --- Refus d'un identifiant déjà enregistré ---
	var dup_result: OpResult = registry.register(Substance.new(1, "autre"))
	t.eq(dup_result.get_status(), OpResult.OpStatus.ERROR, "doublon : refus ERROR")
	t.eq(dup_result.get_error_category(), OpResult.ErrorCategory.INVALID_CONFIG, "doublon : catégorie INVALID_CONFIG")
	t.ok(dup_result.get_error_context() != "", "doublon : contexte renseigné")

	# --- Absence de modification après refus de doublon ---
	t.eq(registry.get_substance(1).name, "glucose", "après doublon : entrée originale conservée")
	t.ok(is_same(registry.get_substance(1), found), "après doublon : même instance conservée")

	# --- Refus d'une unité incohérente avec UQS ---
	var bad_unit: Substance = Substance.new(3, "acide")
	bad_unit.unit = "mol"
	var unit_result: OpResult = registry.register(bad_unit)
	t.eq(unit_result.get_error_category(), OpResult.ErrorCategory.INVALID_VALUE, "unité 'mol' : catégorie INVALID_VALUE")
	t.ok(not registry.is_declared(3), "unité invalide : non déclarée")

	# --- Refus d'une référence nulle ---
	var null_result: OpResult = registry.register(null)
	t.eq(null_result.get_status(), OpResult.OpStatus.ERROR, "référence nulle : refus ERROR")

	# --- Refus d'une substance sans nom ---
	var nameless_result: OpResult = registry.register(Substance.new(4, ""))
	t.eq(nameless_result.get_error_category(), OpResult.ErrorCategory.MISSING_FIELD, "nom vide : catégorie MISSING_FIELD")
	t.ok(not registry.is_declared(4), "nom vide : non déclarée")

	# --- is_declared avec identifiant négatif ---
	t.ok(not registry.is_declared(-1), "is_declared(-1) faux")

	# --- Registre isolé des modifications externes après enregistrement ---
	glucose.name = "modifié"
	t.eq(registry.get_substance(1).name, "glucose", "modification externe sans effet sur le registre")

func expected_assertions() -> int:
	return 27
