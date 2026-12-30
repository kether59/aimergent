# AIMERGENT M1 — SubstanceRegistry (design 02 §6.1, 03 §2.A).
#
# Registre central des substances déclarées. Garantit l'unicité des identifiants.
#
# Règles :
#   - register() valide la substance (Substance.validate) AVANT toute écriture :
#     un refus ne modifie jamais l'état du registre.
#   - Un identifiant déjà déclaré est refusé (INVALID_CONFIG), jamais écrasé.
#   - register() stocke une copie : une modification ultérieure de la substance
#     source ne modifie pas le registre (données figées après validation, 02 §5.1).
#     GDScript n'offre pas d'objet en lecture seule ; la copie est le moyen retenu.
#   - get_substance() et is_declared() sont des requêtes : elles ne modifient rien.

class_name SubstanceRegistry
extends RefCounted

var _substances: Dictionary[int, Substance] = {}


## Déclare une substance. Retourne OK_EMPTY, ou ERROR (registre inchangé).
func register(sub: Substance) -> OpResult:
	var check: OpResult = Substance.validate(sub)
	if check.is_error():
		return check
	if _substances.has(sub.id):
		return OpResult.error(
			OpResult.ErrorCategory.INVALID_CONFIG,
			"identifiant de substance dupliqué : %d" % sub.id
		)
	var stored := Substance.new(sub.id, sub.name, sub.formula)
	stored.unit = sub.unit
	_substances[sub.id] = stored
	return OpResult.ok_empty()


## Retourne la substance déclarée, ou null si l'identifiant est inconnu.
func get_substance(substance_id: int) -> Substance:
	if _substances.has(substance_id):
		return _substances[substance_id]
	return null


## Indique si l'identifiant est déclaré dans le registre.
func is_declared(substance_id: int) -> bool:
	return _substances.has(substance_id)
