# AIMERGENT M1 — Stub MetabolicReaction (implémentation minimale pour tests)
# Le composant réel vivra dans src/ lors de l'implémentation M1.

class_name MetabolicReaction

# Enumérisation des types ΔG pour les réactions conditionnelles.
enum DeltaGType { STANDARD_BIOCHEMICAL, CONDITIONAL }

# ID unique de la réaction.
var reaction_id: int = 0

# Liste de réactifs : chaque élément est un Array [substance_id, coefficient].
# Représentation simplifiée pour le stub (le type réel sera défini plus tard).
var reactants: Array[Array] = []

# Liste de produits : chaque élément est un Array [substance_id, coefficient].
var products: Array[Array] = []

# ΔG de la réaction (optionnel ; None si non applicable).
var delta_g_reaction: float = 0.0

# Type de ΔG (STANDARD_BIOCHEMICAL ou CONDITIONAL).
var delta_g_type: DeltaGType = DeltaGType.STANDARD_BIOCHEMICAL

# Conditions pour la valeur conditionnelle de ΔG (vide si standard).
var delta_g_conditions: String = ""

# Énergie attribuée par unité réactif (doit être >= 0).
var energie_attribuee_par_UR: float = 0.0

# Fraction récupérée dans la réaction (0..1).
var fraction_recuperee: float = 1.0

# Conditions (liste de noms de substances/conditions contextuelles).
var conditions: Array[String] = []

# Limite de débit de la réaction.
var limite_debit: float = 0.0


func _init(p_id: int = 0) -> void:
	reaction_id = p_id