# AIMERGENT M1 — Avancement effectif accordé à une demande (02 §3.8).
#
# Contrat de données uniquement. xi_effective en UR/cycle, UNIQUE pour tous les réactifs de la réaction.
# Invariant (vérifié par ResourceAllocator) : 0 ≤ xi_effective ≤ xi_max de la demande.

class_name ReactionAllocation
extends RefCounted

var organism_id: int = 0
var reaction_id: int = 0
var cell_id: int = 0
## Avancement effectif ξ_effectif (UR/cycle).
var xi_effective: float = 0.0


func _init(p_organism_id: int = 0, p_reaction_id: int = 0, p_cell_id: int = 0, p_xi_effective: float = 0.0) -> void:
	organism_id = p_organism_id
	reaction_id = p_reaction_id
	cell_id = p_cell_id
	xi_effective = p_xi_effective
