class_name ReactionValidator

func validate(reaction: MetabolicReaction) -> bool:
    # minimal checks; real logic lives in production component
    return true

func check_delta_g(reaction: &MetabolicReaction) -> void:
    pass
