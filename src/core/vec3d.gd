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
#   - Norme (contrat A) : classification mathématiquement exacte, ||v|| > F.
#     Chemins : B0 au plus une composante non nulle (norme = m) ; B1 m <= 2^1023 ;
#     B2 m = F (overflow si une autre composante est non nulle) ; B3 2^1023 < m < F
#     avec décision flottante à marge 2^-46 et repli exact entier (comparaison de
#     Σ mᵢ²·2^(2eᵢ) à F², sans arrondi). Valeur : min(m·√s_f, F), jamais inférieure à m.
#     Hypothèse : IEEE 754 binary64, arrondi au plus proche, sans FMA supposée.
#   - Normalisation : r = v/m, unitaire = r/√s, sans calcul de la norme réelle.
#   - Pas de garantie d'arrondi correct de la norme ni de la normalisation.
#   - Distance : classification exacte de Σ(a_i − b_i)² > F² (chemin flottant à
#     marge 2^-46 puis repli entier). Valeur : max(m·√s, nextUp(m)) ≥ max|D_i|.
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


## Norme euclidienne, contrat A : NUMERIC_OVERFLOW si et seulement si ||v|| > F
## (F = plus grand float64 fini), décidé mathématiquement et non par l'arrondi.
## Sinon la valeur retournée est finie, >= max|composante|, > 0 si v n'est pas nul.
## Aucun arrondi correct n'est garanti. Le vecteur nul donne exactement 0.0.
func norm() -> OpResult:
	if not has_finite_components():
		return OpResult.error(OpResult.ErrorCategory.INVALID_VALUE, "norme : composante non finie")
	var m: float = _max_abs()
	if m == 0.0:
		return OpResult.ok(0.0)
	# B0 : au plus une composante non nulle, norme exacte = m (m <= F, donc valide).
	if _nonzero_count() <= 1:
		return OpResult.ok(m)
	# B2 : m = F et une autre composante non nulle : ||v||² > F² exactement.
	if m == _max_float():
		return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "norme : ||v|| > float64 max")
	# B1 : m <= 2^1023 => ||v|| <= sqrt(3)·2^1023 < F.
	if m <= pow(2.0, 1023.0):
		return OpResult.ok(_scaled_norm(m))
	# B3 : 2^1023 < m < F. Décision flottante à marge, repli exact si indécidable.
	var decision: int = _fast_decision(m)
	if decision == 1:
		return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "norme : ||v|| > float64 max (chemin rapide)")
	if decision == 2 and _exact_exceeds_max_squared(x, y, z):
		return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "norme : ||v|| > float64 max (repli exact)")
	return OpResult.ok(_scaled_norm(m))


## Distance euclidienne, contrat exact : NUMERIC_OVERFLOW si et seulement si la distance
## mathématique exacte dépasse F. Sinon la valeur est finie, <= F, > 0 si la distance
## exacte est non nulle, et >= la plus grande |différence exacte| (voir _distance_value).
## Les différences sont classées exactement, y compris quand leur soustraction arrondie
## tombe sur F (voir _distance_fast_decision et _exact_distance_exceeds_max).
func distance_to(other: Vec3d) -> OpResult:
	var operand_error: OpResult = _check_finite_pair(other, "distance")
	if operand_error != null:
		return operand_error
	var dx: float = x - other.x
	var dy: float = y - other.y
	var dz: float = z - other.z
	if not (is_finite(dx) and is_finite(dy) and is_finite(dz)):
		return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "distance : différence de composante débordante")
	var m: float = maxf(maxf(absf(dx), absf(dy)), absf(dz))
	if m == 0.0:
		return OpResult.ok(0.0)
	if m > pow(2.0, 1023.0):
		var decision: int = _distance_fast_decision(dx, dy, dz, m)
		if decision == 1:
			return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "distance : distance > float64 max (chemin rapide)")
		if decision == 2 and _exact_distance_exceeds_max(x, y, z, other.x, other.y, other.z):
			return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "distance : distance > float64 max (repli exact)")
	return OpResult.ok(_distance_value(dx, dy, dz, m))


# Valeur d'une distance valide, m = max |dx_i| > 0. Pour m < F : max(m·√s, nextUp(m)) avec
# s = Σ(dx_i/m)² ∈ [1, 3], borné par F. nextUp(m) >= toute |différence exacte| (preuve : la
# différence arrondie vaut au plus m + ulp(m)/2 < nextUp(m) ; les autres composantes sont < m),
# d'où la propriété >= max|D_i| sans calcul d'erreur. Pour m = F, toute valeur valide est F.
static func _distance_value(dx: float, dy: float, dz: float, m: float) -> float:
	if m == _max_float():
		return m
	var rx: float = dx / m
	var ry: float = dy / m
	var rz: float = dz / m
	var s: float = rx * rx + ry * ry + rz * rz
	return minf(maxf(m * sqrt(s), _next_up(m)), _max_float())


