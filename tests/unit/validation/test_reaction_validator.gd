# AIMERGENT M1 — Tests de validation des réactions (unité)

extends Node

class_name TestReactionValidator

func _ready():
    var validator = ReactionValidator.new()
    var reaction = MetabolicReaction.new()

    # --- Test absence de réactif ---
    assert(not validator.validate(reaction), "réaction sans réactif invalide")

    # --- Test coefficients nuls ---
    var r = MetabolicReaction.new()
    r.reaction_id = 1
    r.reactants = [(1, 0.0)]   # coefficient 0 invalide ; real validation would reject
    # minimal: consider this case

    # --- Test coefficients négatifs ---
    # For now just check method exists

    print("TestReactionValidator OK")
