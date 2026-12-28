# AIMERGENT M1 — Stub ReactionValidator (implémentation minimale pour tests)
# Le composant réel vivra dans src/ lors de l'implémentation M1.
#
# Périmètre du stub — règles structurelles minimales définies par la
# conception M1 (docs/milestones/M1/design/02-modele-donnees §6.1, étape 2) :
#   - au moins un réactif ET au moins un produit ;
#   - chaque entrée doit contenir exactement 2 éléments ;
#   - chaque substance_id doit être un entier valide ;
#   - chaque coefficient doit être numérique, strictement positif (> 0)
#     et fini (rejeter NaN et INF) ;
#   - aucun doublon de substance_id intra-liste (réactifs ni produits).

class_name ReactionValidator

# Vérifie si une réaction métabolique est structurellement valide
# (périmètre limité aux règles listées en tête de fichier).
func validate(reaction: MetabolicReaction) -> bool:
	if reaction.reactants.size() == 0:
		return false
	if reaction.products.size() == 0:
		return false
	if not _entries_valid(reaction.reactants):
		return false
	if not _entries_valid(reaction.products):
		return false
	return true

# Vérifie une liste d'entrées [substance_id, coefficient] :
# entrée bien formée (exactement 2 éléments), substance_id entier,
# coefficient numérique strictement positif et fini (rejette NaN et INF),
# aucun doublon de substance_id.
func _entries_valid(entries: Array) -> bool:
	var seen: Dictionary = {}
	for entry in entries:
		if not (entry is Array) or entry.size() != 2:
			return false
		var substance_id = entry[0]
		var coefficient = entry[1]
		# substance_id doit être un entier valide
		if typeof(substance_id) != TYPE_INT:
			return false
		# coefficient doit être numérique (int ou float)
		var is_number: bool = typeof(coefficient) == TYPE_FLOAT or typeof(coefficient) == TYPE_INT
		if not is_number:
			return false
		# coefficient doit être strictement positif (> 0) et fini (pas NaN ni INF)
		if coefficient <= 0:
			return false
		if coefficient != coefficient:  # NaN check
			return false
		if coefficient > 1e308 or coefficient < -1e308:  # INF check (approx)
			return false
		# aucun doublon de substance_id
		if seen.has(substance_id):
			return false
		seen[substance_id] = true
	return true

# Vérifie la cohérence de ΔG d'une réaction.
# Non implémenté dans le stub (comportement attendu du moteur réel).
func check_delta_g(reaction: MetabolicReaction) -> void:
	pass
