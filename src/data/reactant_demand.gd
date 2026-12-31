# AIMERGENT M1 — Demande d'un réactif pour une réaction (02 §3.8).
#
# Contrat de données uniquement : aucune logique métier.
# Unités : coefficient en UQS/UR ; required_quantity en UQS/cycle.

class_name ReactantDemand
extends RefCounted

## Identifiant de la substance réactif (déclarée dans le registre).
var substance_id: int = 0
## Coefficient stœchiométrique a(i,r,s) : UQS/UR, fini et strictement positif.
var coefficient: float = 0.0
## Quantité demandée d(i,r,s) = xi_max × coefficient : UQS/cycle, fini et ≥ 0.
var required_quantity: float = 0.0


func _init(p_substance_id: int = 0, p_coefficient: float = 0.0, p_required_quantity: float = 0.0) -> void:
	substance_id = p_substance_id
	coefficient = p_coefficient
	required_quantity = p_required_quantity
