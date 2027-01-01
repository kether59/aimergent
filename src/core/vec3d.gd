# AIMERGENT M1 — Vecteur 3D en float64 (design 01 §9.0, contrat numérique M1).
#
# Représentation de référence des positions, directions et bornes géométriques.
# Les composantes sont des float (float64). Les calculs n'utilisent aucun type
# natif de Godot pour vecteur : l'arithmétique est écrite composante par composante.
#
# Règles :
#   - Aucune tolérance géométrique, aucun epsilon, aucune substitution silencieuse.
#   - Une entrée non finie (NaN, ±Inf) produit INVALID_VALUE.
#   - Un débordement du calcul produit NUMERIC_OVERFLOW (frontière : voir norm()).
#   - Une normalisation d'un vecteur dont la norme vaut zéro produit INVALID_VALUE ;
#     aucune direction de remplacement n'est jamais fournie.
#   - Les opérations ne modifient jamais leurs opérandes ; elles retournent un
#     nouvel objet ou un OpResult.
#
# Choix d'implémentation (non tranchés par les documents) :
#   - Norme et normalisation par mise à l'échelle : m = max(|x|, |y|, |z|) ;
#     r = (x/m, y/m, z/m), dont chaque composante est dans [-1, 1] ; s = Σ r² ∈ [1, 3] ;
#     norme = m·√s ; unitaire = r/√s. Aucun carré de grandeur brute n'est calculé,
#     donc ni débordement ni sous-débordement parasites.
#     Frontière : NUMERIC_OVERFLOW est décidé sur le résultat calculé m·√s (non fini).
#     Le calcul arrondit à chaque opération (division, racine, produit) : il n'est
#     pas garanti arrondi correct. Près de float64 max, il peut donc diverger du
#     résultat exact d'environ un ulp (ex. norm(max, 2^-26·max, 0) retourne max,
#     alors que l'exact dépasse max de ~1 ulp). Ce cas est testé comme limite connue.
#   - Distance : différences directes. Une différence qui déborde implique une
#     distance supérieure à float64 max (elle lui est au moins égale en valeur
#     absolue) : NUMERIC_OVERFLOW est alors le résultat réel.
#   - dot() reste un produit scalaire naïf : un produit ou une somme partielle
#     qui déborde est refusé même si la somme finale serait représentable.
#   - Les bornes de clamp doivent satisfaire lo <= hi composante par composante ;
#     sinon INVALID_VALUE.

class_name Vec3d
extends RefCounted

var x: float
var y: float
var z: float


func _init(p_x: float, p_y: float, p_z: float) -> void:
	x = p_x
	y = p_y
	z = p_z


## Vrai si les trois composantes sont finies (ni NaN, ni ±Inf).
func has_finite_components() -> bool:
	return is_finite(x) and is_finite(y) and is_finite(z)


## Produit scalaire self · other. Échec si un opérande est non fini ou si un produit
## ou la somme déborde.
func dot(other: Vec3d) -> OpResult:
	var operand_error: OpResult = _check_finite_pair(other, "produit scalaire")
	if operand_error != null:
		return operand_error
	var px: float = x * other.x
	var py: float = y * other.y
	var pz: float = z * other.z
	if not (is_finite(px) and is_finite(py) and is_finite(pz)):
		return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "produit scalaire : produit composante débordant")
	var partial: float = px + py
	if not is_finite(partial):
		return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "produit scalaire : somme débordante")
	var total: float = partial + pz
	if not is_finite(total):
		return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "produit scalaire : somme débordante")
	return OpResult.ok(total)


## Norme euclidienne mise à l'échelle. Retourne OpResult dont la valeur est un float >= 0.
## Le vecteur nul donne 0.0 (norme définie, pas une direction). NUMERIC_OVERFLOW
## si le résultat calculé m·√s n'est pas fini (voir la frontière dans l'en-tête).
func norm() -> OpResult:
	if not has_finite_components():
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "norme : composante non finie")
	var scale: float = _max_abs()
	if scale == 0.0:
		return OpResult.ok(0.0)
	var ratio: Vec3d = _ratios(scale)
	var root: float = sqrt(ratio.x * ratio.x + ratio.y * ratio.y + ratio.z * ratio.z)
	var length: float = scale * root
	if not is_finite(length):
		return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "norme : résultat non représentable en float64")
	return OpResult.ok(length)


## Distance euclidienne entre self et other. Échec si une différence de composante
## déborde (distance non représentable) ou si la norme réelle ne l'est pas.
func distance_to(other: Vec3d) -> OpResult:
	var operand_error: OpResult = _check_finite_pair(other, "distance")
	if operand_error != null:
		return operand_error
	var dx: float = x - other.x
	var dy: float = y - other.y
	var dz: float = z - other.z
	if not (is_finite(dx) and is_finite(dy) and is_finite(dz)):
		return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "distance : différence de composante débordante")
	return Vec3d.new(dx, dy, dz).norm()


## Vecteur unitaire de même direction, sans calcul de la norme réelle : v/|v| =
## r/√s avec r = v/m. Chaque composante du résultat est dans [-1, 1] : aucun
## débordement n'est possible pour un vecteur non nul fini, quelle que soit son
## amplitude (y compris subnormale). Le vecteur nul est refusé (INVALID_VALUE) ;
## aucune direction de remplacement n'est fournie.
func normalized() -> OpResult:
	if not has_finite_components():
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "normalisation : composante non finie")
	var scale: float = _max_abs()
	if scale == 0.0:
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "normalisation : vecteur nul")
	var ratio: Vec3d = _ratios(scale)
	var root: float = sqrt(ratio.x * ratio.x + ratio.y * ratio.y + ratio.z * ratio.z)
	return OpResult.ok(Vec3d.new(ratio.x / root, ratio.y / root, ratio.z / root))


# Plus grande valeur absolue des composantes (0.0 si toutes nulles). Suppose les composantes finies.
func _max_abs() -> float:
	return maxf(maxf(absf(x), absf(y)), absf(z))


# Composantes divisées par scale (> 0). Chaque quotient est dans [-1, 1] puisque |composante| <= scale.
func _ratios(scale: float) -> Vec3d:
	return Vec3d.new(x / scale, y / scale, z / scale)


## Clamp composante par composante entre lo et hi (inclus). Échec si une entrée est
## non finie ou si lo > hi dans une composante.
func clamped(lo: Vec3d, hi: Vec3d) -> OpResult:
	if not has_finite_components():
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "clamp : composante non finie")
	var bounds_error: OpResult = _check_finite_pair(lo, "clamp : borne inférieure")
	if bounds_error != null:
		return bounds_error
	bounds_error = _check_finite_pair(hi, "clamp : borne supérieure")
	if bounds_error != null:
		return bounds_error
	if lo.x > hi.x or lo.y > hi.y or lo.z > hi.z:
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "clamp : bornes incohérentes (lo > hi)")
	return OpResult.ok(Vec3d.new(
		_clamp_component(x, lo.x, hi.x),
		_clamp_component(y, lo.y, hi.y),
		_clamp_component(z, lo.z, hi.z)))


# Retourne une erreur si self ou other n'a pas de composante finie, sinon null.
func _check_finite_pair(other: Vec3d, label: String) -> OpResult:
	if not has_finite_components():
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, label + " : opérande non fini")
	if not other.has_finite_components():
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, label + " : opérande non fini")
	return null


static func _clamp_component(value: float, low: float, high: float) -> float:
	if value < low:
		return low
	if value > high:
		return high
	return value
