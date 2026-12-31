# AIMERGENT M1 — Demande réactionnelle individuelle (02 §3.8).
#
# Contrat de données uniquement : aucune logique métier.
# Couple (organism_id, reaction_id) unique dans un cycle. xi_max en UR/cycle.
# Non modifiée pendant la résolution d'un cycle.

class_name ReactionRequest
extends RefCounted

## Organisme demandeur.
var organism_id: int = 0
## Réaction de la configuration de l'organisme.
var reaction_id: int = 0
## Cellule de la position de début de cycle.
var cell_id: int = 0
## Avancement maximal demandé ξ_max (UR/cycle, fini, ≥ 0).
var xi_max: float = 0.0
## Tous les réactifs de la réaction, un élément par substance.
var reactants: Array[ReactantDemand] = []


func _init(p_organism_id: int = 0, p_reaction_id: int = 0, p_cell_id: int = 0, p_xi_max: float = 0.0) -> void:
	organism_id = p_organism_id
	reaction_id = p_reaction_id
	cell_id = p_cell_id
	xi_max = p_xi_max
