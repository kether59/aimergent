# AIMERGENT M1 — Tests unitaires de MetabolicReaction (production : src/data/metabolic_reaction.gd)
# Convention : expose `run_test(t: TestHarness)` et `expected_assertions()`.
# Vérifie les valeurs initiales : aucune donnée requise n'est complétée par une
# valeur plausible (02 §8.1 : aucune valeur par défaut injectée).

class_name TestMetabolicReaction
extends RefCounted

func run_test(t: TestHarness) -> void:
	var reaction: MetabolicReaction = MetabolicReaction.new(7)

	t.eq(reaction.reaction_id, 7, "reaction_id transmis au constructeur")
	t.eq(reaction.reactants.size(), 0, "réactifs vides par défaut")
	t.eq(reaction.products.size(), 0, "produits vides par défaut")
	t.eq(reaction.has_delta_g_reaction, false, "ΔG absent par défaut")
	t.eq(reaction.delta_g_type, MetabolicReaction.DeltaGType.ABSENT, "type ΔG ABSENT par défaut")
	t.eq(reaction.delta_g_conditions, "", "conditions ΔG vides par défaut")
	t.eq(reaction.conditions.size(), 0, "conditions de fonctionnement vides par défaut")
	t.ok(is_nan(reaction.energie_attribuee_par_UR), "énergie attribuée non renseignée (NaN) par défaut")
	t.ok(is_nan(reaction.fraction_recuperee), "fraction récupérée non renseignée (NaN) par défaut")
	t.ok(is_nan(reaction.limite_debit), "limite de débit non renseignée (NaN) par défaut")

func expected_assertions() -> int:
	return 10
