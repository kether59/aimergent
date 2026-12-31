# AIMERGENT M1 — Tests de EnvironmentGrid.read_stock (03 §6, 03 §9.5, 02 §3.9 ; ADR-0002, τ = 0).
# Convention : expose `run_test(t: TestHarness)` et `expected_assertions()`.
#
# Contrat : read_stock(stock: float) -> OpResult, value : StockReading. Fonction pure.
# Règle τ = 0 : toute quantité strictement positive, finie et valide est exploitable ; un stock nul
# donne 0 ; une valeur négative, NaN ou infinie est refusée en INVALID_VALUE (décision utilisateur).
# Les cas d'adressage (cellule, substance, clé absente) relèvent de MetabolismEngine.compute_xi_max
# et d'un arbitrage ouvert pour EnvironmentGrid ; ils ne sont pas testés ici.

class_name TestStockReading
extends RefCounted


# Retourne le StockReading d'un OpResult réussi, sinon null (ne lève jamais d'exception).
func _reading(r: OpResult) -> StockReading:
	if r.is_error():
		return null
	return r.get_value() as StockReading


func run_test(t: TestHarness) -> void:
	# 1. Stock positif : exploitable = stock, aucune neutralisation.
	var r: OpResult = EnvironmentGrid.read_stock(5.0)
	t.ok(not r.is_error(), "stock positif : résultat OK")
	var rd: StockReading = _reading(r)
	t.ok(rd != null and rd.stock_real == 5.0, "stock positif : stock_real conservé")
	t.ok(rd != null and rd.exploitable == 5.0, "stock positif : exploitable = stock (τ = 0)")
	t.ok(rd != null and rd.neutralized == 0.0, "stock positif : neutralized = 0")
	t.ok(rd != null and rd.stock_real == rd.exploitable + rd.neutralized, "stock positif : stock_real = exploitable + neutralized")

	# 2. Stock nul : aucune ressource exploitable, aucune neutralisation.
	var r_zero: OpResult = EnvironmentGrid.read_stock(0.0)
	t.ok(not r_zero.is_error(), "stock nul : résultat OK")
	var rz: StockReading = _reading(r_zero)
	t.ok(rz != null and rz.exploitable == 0.0, "stock nul : exploitable = 0")
	t.ok(rz != null and rz.stock_real == 0.0 and rz.neutralized == 0.0, "stock nul : stock_real = 0 et neutralized = 0")

	# 3. Très petit stock positif : exploitable, jamais arrondi à zéro (τ = 0).
	var r_tiny: OpResult = EnvironmentGrid.read_stock(1e-300)
	t.ok(not r_tiny.is_error(), "stock très faible (1e-300) : résultat OK")
	var rt: StockReading = _reading(r_tiny)
	t.ok(rt != null and rt.exploitable == 1e-300, "stock très faible (1e-300) : exploitable conservé")
	t.ok(rt != null and rt.neutralized == 0.0, "stock très faible (1e-300) : neutralized = 0")

	# Garde-fou : le parseur de Godot 4.8 aplatit certains littéraux (5e-324, 2.2250738585072014e-308)
	# à 0.0 ; 1e-308 reste strictement positif. Sans ce garde, le cas suivant serait vacuement vrai.
	var tiny_literal: float = 1e-308
	t.ok(tiny_literal > 0.0, "garde : littéral 1e-308 strictement positif")
	var r_min: OpResult = EnvironmentGrid.read_stock(tiny_literal)
	t.ok(not r_min.is_error(), "stock très faible (1e-308) : résultat OK")
	var rm: StockReading = _reading(r_min)
	t.ok(rm != null and rm.exploitable > 0.0, "stock très faible (1e-308) : exploitable strictement positif")
	t.ok(rm != null and rm.neutralized == 0.0, "stock très faible (1e-308) : neutralized = 0")

	# 4. Grande valeur finie : acceptée (05 §5, invariant 2).
	var r_big: OpResult = EnvironmentGrid.read_stock(1e308)
	t.ok(not r_big.is_error(), "grande valeur finie : résultat OK")
	var rb: StockReading = _reading(r_big)
	t.ok(rb != null and rb.exploitable == 1e308, "grande valeur finie : exploitable conservé")

	# 5. Valeur négative : INVALID_VALUE, aucune valeur.
	var r_neg: OpResult = EnvironmentGrid.read_stock(-1.0)
	t.ok(r_neg.is_error(), "valeur négative : erreur")
	t.eq(r_neg.get_error_category(), OpResult.ErrorCategory.INVALID_VALUE, "valeur négative : catégorie INVALID_VALUE")
	t.ok(r_neg.get_value() == null, "valeur négative : aucune valeur exploitable")

	# 6. NaN : INVALID_VALUE.
	var r_nan: OpResult = EnvironmentGrid.read_stock(NAN)
	t.ok(r_nan.is_error(), "NaN : erreur")
	t.eq(r_nan.get_error_category(), OpResult.ErrorCategory.INVALID_VALUE, "NaN : catégorie INVALID_VALUE")

	# 7. +Inf : INVALID_VALUE.
	var r_inf: OpResult = EnvironmentGrid.read_stock(INF)
	t.ok(r_inf.is_error(), "+inf : erreur")
	t.eq(r_inf.get_error_category(), OpResult.ErrorCategory.INVALID_VALUE, "+inf : catégorie INVALID_VALUE")

	# 8. -Inf : INVALID_VALUE.
	var r_ninf: OpResult = EnvironmentGrid.read_stock(-INF)
	t.ok(r_ninf.is_error(), "-inf : erreur")
	t.eq(r_ninf.get_error_category(), OpResult.ErrorCategory.INVALID_VALUE, "-inf : catégorie INVALID_VALUE")


func expected_assertions() -> int:
	return 26
