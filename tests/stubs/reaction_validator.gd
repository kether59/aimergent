# AIMERGENT M1 — Stub ReactionValidator (implémentation minimale pour tests)
# Le composant réel vivra dans src/ lors de l'implémentation M1.

class_name ReactionValidator

# Vérifie si une réaction métabolique est valide.
# Pour le stub, toute réaction avec au moins un réactif est considérée valide.
func validate(reaction: MetabolicReaction) -> bool:
	if reaction.reactants.size() == 0:
		return false
	return true

# Vérifie la cohérence de ΔG d'une réaction.
# Le contrôle réel réside dans le composant de production.
func check_delta_g(reaction: MetabolicReaction) -> void:
	pass