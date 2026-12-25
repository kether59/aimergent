# AIMERGENT M1 — Stub Substance (implémentation minimale pour tests)
# Le composant réel vivra dans src/ lors de l'implémentation M1.

class_name Substance

# Identifiant unique dans le registre global.
var id: int

# Nom lisible (ex. "glucose").
var name: String

# Formule chimique optionnelle (ex. "C6H12O6").
# Vide si absente (GDScript 4.x n'a pas de type nullable).
var formula: String = ""

# Unité abstraite de quantité de substance.
var unit: String = "UQS"


func _init(p_id: int = 0, p_name: String = "", p_formula: String = "", p_unit: String = "UQS") -> void:
	id = p_id
	name = p_name
	formula = p_formula
	unit = p_unit