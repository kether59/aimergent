# AIMERGENT M1 — MetabolicReaction (design 01 §5.1, 02 §3.2).
#
# Donnée déclarative d'une réaction métabolique de configuration.
# Ne contient aucun calcul métabolique : la validation est dans ReactionValidator.
#
# Choix de représentation (documentés) :
#   - reactants / products : Array[Array], chaque entrée [substance_id: int, coefficient: float]
#     (format de 02 §3.2). Le validateur vérifie la forme de chaque entrée.
#   - Valeurs numériques requises (energie_attribuee_par_UR, fraction_recuperee, limite_debit) :
#     initialisées à NAN. Une valeur jamais renseignée est donc refusée par le validateur,
#     sans valeur par défaut plausible injectée (02 §8.1).
#   - delta_g_type : ABSENT par défaut (décision 1). Contrat :
#       has_delta_g_reaction == false -> delta_g_type == ABSENT et delta_g_conditions absentes ;
#       has_delta_g_reaction == true  -> delta_g_type == STANDARD_BIOCHEMICAL ou CONDITIONAL.
#     Valeur ABSENT ajoutée à l'enum de 02 §3.2 (contrat mis à jour dans 02 §3.2).
#   - limite_debit (décision 3) : UR/cycle, fini, ≥ 0.
#       0 : la réaction ne peut pas progresser pendant le cycle (xi_max = 0, 03 §2.D) ;
#       > 0 : réaction potentiellement réalisable ; < 0 ou non fini : configuration invalide.
#     Aucune valeur infinie et aucun débit illimité en M1.

class_name MetabolicReaction
extends RefCounted

enum DeltaGType {
	ABSENT,
	STANDARD_BIOCHEMICAL,
	CONDITIONAL,
}

## Identifiant unique dans la configuration métabolique.
var reaction_id: int = 0
## Réactifs : chaque entrée [substance_id, coefficient].
var reactants: Array[Array] = []
## Produits : chaque entrée [substance_id, coefficient].
var products: Array[Array] = []
## Présence explicite de delta_g_reaction (false = absent).
var has_delta_g_reaction: bool = false
## ΔG de référence (kJ/mol de réaction telle qu'écrite). Utilisé seulement si has_delta_g_reaction.
var delta_g_reaction: float = 0.0
## Nature de delta_g_reaction. ABSENT si has_delta_g_reaction est false.
var delta_g_type: DeltaGType = DeltaGType.ABSENT
## Conditions décrivant une valeur CONDITIONAL (métadonnée, jamais évaluée en M1).
var delta_g_conditions: String = ""
## Énergie abstraite attribuée par unité de réaction (UE/UR), ≥ 0.
var energie_attribuee_par_UR: float = NAN
## Fraction de l'énergie attribuée effectivement captée, dans [0, 1].
var fraction_recuperee: float = NAN
## Conditions de fonctionnement : liste vide obligatoire en M1.
var conditions: Array[String] = []
## Plafond de réaction par cycle (UR/cycle), ≥ 0.
var limite_debit: float = NAN


func _init(p_reaction_id: int = 0) -> void:
	reaction_id = p_reaction_id
