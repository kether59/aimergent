# AIMERGENT M1 — Résultat d'allocation concurrentielle (02 §3.8).
#
# Contrat de données uniquement. Unités des dictionnaires : UQS.
# consumed_by_cell : cell_id -> substance_id -> C_total (UQS).
# neutralized_by_cell : cell_id -> substance_id -> quantité neutralisée lue (UQS), traçabilité seulement.
# Les dictionnaires internes sont non typés : GDScript 4.8 refuse les dictionnaires typés imbriqués.

class_name AllocationResult
extends RefCounted

## Une entrée par demande, triée par (cell_id, organism_id, reaction_id). Aucune priorité.
var allocations: Array[ReactionAllocation] = []
var consumed_by_cell: Dictionary[int, Dictionary] = {}
var neutralized_by_cell: Dictionary[int, Dictionary] = {}
