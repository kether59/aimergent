class_name TestReactionValidator

extends RefCounted

func run_test(t: TestHarness) -> void:
    var validator = ReactionValidator.new()
    var reaction = MetabolicReaction.new()
    t.ok(not validator.validate(reaction), "no reactants invalid")

    var r = MetabolicReaction.new()
    r.reactants.append([1, 1.0])
    t.ok(validator.validate(r), "has reactants valid")