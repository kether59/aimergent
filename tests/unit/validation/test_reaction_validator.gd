# AIMERGENT M1 — Tests de validation des réactions (production : src/validation/reaction_validator.gd)
# Convention : expose `run_test(t: TestHarness)` et `expected_assertions()`.
# Utilise les vraies classes de production : MetabolicReaction, ReactionValidator,
# SubstanceRegistry, Substance, OpResult. Aucune réaction réelle n'est inventée :
# les substances sont abstraites (ids 1, 2, 3) et seules les règles de 01 §5.1 / T-17 / T-19 sont testées.
# Chaque test construit ses propres objets : indépendant de l'ordre d'exécution.

class_name TestReactionValidator
extends RefCounted

const SUB_A: int = 1
const SUB_B: int = 2
const SUB_C: int = 3


func run_test(t: TestHarness) -> void:
	var registry: SubstanceRegistry = _make_registry()
	var validator: ReactionValidator = ReactionValidator.new()

	# --- Réaction valide de référence ---
	var base: MetabolicReaction = _make_reaction()
	_expect_ok(t, validator.validate(base, registry), "réaction valide acceptée")

	# --- Structure : réactifs et produits ---
	var no_reactants: MetabolicReaction = _make_reaction()
	no_reactants.reactants.clear()
	_expect_error(t, validator.validate(no_reactants, registry), OpResult.ErrorCategory.INVALID_CONFIG, "absence de réactif")

	var no_products: MetabolicReaction = _make_reaction()
	no_products.products.clear()
	_expect_error(t, validator.validate(no_products, registry), OpResult.ErrorCategory.INVALID_CONFIG, "absence de produit")

	# --- Structure : forme des entrées [substance_id, coefficient] ---
	var entry_size: MetabolicReaction = _make_reaction()
	entry_size.reactants.clear()
	entry_size.reactants.append([SUB_A, 1.0, 9.0])
	_expect_error(t, validator.validate(entry_size, registry), OpResult.ErrorCategory.INVALID_TYPE, "entrée à 3 éléments")

	var float_id: MetabolicReaction = _make_reaction()
	float_id.reactants.clear()
	float_id.reactants.append([1.0, 1.0])
	_expect_error(t, validator.validate(float_id, registry), OpResult.ErrorCategory.INVALID_TYPE, "substance_id de type float")

	var string_coeff: MetabolicReaction = _make_reaction()
	string_coeff.reactants.clear()
	string_coeff.reactants.append([SUB_A, "1"])
	_expect_error(t, validator.validate(string_coeff, registry), OpResult.ErrorCategory.INVALID_TYPE, "coefficient de type String")

	# --- Coefficients : strictement positifs et finis ---
	var zero_coeff: MetabolicReaction = _make_reaction()
	zero_coeff.reactants.clear()
	zero_coeff.reactants.append([SUB_A, 0.0])
	_expect_error(t, validator.validate(zero_coeff, registry), OpResult.ErrorCategory.INVALID_CONFIG, "coefficient nul")

	var negative_coeff: MetabolicReaction = _make_reaction()
	negative_coeff.products.clear()
	negative_coeff.products.append([SUB_B, -1.0])
	_expect_error(t, validator.validate(negative_coeff, registry), OpResult.ErrorCategory.INVALID_CONFIG, "coefficient négatif")

	var nan_coeff: MetabolicReaction = _make_reaction()
	nan_coeff.reactants.clear()
	nan_coeff.reactants.append([SUB_A, NAN])
	_expect_error(t, validator.validate(nan_coeff, registry), OpResult.ErrorCategory.INVALID_VALUE, "coefficient NaN")

	var inf_coeff: MetabolicReaction = _make_reaction()
	inf_coeff.products.clear()
	inf_coeff.products.append([SUB_B, INF])
	_expect_error(t, validator.validate(inf_coeff, registry), OpResult.ErrorCategory.INVALID_VALUE, "coefficient infini")

	var int_coeff: MetabolicReaction = _make_reaction()
	int_coeff.reactants.clear()
	int_coeff.reactants.append([SUB_A, 1])
	_expect_ok(t, validator.validate(int_coeff, registry), "coefficient entier 1 accepté")

	# --- Doublons intra-liste ---
	var dup_reactants: MetabolicReaction = _make_reaction()
	dup_reactants.reactants.clear()
	dup_reactants.reactants.append([SUB_A, 1.0])
	dup_reactants.reactants.append([SUB_A, 2.0])
	_expect_error(t, validator.validate(dup_reactants, registry), OpResult.ErrorCategory.INVALID_CONFIG, "doublon intra-réactifs")

	var dup_products: MetabolicReaction = _make_reaction()
	dup_products.products.clear()
	dup_products.products.append([SUB_B, 1.0])
	dup_products.products.append([SUB_B, 2.0])
	_expect_error(t, validator.validate(dup_products, registry), OpResult.ErrorCategory.INVALID_CONFIG, "doublon intra-produits")

	# --- Références aux substances (T-19) ---
	var unknown_reactant: MetabolicReaction = _make_reaction()
	unknown_reactant.reactants.clear()
	unknown_reactant.reactants.append([99, 1.0])
	_expect_error(t, validator.validate(unknown_reactant, registry), OpResult.ErrorCategory.UNKNOWN_SUBSTANCE, "réactif non déclaré")

	var unknown_product: MetabolicReaction = _make_reaction()
	unknown_product.products.clear()
	unknown_product.products.append([99, 1.0])
	_expect_error(t, validator.validate(unknown_product, registry), OpResult.ErrorCategory.UNKNOWN_SUBSTANCE, "produit non déclaré")

	_expect_error(t, validator.validate(base, null), OpResult.ErrorCategory.INVALID_VALUE, "registre nul")
	_expect_error(t, validator.validate(null, registry), OpResult.ErrorCategory.INVALID_VALUE, "réaction nulle")

	# --- Chevauchement réactif / produit : autorisé ---
	var overlap: MetabolicReaction = _make_reaction()
	overlap.reactants.clear()
	overlap.reactants.append([SUB_A, 1.0])
	overlap.products.clear()
	overlap.products.append([SUB_A, 2.0])
	_expect_ok(t, validator.validate(overlap, registry), "chevauchement réactif/produit accepté")

	# --- Soldes nets nuls avec énergie attribuée > 0 : rejet (01 §5.1) ---
	var net_zero_energy: MetabolicReaction = _make_reaction()
	net_zero_energy.reactants.clear()
	net_zero_energy.reactants.append([SUB_A, 1.0])
	net_zero_energy.reactants.append([SUB_B, 2.0])
	net_zero_energy.products.clear()
	net_zero_energy.products.append([SUB_A, 1.0])
	net_zero_energy.products.append([SUB_B, 2.0])
	net_zero_energy.energie_attribuee_par_UR = 1.0
	_expect_error(t, validator.validate(net_zero_energy, registry), OpResult.ErrorCategory.INVALID_CONFIG, "soldes nets nuls avec énergie > 0")

	# --- Soldes nets nuls avec énergie = 0 : accepté ---
	net_zero_energy.energie_attribuee_par_UR = 0.0
	_expect_ok(t, validator.validate(net_zero_energy, registry), "soldes nets nuls avec énergie = 0 accepté")

	# --- Soldes non tous nuls avec énergie > 0 : accepté ---
	var partial_net: MetabolicReaction = _make_reaction()
	partial_net.reactants.clear()
	partial_net.reactants.append([SUB_A, 1.0])
	partial_net.reactants.append([SUB_B, 1.0])
	partial_net.products.clear()
	partial_net.products.append([SUB_A, 1.0])
	partial_net.products.append([SUB_C, 1.0])
	_expect_ok(t, validator.validate(partial_net, registry), "soldes non tous nuls avec énergie > 0 accepté")

	# --- Énergie attribuée : ≥ 0, finie ---
	var negative_energy: MetabolicReaction = _make_reaction()
	negative_energy.energie_attribuee_par_UR = -0.1
	_expect_error(t, validator.validate(negative_energy, registry), OpResult.ErrorCategory.INVALID_CONFIG, "énergie attribuée négative (D7)")

	var nan_energy: MetabolicReaction = _make_reaction()
	nan_energy.energie_attribuee_par_UR = NAN
	_expect_error(t, validator.validate(nan_energy, registry), OpResult.ErrorCategory.INVALID_VALUE, "énergie attribuée NaN")

	var zero_energy: MetabolicReaction = _make_reaction()
	zero_energy.energie_attribuee_par_UR = 0.0
	_expect_ok(t, validator.validate(zero_energy, registry), "énergie attribuée nulle acceptée")

	# --- Fraction récupérée : dans [0, 1], finie ---
	var zero_fraction: MetabolicReaction = _make_reaction()
	zero_fraction.fraction_recuperee = 0.0
	_expect_ok(t, validator.validate(zero_fraction, registry), "fraction récupérée 0 acceptée (énergie dissipée)")

	var one_fraction: MetabolicReaction = _make_reaction()
	one_fraction.fraction_recuperee = 1.0
	_expect_ok(t, validator.validate(one_fraction, registry), "fraction récupérée 1 acceptée")

	var negative_fraction: MetabolicReaction = _make_reaction()
	negative_fraction.fraction_recuperee = -0.1
	_expect_error(t, validator.validate(negative_fraction, registry), OpResult.ErrorCategory.INVALID_CONFIG, "fraction récupérée < 0 (D7)")

	var big_fraction: MetabolicReaction = _make_reaction()
	big_fraction.fraction_recuperee = 1.1
	_expect_error(t, validator.validate(big_fraction, registry), OpResult.ErrorCategory.INVALID_CONFIG, "fraction récupérée > 1 (D7)")

	var nan_fraction: MetabolicReaction = _make_reaction()
	nan_fraction.fraction_recuperee = NAN
	_expect_error(t, validator.validate(nan_fraction, registry), OpResult.ErrorCategory.INVALID_VALUE, "fraction récupérée NaN")

	# --- Limite de débit : ≥ 0, finie ---
	var negative_limit: MetabolicReaction = _make_reaction()
	negative_limit.limite_debit = -1.0
	_expect_error(t, validator.validate(negative_limit, registry), OpResult.ErrorCategory.INVALID_CONFIG, "limite de débit négative (D7)")

	var nan_limit: MetabolicReaction = _make_reaction()
	nan_limit.limite_debit = NAN
	_expect_error(t, validator.validate(nan_limit, registry), OpResult.ErrorCategory.INVALID_VALUE, "limite de débit NaN")

	var zero_limit: MetabolicReaction = _make_reaction()
	zero_limit.limite_debit = 0.0
	_expect_ok(t, validator.validate(zero_limit, registry), "limite de débit 0 acceptée (réaction ne pouvant pas progresser, xi_max = 0)")

	var positive_limit: MetabolicReaction = _make_reaction()
	positive_limit.limite_debit = 3.5
	_expect_ok(t, validator.validate(positive_limit, registry), "limite de débit > 0 acceptée (réaction potentiellement réalisable)")

	var infinite_limit: MetabolicReaction = _make_reaction()
	infinite_limit.limite_debit = INF
	_expect_error(t, validator.validate(infinite_limit, registry), OpResult.ErrorCategory.INVALID_VALUE, "limite de débit infinie rejetée (pas de débit illimité en M1)")

	# --- Paramètres jamais renseignés : refus (aucune valeur par défaut injectée) ---
	var unset: MetabolicReaction = MetabolicReaction.new(10)
	unset.reactants.append([SUB_A, 1.0])
	unset.products.append([SUB_B, 2.0])
	_expect_error(t, validator.validate(unset, registry), OpResult.ErrorCategory.INVALID_VALUE, "paramètres énergétiques non renseignés")

	# --- ΔG : matrice de validation T-17 ---
	var dg_absent_none: MetabolicReaction = _make_reaction()
	_expect_ok(t, validator.validate(dg_absent_none, registry), "ΔG absent, type absent, conditions absentes : accepté")

	var dg_absent_type: MetabolicReaction = _make_reaction()
	dg_absent_type.delta_g_type = MetabolicReaction.DeltaGType.CONDITIONAL
	_expect_error(t, validator.validate(dg_absent_type, registry), OpResult.ErrorCategory.INVALID_CONFIG, "ΔG absent, type CONDITIONAL renseigné : rejeté")

	var dg_absent_standard: MetabolicReaction = _make_reaction()
	dg_absent_standard.delta_g_type = MetabolicReaction.DeltaGType.STANDARD_BIOCHEMICAL
	_expect_error(t, validator.validate(dg_absent_standard, registry), OpResult.ErrorCategory.INVALID_CONFIG, "ΔG absent, type STANDARD renseigné : rejeté")

	var dg_absent_conditions: MetabolicReaction = _make_reaction()
	dg_absent_conditions.delta_g_conditions = "25 °C"
	_expect_error(t, validator.validate(dg_absent_conditions, registry), OpResult.ErrorCategory.INVALID_CONFIG, "ΔG absent, conditions renseignées : rejeté")

	var dg_present_no_type: MetabolicReaction = _make_reaction()
	dg_present_no_type.has_delta_g_reaction = true
	dg_present_no_type.delta_g_reaction = -5.0
	_expect_error(t, validator.validate(dg_present_no_type, registry), OpResult.ErrorCategory.INVALID_CONFIG, "ΔG présent, type absent : rejeté")

	var dg_conditional_no_conditions: MetabolicReaction = _make_reaction()
	dg_conditional_no_conditions.has_delta_g_reaction = true
	dg_conditional_no_conditions.delta_g_reaction = -5.0
	dg_conditional_no_conditions.delta_g_type = MetabolicReaction.DeltaGType.CONDITIONAL
	_expect_error(t, validator.validate(dg_conditional_no_conditions, registry), OpResult.ErrorCategory.INVALID_CONFIG, "CONDITIONAL sans conditions : rejeté")

	var dg_conditional_blank: MetabolicReaction = _make_reaction()
	dg_conditional_blank.has_delta_g_reaction = true
	dg_conditional_blank.delta_g_reaction = -5.0
	dg_conditional_blank.delta_g_type = MetabolicReaction.DeltaGType.CONDITIONAL
	dg_conditional_blank.delta_g_conditions = "   "
	_expect_error(t, validator.validate(dg_conditional_blank, registry), OpResult.ErrorCategory.INVALID_CONFIG, "CONDITIONAL avec conditions blanches : rejeté")

	var dg_conditional_ok: MetabolicReaction = _make_reaction()
	dg_conditional_ok.has_delta_g_reaction = true
	dg_conditional_ok.delta_g_reaction = -5.0
	dg_conditional_ok.delta_g_type = MetabolicReaction.DeltaGType.CONDITIONAL
	dg_conditional_ok.delta_g_conditions = "conditions décrites"
	_expect_ok(t, validator.validate(dg_conditional_ok, registry), "CONDITIONAL, conditions, ΔG < 0 avec énergie > 0 : accepté")

	var dg_conditional_positive: MetabolicReaction = _make_reaction()
	dg_conditional_positive.has_delta_g_reaction = true
	dg_conditional_positive.delta_g_reaction = 5.0
	dg_conditional_positive.delta_g_type = MetabolicReaction.DeltaGType.CONDITIONAL
	dg_conditional_positive.delta_g_conditions = "conditions décrites"
	_expect_error(t, validator.validate(dg_conditional_positive, registry), OpResult.ErrorCategory.INVALID_CONFIG, "CONDITIONAL, ΔG > 0 avec énergie > 0 : rejeté")

	var dg_conditional_zero: MetabolicReaction = _make_reaction()
	dg_conditional_zero.has_delta_g_reaction = true
	dg_conditional_zero.delta_g_reaction = 0.0
	dg_conditional_zero.delta_g_type = MetabolicReaction.DeltaGType.CONDITIONAL
	dg_conditional_zero.delta_g_conditions = "conditions décrites"
	_expect_error(t, validator.validate(dg_conditional_zero, registry), OpResult.ErrorCategory.INVALID_CONFIG, "CONDITIONAL, ΔG = 0 avec énergie > 0 : rejeté (seuil strict)")

	var dg_conditional_no_energy: MetabolicReaction = _make_reaction()
	dg_conditional_no_energy.has_delta_g_reaction = true
	dg_conditional_no_energy.delta_g_reaction = 5.0
	dg_conditional_no_energy.delta_g_type = MetabolicReaction.DeltaGType.CONDITIONAL
	dg_conditional_no_energy.delta_g_conditions = "conditions décrites"
	dg_conditional_no_energy.energie_attribuee_par_UR = 0.0
	_expect_ok(t, validator.validate(dg_conditional_no_energy, registry), "CONDITIONAL, ΔG > 0 avec énergie = 0 : accepté")

	var dg_standard_positive: MetabolicReaction = _make_reaction()
	dg_standard_positive.has_delta_g_reaction = true
	dg_standard_positive.delta_g_reaction = 5.0
	dg_standard_positive.delta_g_type = MetabolicReaction.DeltaGType.STANDARD_BIOCHEMICAL
	_expect_ok(t, validator.validate(dg_standard_positive, registry), "STANDARD sans conditions, ΔG°' > 0 : accepté (pas de rejet sur le signe)")

	var dg_standard_conditions: MetabolicReaction = _make_reaction()
	dg_standard_conditions.has_delta_g_reaction = true
	dg_standard_conditions.delta_g_reaction = -5.0
	dg_standard_conditions.delta_g_type = MetabolicReaction.DeltaGType.STANDARD_BIOCHEMICAL
	dg_standard_conditions.delta_g_conditions = "renseigné"
	_expect_error(t, validator.validate(dg_standard_conditions, registry), OpResult.ErrorCategory.INVALID_CONFIG, "STANDARD avec conditions renseignées : rejeté")

	var dg_nan: MetabolicReaction = _make_reaction()
	dg_nan.has_delta_g_reaction = true
	dg_nan.delta_g_reaction = NAN
	dg_nan.delta_g_type = MetabolicReaction.DeltaGType.STANDARD_BIOCHEMICAL
	_expect_error(t, validator.validate(dg_nan, registry), OpResult.ErrorCategory.INVALID_VALUE, "ΔG NaN : rejeté")

	# --- Matrice T-17 complète : toutes les combinaisons (has_delta_g, delta_g_type, delta_g_conditions) ---
	# ACCEPTÉ uniquement pour : (absent, ABSENT, vide), (présent, STANDARD, vide), (présent, CONDITIONAL, renseigné).
	# Énergie attribuée > 0 et ΔG = -5.0 quand présent : le signe est alors conforme pour CONDITIONAL.
	var dg_flags: Array = [false, true]
	var dg_types: Array = [MetabolicReaction.DeltaGType.ABSENT, MetabolicReaction.DeltaGType.STANDARD_BIOCHEMICAL, MetabolicReaction.DeltaGType.CONDITIONAL]
	var dg_texts: Array = ["", "conditions décrites"]
	for has_dg in dg_flags:
		for dg_type in dg_types:
			for text in dg_texts:
				var combo: MetabolicReaction = _make_reaction()
				combo.has_delta_g_reaction = has_dg
				combo.delta_g_reaction = -5.0 if has_dg else 0.0
				combo.delta_g_type = dg_type
				combo.delta_g_conditions = text
				var expected_ok: bool = (not has_dg and dg_type == MetabolicReaction.DeltaGType.ABSENT and text == "") \
					or (has_dg and dg_type == MetabolicReaction.DeltaGType.STANDARD_BIOCHEMICAL and text == "") \
					or (has_dg and dg_type == MetabolicReaction.DeltaGType.CONDITIONAL and text != "")
				var accepted: bool = not validator.validate(combo, registry).is_error()
				t.eq(accepted, expected_ok, "matrice ΔG : présence=%s, type=%d, conditions=%s" % [has_dg, dg_type, text])

	# --- Conditions de fonctionnement : liste vide obligatoire en M1 ---
	var conditions_set: MetabolicReaction = _make_reaction()
	conditions_set.conditions.append("condition quelconque")
	_expect_error(t, validator.validate(conditions_set, registry), OpResult.ErrorCategory.INVALID_CONFIG, "conditions de fonctionnement non vides")

	# --- validate_all : unicité des reaction_id et validation de chaque réaction ---
	var empty_list: Array[MetabolicReaction] = []
	_expect_ok(t, validator.validate_all(empty_list, registry), "configuration sans réaction : OK_EMPTY")

	var first: MetabolicReaction = _make_reaction(1)
	var second: MetabolicReaction = _make_reaction(2)
	second.products.clear()
	second.products.append([SUB_C, 1.0])
	var valid_pair: Array[MetabolicReaction] = [first, second]
	_expect_ok(t, validator.validate_all(valid_pair, registry), "deux réactions valides distinctes : OK_EMPTY")

	var same_id_a: MetabolicReaction = _make_reaction(5)
	var same_id_b: MetabolicReaction = _make_reaction(5)
	var duplicate_ids: Array[MetabolicReaction] = [same_id_a, same_id_b]
	_expect_error(t, validator.validate_all(duplicate_ids, registry), OpResult.ErrorCategory.INVALID_CONFIG, "reaction_id dupliqué dans la configuration")

	var bad_energy: MetabolicReaction = _make_reaction(3)
	bad_energy.energie_attribuee_par_UR = -1.0
	var one_invalid: Array[MetabolicReaction] = [_make_reaction(4), bad_energy]
	_expect_error(t, validator.validate_all(one_invalid, registry), OpResult.ErrorCategory.INVALID_CONFIG, "une réaction invalide dans la configuration (D7)")

	var with_null: Array[MetabolicReaction] = [_make_reaction(6), null]
	_expect_error(t, validator.validate_all(with_null, registry), OpResult.ErrorCategory.INVALID_VALUE, "réaction nulle dans la configuration")

	var undeclared_in_list: MetabolicReaction = _make_reaction(8)
	undeclared_in_list.reactants.clear()
	undeclared_in_list.reactants.append([99, 1.0])
	var list_with_unknown: Array[MetabolicReaction] = [_make_reaction(7), undeclared_in_list]
	_expect_error(t, validator.validate_all(list_with_unknown, registry), OpResult.ErrorCategory.UNKNOWN_SUBSTANCE, "substance non déclarée dans la configuration")

	# --- Contexte d'erreur : identifie la réaction concernée ---
	var with_context: MetabolicReaction = _make_reaction(42)
	with_context.energie_attribuee_par_UR = -1.0
	var context_result: OpResult = validator.validate(with_context, registry)
	t.ok(context_result.get_error_context().find("42") >= 0, "contexte d'erreur identifie la réaction 42")

	# --- Validation sans modification de la réaction ---
	t.eq(base.reactants.size(), 1, "validate ne modifie pas les réactifs")
	t.eq(base.energie_attribuee_par_UR, 1.0, "validate ne modifie pas l'énergie attribuée")


