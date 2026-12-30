# AIMERGENT M1 — Substance (design 02 §3.1, 03 §2.A).
#
# Donnée déclarative : identité d'une matière dans le registre global.
# Ne porte aucun comportement métabolique, aucune quantité environnementale.
#
# Invariants (vérifiés par validate(), appelé par SubstanceRegistry.register) :
#   - id : entier positif (≥ 1), unique dans le registre ;
#   - name : non vide ;
#   - formula : facultative, peut être vide ; non imposée à une composition terrestre ;
#   - unit : "UQS" (unité abstraite de quantité, 01 §4.2).

class_name Substance
extends RefCounted

const UNIT_UQS: String = "UQS"

## Identifiant unique dans le registre global.
var id: int = 0
## Nom lisible (ex. "glucose").
var name: String = ""
## Formule chimique optionnelle (ex. "C6H12O6"). Vide si absente.
var formula: String = ""
## Unité abstraite de quantité. Seule "UQS" est admise.
var unit: String = UNIT_UQS


func _init(p_id: int = 0, p_name: String = "", p_formula: String = "") -> void:
	id = p_id
	name = p_name
	formula = p_formula


## Valide les invariants d'une substance. Ne modifie pas la substance.
## Retourne OK_EMPTY si valide, ERROR (catégorie et contexte renseignés) sinon.
static func validate(sub: Substance) -> OpResult:
	if sub == null:
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "substance nulle")
	if sub.id < 1:
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "identifiant de substance invalide : %d (entier positif attendu)" % sub.id)
	if sub.name.strip_edges() == "":
		return OpResult.error(OpResult.ErrorCategory.MISSING_FIELD, "nom de substance absent (id %d)" % sub.id)
	if sub.unit != UNIT_UQS:
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "unité '%s' incohérente avec UQS (id %d)" % [sub.unit, sub.id])
	return OpResult.ok_empty()
