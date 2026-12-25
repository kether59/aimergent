# AIMERGENT M1 — Stub SubstanceRegistry (implémentation minimale pour tests)
# Le composant réel vivra dans src/ lors de l'implémentation M1.

class_name SubstanceRegistry

# Registre interne : id → Substance
var _registry: Dictionary[int, Substance] = {}

# Enregistre une substance. Retourne "OK" ou "ID duplicate" si l'ID existe déjà.
func register(sub: Substance) -> String:
	if sub.id in _registry:
		return "ID duplicate"
	_registry[sub.id] = sub
	return "OK"

# Retourne la substance correspondant à l'ID, ou null si absente.
func get_substance(id: int) -> Substance:
	return _registry.get(id)

# Valide qu'une substance est enregistrée dans le registre.
func validate_reference(_org_id: int, _rxn_id: int, sub_id: int) -> bool:
	return sub_id in _registry