# Réaction valide de référence, à substances abstraites (aucune chimie réelle).
func _make_reaction(p_id: int = 10) -> MetabolicReaction:
	var reaction: MetabolicReaction = MetabolicReaction.new(p_id)
	reaction.reactants.append([SUB_A, 1.0])
	reaction.products.append([SUB_B, 2.0])
	reaction.energie_attribuee_par_UR = 1.0
	reaction.fraction_recuperee = 0.5
	reaction.limite_debit = 2.0
	return reaction


func _make_registry() -> SubstanceRegistry:
	var registry: SubstanceRegistry = SubstanceRegistry.new()
	registry.register(Substance.new(SUB_A, "substance A"))
	registry.register(Substance.new(SUB_B, "substance B"))
	registry.register(Substance.new(SUB_C, "substance C"))
	return registry


# Deux assertions : statut ERROR et catégorie attendue.
func _expect_error(t: TestHarness, result: OpResult, category: int, label: String) -> void:
	t.eq(result.get_status(), OpResult.OpStatus.ERROR, label + " : statut ERROR")
	t.eq(result.get_error_category(), category, label + " : catégorie attendue")


# Une assertion : statut OK_EMPTY.
func _expect_ok(t: TestHarness, result: OpResult, label: String) -> void:
	t.eq(result.get_status(), OpResult.OpStatus.OK_EMPTY, label)


func expected_assertions() -> int:
	return 111