# Décision du chemin rapide de distance_to pour 2^1023 < m < F : 1 = overflow sûr,
# 0 = valide sûr, 2 = indécidable (repli exact). Même forme que _fast_decision, mais sur les
# différences arrondies dx_i, dont l'erreur par rapport à D_i est incluse dans le budget :
# |s_f − s_D| <= 37u (12u·s_D, s_D <= 3,001), |t_f − ρ²| <= 13u, arrondi de d <= 4u ;
# total <= 57u < 128u = 2^-46 (marge retenue).
static func _distance_fast_decision(dx: float, dy: float, dz: float, m: float) -> int:
	var rho: float = _max_float() / m
	var rx: float = dx / m
	var ry: float = dy / m
	var rz: float = dz / m
	var s_f: float = rx * rx + ry * ry + rz * rz
	var d: float = s_f - rho * rho
	var margin: float = pow(2.0, -46.0)
	if d > margin:
		return 1
	if d < -margin:
		return 0
	return 2


# Repli exact : true si Σ(a_i − b_i)² > F², en arithmétique entière.
# Chaque différence exacte est écrite N = D·2^1074 (entier) ; N² = D²·2^2148, comparé à
# F²·2^2148 = _bn_square_shifted(_F_MANT, _F_EXP).
static func _exact_distance_exceeds_max(ax: float, ay: float, az: float, bx: float, by: float, bz: float) -> bool:
	var n0: Array[int] = _bn_scaled_abs_difference(ax, bx)
	var n1: Array[int] = _bn_scaled_abs_difference(ay, by)
	var n2: Array[int] = _bn_scaled_abs_difference(az, bz)
	var total: Array[int] = _bn_add(_bn_add(_bn_mul(n0, n0), _bn_mul(n1, n1)), _bn_mul(n2, n2))
	return _bn_cmp(total, _bn_square_shifted(_F_MANT, _F_EXP)) > 0


# |a − b|·2^1074 en entier exact, a et b finis. a et −b de même signe : magnitudes ajoutées ;
# signes opposés : soustraction du plus grand moins le plus petit. Exposants : e >= −1074,
# donc le décalage e + 1074 est positif ou nul.
static func _bn_scaled_abs_difference(a: float, b: float) -> Array[int]:
	var pa: Array = _decompose(absf(a))
	var pb: Array = _decompose(absf(b))
	var xa: Array[int] = _bn_shl(_bn_from_int(pa[0]), pa[1] + 1074)
	var xb: Array[int] = _bn_shl(_bn_from_int(pb[0]), pb[1] + 1074)
	var same_sign: bool = (a >= 0.0) == (-b >= 0.0)
	if same_sign:
		return _bn_add(xa, xb)
	if _bn_cmp(xa, xb) >= 0:
		return _bn_sub(xa, xb)
	return _bn_sub(xb, xa)


# Plus petit float64 strictement supérieur à v, pour 0 <= v < F. Pour v >= 0 les bits IEEE
# croissent avec la valeur : nextUp = bits + 1. Tampon local à l'appel : aucun état partagé
# mutable, donc appels concurrents sans risque (pas de static var écrite pendant le calcul).
static func _next_up(v: float) -> float:
	var buf: PackedByteArray = PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])
	buf.encode_double(0, v)
	buf.encode_s64(0, buf.decode_s64(0) + 1)
	return buf.decode_double(0)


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


# --- Norme : helpers du contrat A -------------------------------------------------

const _LIMB_BITS: int = 24
const _LIMB_MASK: int = 16777215  # 2^24 - 1
const _EXP_OFFSET: int = 2148     # 2 · 1074 : décale toutes les puissances en positif
const _F_MANT: int = 9007199254740991  # 2^53 - 1 : F = _F_MANT · 2^_F_EXP
const _F_EXP: int = 971


# Plus grand float64 fini : (2 - 2^-52) · 2^1023.
static func _max_float() -> float:
	return (2.0 - pow(2.0, -52.0)) * pow(2.0, 1023.0)


func _nonzero_count() -> int:
	var count: int = 0
	if x != 0.0:
		count += 1
	if y != 0.0:
		count += 1
	if z != 0.0:
		count += 1
	return count


# Norme mise à l'échelle : m·√s, avec s = Σ(v/m)² ∈ [1, 3]. Borné par F.
# Valeur >= m (s >= 1 car le terme du maximum vaut exactement 1). Pas de garantie d'arrondi correct.
func _scaled_norm(m: float) -> float:
	var r: Vec3d = _ratios(m)
	var s: float = r.x * r.x + r.y * r.y + r.z * r.z
	return minf(m * sqrt(s), _max_float())


