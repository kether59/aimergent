class_name SubstanceRegistry

var _registry: Dictionary[int, Substance] = {}

func register(sub: Substance) -> String:
    if sub.id in _registry:
        return "ID duplicate"
    _registry[sub.id] = sub
    return "OK"

func get_substance(id: int) -> Substance:
    return _registry.get(id)

func validate_reference(_org_id: int, _rxn_id: int, sub_id: int) -> bool:
    return sub_id in _registry
