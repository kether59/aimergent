# AIMERGENT M1 — Stub ReactionValidator (implémentation minimale pour tests)
# Le composant réel vivra dans src/ lors de l'implémentation M1.
#
# Périmètre du stub — règles structurelles minimales définies par la
# conception M1 (docs/milestones/M1/design/02-modele-donnees §6.1, étape 2) :
#   - au moins un réactif ET au moins un produit ;
#   - chaque coefficient strictement positif (> 0) ;
#   - aucun doublon de substance_id intra-liste (réactifs ni produits).
#
# Règles NON implémentées dans ce stub (attendues du moteur réel) :
#   - existence des substance_id dans le registre global ;
#   - unicité du reaction_id dans la configuration ;
#   - cohérence des champs ΔG (présence/type/conditions) ;
#   - `fraction_recuperee` ∈ [0, 1] ;
#   - `limite_debit` ≥ 0 ;
#   - `conditions` vide en M1 ;
#   - solde net tous nuls avec `energie_attribuee_par_UR > 0`.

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
# entrée bien formée, coefficient > 0, aucun doublon de substance_id.
func _entries_valid(entries: Array) -> bool:
	var seen: Dictionary = {}
	for entry in entries:
		if not (entry is Array) or entry.size() < 2:
			return false
		var substance_id = entry[0]
		var coefficient = entry[1]
		var is_number: bool = typeof(coefficient) == TYPE_FLOAT or typeof(coefficient) == TYPE_INT
		if not is_number or coefficient <= 0:
			return false
		if seen.has(substance_id):
			return false
		seen[substance_id] = true
	return true

# Vérifie la cohérence de ΔG d'une réaction.
# Non implémenté dans le stub (comportement attendu du moteur réel).
func check_delta_g(reaction: MetabolicReaction) -> void:
	pass