# Décision du chemin rapide pour 2^1023 < m < F : 1 = overflow sûr, 0 = valide sûr, 2 = indécidable.
# d = s_f - fl(fl(F/m)²) ; marge 2^-46 >= borne d'erreur (|s_f - s| <= 12u·s <= 37u, |t - ρ²| <= 13u).
# Pour norm(), les différences sont exactes : seules les erreurs de division et de somme interviennent.
# La marge ne change pas le résultat : une marge plus grande ne fait que déclencher davantage de repli.
func _fast_decision(m: float) -> int:
	var rho: float = _max_float() / m
	var r: Vec3d = _ratios(m)
	var s_f: float = r.x * r.x + r.y * r.y + r.z * r.z
	var d: float = s_f - rho * rho
	var margin: float = pow(2.0, -46.0)
	if d > margin:
		return 1
	if d < -margin:
		return 0
	return 2


# Classification exacte : true si x² + y² + z² > F² (arithmétique entière, aucun arrondi).
static func _exact_exceeds_max_squared(px: float, py: float, pz: float) -> bool:
	var total: Array[int] = _bn_from_int(0)
	for c in [px, py, pz]:
		var parts: Array = _decompose(absf(c))
		total = _bn_add(total, _bn_square_shifted(parts[0], parts[1]))
	return _bn_cmp(total, _bn_square_shifted(_F_MANT, _F_EXP)) > 0


# x >= 0 fini = mant · 2^e exactement (bits IEEE 754). Subnormales : e = -1074.
static func _decompose(x: float) -> Array:
	var buf: PackedByteArray = PackedByteArray()
	buf.resize(8)
	buf.encode_double(0, x)
	var bits: int = buf.decode_u64(0)
	var biased: int = (bits >> 52) & 0x7FF
	var frac: int = bits & ((1 << 52) - 1)
	if biased == 0:
		return [frac, -1074]
	return [frac | (1 << 52), biased - 1075]


# (mant · 2^e)² · 2^_EXP_OFFSET, exact.
static func _bn_square_shifted(mant: int, e: int) -> Array[int]:
	var b: Array[int] = _bn_from_int(mant)
	return _bn_shl(_bn_mul(b, b), 2 * e + _EXP_OFFSET)


# Entier non négatif en limbes de 24 bits (petit-boutiste).
static func _bn_from_int(v: int) -> Array[int]:
	var r: Array[int] = []
	var w: int = v
	while w > 0:
		r.append(w & _LIMB_MASK)
		w = w >> _LIMB_BITS
	if r.is_empty():
		r.append(0)
	return r


static func _bn_mul(a: Array[int], b: Array[int]) -> Array[int]:
	var acc: Array[int] = []
	acc.resize(a.size() + b.size())
	for k in range(acc.size()):
		acc[k] = 0
	for i in range(a.size()):
		for j in range(b.size()):
			acc[i + j] += a[i] * b[j]
	for k in range(acc.size() - 1):
		acc[k + 1] += acc[k] >> _LIMB_BITS
		acc[k] = acc[k] & _LIMB_MASK
	return acc


static func _bn_shl(a: Array[int], bits: int) -> Array[int]:
	var q: int = bits / _LIMB_BITS
	var r: int = bits % _LIMB_BITS
	var out: Array[int] = []
	for _i in range(q):
		out.append(0)
	var carry: int = 0
	for limb in a:
		var v: int = (limb << r) + carry
		out.append(v & _LIMB_MASK)
		carry = v >> _LIMB_BITS
	while carry > 0:
		out.append(carry & _LIMB_MASK)
		carry = carry >> _LIMB_BITS
	return out


static func _bn_add(a: Array[int], b: Array[int]) -> Array[int]:
	var n: int = maxi(a.size(), b.size())
	var out: Array[int] = []
	var carry: int = 0
	for k in range(n):
		var v: int = carry
		if k < a.size():
			v += a[k]
		if k < b.size():
			v += b[k]
		out.append(v & _LIMB_MASK)
		carry = v >> _LIMB_BITS
	if carry > 0:
		out.append(carry)
	return out


# a − b pour a >= b (limbes de 24 bits, petit-boutiste). Précondition : a >= b (assertée par
# l'emprunt final nul). Résultat normalisé : au moins un limbe, pas de limbes de tête nuls.
static func _bn_sub(a: Array[int], b: Array[int]) -> Array[int]:
	var out: Array[int] = []
	var borrow: int = 0
	for k in range(a.size()):
		var v: int = a[k] - borrow
		if k < b.size():
			v -= b[k]
		if v < 0:
			v += 1 << _LIMB_BITS
			borrow = 1
		else:
			borrow = 0
		out.append(v)
	assert(borrow == 0, "_bn_sub : a < b")
	while out.size() > 1 and out[out.size() - 1] == 0:
		out.pop_back()
	return out


# Retourne -1, 0 ou 1 selon a < b, a = b, a > b.
static func _bn_cmp(a: Array[int], b: Array[int]) -> int:
	var na: int = a.size()
	while na > 1 and a[na - 1] == 0:
		na -= 1
	var nb: int = b.size()
	while nb > 1 and b[nb - 1] == 0:
		nb -= 1
	if na != nb:
		return 1 if na > nb else -1
	for k in range(na - 1, -1, -1):
		if a[k] != b[k]:
			return 1 if a[k] > b[k] else -1
	return 0
