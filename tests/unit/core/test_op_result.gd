# AIMERGENT M1 — Tests unitaires de OpResult (production : src/core/op_result.gd)
# Convention : expose `run_test(t: TestHarness)` et `expected_assertions()`.
# Teste la vraie classe de production, sans stub.

class_name TestOpResult
extends RefCounted

func run_test(t: TestHarness) -> void:
	# --- Statut OK : résultat exploitable ---
	var ok_result: OpResult = OpResult.ok(42)
	t.eq(ok_result.get_status(), OpResult.OpStatus.OK, "ok: statut OK")
	t.ok(not ok_result.is_error(), "ok: is_error faux")
	t.eq(ok_result.get_value(), 42, "ok: valeur exploitable transmise")
	t.eq(ok_result.get_error_category(), OpResult.NO_CATEGORY, "ok: aucune catégorie d'erreur")
	t.eq(ok_result.get_error_context(), "", "ok: aucun contexte d'erreur")

	# --- Valeurs « fausses » mais valides : OK doit rester OK ---
	var zero_result: OpResult = OpResult.ok(0)
	t.eq(zero_result.get_status(), OpResult.OpStatus.OK, "ok(0): statut OK")
	t.eq(zero_result.get_value(), 0, "ok(0): valeur 0 conservée")

	# --- Statut OK_EMPTY : succès sans résultat ---
	var empty_result: OpResult = OpResult.ok_empty()
	t.eq(empty_result.get_status(), OpResult.OpStatus.OK_EMPTY, "ok_empty: statut OK_EMPTY")
	t.ok(not empty_result.is_error(), "ok_empty: is_error faux")
	t.ok(empty_result.get_value() == null, "ok_empty: aucune valeur")
	t.eq(empty_result.get_error_category(), OpResult.NO_CATEGORY, "ok_empty: aucune catégorie d'erreur")

	# --- Statut ERROR : catégorie et contexte transmis, aucune valeur exploitable ---
	var error_result: OpResult = OpResult.error(OpResult.ErrorCategory.INVALID_CONFIG, "substance 7")
	t.eq(error_result.get_status(), OpResult.OpStatus.ERROR, "error: statut ERROR")
	t.ok(error_result.is_error(), "error: is_error vrai")
	t.ok(error_result.get_value() == null, "error: aucune valeur exploitable")
	t.eq(error_result.get_error_category(), OpResult.ErrorCategory.INVALID_CONFIG, "error: catégorie transmise")
	t.eq(error_result.get_error_context(), "substance 7", "error: contexte transmis")

	# --- ok(null) ne doit pas produire un OK sans valeur exploitable ---
	var null_ok: OpResult = OpResult.ok(null)
	t.eq(null_ok.get_status(), OpResult.OpStatus.ERROR, "ok(null): requalifié en ERROR")
	t.eq(null_ok.get_error_category(), OpResult.ErrorCategory.INVALID_VALUE, "ok(null): catégorie INVALID_VALUE")
	t.ok(null_ok.get_value() == null, "ok(null): aucune valeur exploitable")

	# --- Instance construite sans fabrique : jamais un succès implicite ---
	var raw_result: OpResult = OpResult.new()
	t.eq(raw_result.get_status(), OpResult.OpStatus.ERROR, "new(): statut ERROR par défaut")
	t.ok(raw_result.get_value() == null, "new(): aucune valeur exploitable")

func expected_assertions() -> int:
	return 21
