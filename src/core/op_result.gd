# AIMERGENT M1 — Résultat d'opération (convention de retour, design 02 §3.9 / 03 §1.1).
#
# Enveloppe minimale pour les opérations susceptibles d'échouer. Pas de framework
# d'erreurs : GDScript 4.x n'a pas d'exceptions ni de type Result générique.
#
# Statuts :
#   OK        : succès avec un résultat exploitable (get_value()).
#   OK_EMPTY  : succès sans résultat.
#   ERROR     : échec ; catégorie et contexte renseignés, aucune valeur exploitable.
#
# Construction : uniquement par les fabriques ok(), ok_empty(), error().
# OpResult.new() seul produit un ERROR (jamais un succès implicite).
#
# Choix d'implémentation (non tranchés par les documents) :
#   - ok(null) est requalifié en ERROR INVALID_VALUE : un OK sans valeur n'est pas exploitable.
#   - Pour un statut autre que ERROR, get_error_category() retourne NO_CATEGORY (-1),
#     car l'enum ErrorCategory n'a pas de valeur « aucune ».
#   - La valeur n'est pas exposée en champ public : seul get_value() la lit, et il
#     retourne null hors statut OK.

class_name OpResult
extends RefCounted

enum OpStatus { OK, OK_EMPTY, ERROR }

enum ErrorCategory {
	INVALID_VALUE,
	MISSING_FIELD,
	INVALID_TYPE,
	UNKNOWN_SUBSTANCE,
	INVALID_CELL,
	INVALID_REQUEST,
	NUMERIC_OVERFLOW,
	INVARIANT_VIOLATION,
	RNG_INVALID,
	FORMAT_UNKNOWN,
	FORMAT_INCOMPATIBLE,
	INVALID_CONFIG,
}

## Valeur de get_error_category() lorsque le statut n'est pas ERROR.
const NO_CATEGORY: int = -1

var _status: OpStatus = OpStatus.ERROR
var _value: Variant = null
var _error_category: int = ErrorCategory.INVALID_VALUE
var _error_context: String = "OpResult non construit par une fabrique"


## Succès avec un résultat exploitable. Une valeur null est refusée (ERROR INVALID_VALUE).
static func ok(value: Variant) -> OpResult:
	if value == null:
		return error(ErrorCategory.INVALID_VALUE, "valeur nulle pour un résultat OK")
	var result := OpResult.new()
	result._status = OpStatus.OK
	result._value = value
	result._error_category = NO_CATEGORY
	result._error_context = ""
	return result


## Succès sans résultat.
static func ok_empty() -> OpResult:
	var result := OpResult.new()
	result._status = OpStatus.OK_EMPTY
	result._value = null
	result._error_category = NO_CATEGORY
	result._error_context = ""
	return result


## Échec avec catégorie et contexte.
static func error(category: ErrorCategory, context: String) -> OpResult:
	var result := OpResult.new()
	result._status = OpStatus.ERROR
	result._value = null
	result._error_category = category
	result._error_context = context
	return result


func get_status() -> OpStatus:
	return _status


func is_error() -> bool:
	return _status == OpStatus.ERROR


## Retourne la valeur si le statut est OK, sinon null.
func get_value() -> Variant:
	if _status != OpStatus.OK:
		return null
	return _value


## Retourne la catégorie d'erreur si le statut est ERROR, sinon NO_CATEGORY.
func get_error_category() -> int:
	if _status != OpStatus.ERROR:
		return NO_CATEGORY
	return _error_category


## Retourne le contexte d'erreur si le statut est ERROR, sinon "".
func get_error_context() -> String:
	if _status != OpStatus.ERROR:
		return ""
	return _error_context
