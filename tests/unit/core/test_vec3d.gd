# AIMERGENT M1 — Tests unitaires de Vec3d (production : src/core/vec3d.gd)
# Convention : expose `run_test(t: TestHarness)` et `expected_assertions()`.
# Contrat : design 01 §9.0 (float64, produit scalaire, norme, distance,
# normalisation, clamp composante par composante, finitude).
# Aucune tolérance géométrique : les valeurs sont comparées exactement.

class_name TestVec3d
extends RefCounted

const SOURCE_PATH: String = "res://src/core/vec3d.gd"

const EXPECTED_ASSERTIONS: int = 587


func expected_assertions() -> int:
	return EXPECTED_ASSERTIONS


func run_test(t: TestHarness) -> void:
	_test_construction(t)
	_test_finitude(t)
	_test_dot(t)
	_test_norm(t)
	_test_distance(t)
	_test_normalized(t)
	_test_clamped(t)
	_test_integrity(t)


# --- Helpers -----------------------------------------------------------------

func _check_float(t: TestHarness, r: OpResult, expected: float, label: String) -> void:
	t.eq(r.get_status(), OpResult.OpStatus.OK, label + " : statut OK")
	t.eq(r.get_value(), expected, label + " : valeur")


func _check_vec(t: TestHarness, r: OpResult, ex: float, ey: float, ez: float, label: String) -> void:
	t.eq(r.get_status(), OpResult.OpStatus.OK, label + " : statut OK")
	var got: Vec3d = r.get_value() as Vec3d
	t.ok(got != null, label + " : valeur de type Vec3d")
	t.eq(got.x if got != null else NAN, ex, label + " : x")
	t.eq(got.y if got != null else NAN, ey, label + " : y")
	t.eq(got.z if got != null else NAN, ez, label + " : z")


func _check_error(t: TestHarness, r: OpResult, category: int, label: String) -> void:
	t.ok(r.is_error(), label + " : statut ERROR")
	t.eq(r.get_error_category(), category, label + " : catégorie")
	t.ok(r.get_value() == null, label + " : aucune valeur exploitable")


# Norme valide : statut OK, valeur finie, m <= valeur <= F, valeur > 0 (pas de correction d'arrondi exigée).
func _check_vec_norm_bounds(t: TestHarness, v: Vec3d, f_max: float, m_min: float, label: String) -> void:
	var r: OpResult = v.norm()
	t.eq(r.get_status(), OpResult.OpStatus.OK, label + " : statut OK")
	var val: float = NAN
	if r.get_value() != null:
		val = r.get_value()
	t.ok(is_finite(val), label + " : valeur finie")
	t.ok(val >= m_min, label + " : valeur >= m")
	t.ok(val <= f_max, label + " : valeur <= F")
	t.ok(val > 0.0, label + " : valeur > 0")


# --- Construction ------------------------------------------------------------

func _test_construction(t: TestHarness) -> void:
	var v: Vec3d = Vec3d.new(1.5, -2.25, 0.0)
	t.eq(v.x, 1.5, "construction : x conservé")
	t.eq(v.y, -2.25, "construction : y conservé")
	t.eq(v.z, 0.0, "construction : z conservé")

	var z: Vec3d = Vec3d.new(0.0, 0.0, 0.0)
	t.eq(z.x + z.y + z.z, 0.0, "construction : vecteur nul")

	# Le constructeur ne corrige pas les valeurs : la validation est une opération.
	var raw: Vec3d = Vec3d.new(NAN, INF, -INF)
	t.ok(is_nan(raw.x), "construction : NaN conservé, non corrigé")
	t.ok(raw.y == INF and raw.z == -INF, "construction : ±Inf conservés, non corrigés")


# --- Finitude ----------------------------------------------------------------

func _test_finitude(t: TestHarness) -> void:
	t.ok(Vec3d.new(1.0, 2.0, 3.0).has_finite_components(), "finitude : valeurs normales")
	t.ok(Vec3d.new(-0.0, 0.0, -5.0).has_finite_components(), "finitude : zéros et négatifs")
	t.ok(not Vec3d.new(NAN, 0.0, 0.0).has_finite_components(), "finitude : NaN rejeté")
	t.ok(not Vec3d.new(0.0, INF, 0.0).has_finite_components(), "finitude : +Inf rejeté")
	t.ok(not Vec3d.new(0.0, 0.0, -INF).has_finite_components(), "finitude : -Inf rejeté")


# --- Produit scalaire --------------------------------------------------------

func _test_dot(t: TestHarness) -> void:
	_check_float(t, Vec3d.new(1.0, 2.0, 3.0).dot(Vec3d.new(4.0, 5.0, 6.0)), 32.0, "dot : exemple exact")
	_check_float(t, Vec3d.new(-1.0, 0.0, 2.0).dot(Vec3d.new(3.0, 7.0, -0.5)), -4.0, "dot : signes mixtes")
	_check_float(t, Vec3d.new(0.0, 0.0, 0.0).dot(Vec3d.new(9.0, -9.0, 9.0)), 0.0, "dot : vecteur nul")

	var a: Vec3d = Vec3d.new(1.1, 2.2, 3.3)
	var b: Vec3d = Vec3d.new(4.4, 5.5, 6.6)
	t.eq(a.dot(b).get_value(), b.dot(a).get_value(), "dot : symétrie exacte")

	# Débordement d'un produit intermédiaire.
	_check_error(t, Vec3d.new(1.0e200, 0.0, 0.0).dot(Vec3d.new(1.0e200, 0.0, 0.0)),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "dot : produit débordant")
	# Débordement de la somme, alors que chaque produit reste fini.
	_check_error(t, Vec3d.new(1.7e308, 1.7e308, 0.0).dot(Vec3d.new(1.0, 1.0, 0.0)),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "dot : somme débordante")
	# Opérande non fini.
	_check_error(t, Vec3d.new(NAN, 0.0, 0.0).dot(Vec3d.new(1.0, 0.0, 0.0)),
		OpResult.ErrorCategory.INVALID_VALUE, "dot : NaN en entrée")
	# LIMITATION CONNUE de dot() (produit naïf, non modifié) : les produits débordent
	# alors que la somme exacte (0) est représentable. Ce cas est refusé ; il n'est pas
	# présenté comme une robustesse de dot().
	_check_error(t, Vec3d.new(1.0e308, 1.0e308, 0.0).dot(Vec3d.new(10.0, -10.0, 0.0)),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "dot : limitation connue, produits débordants (somme exacte 0)")


# --- Norme -------------------------------------------------------------------

func _test_norm(t: TestHarness) -> void:
	_check_float(t, Vec3d.new(3.0, 4.0, 0.0).norm(), 5.0, "norm : triplet 3-4-0")
	_check_float(t, Vec3d.new(1.0, 2.0, 2.0).norm(), 3.0, "norm : triplet 1-2-2")
	_check_float(t, Vec3d.new(0.0, 0.0, 0.0).norm(), 0.0, "norm : vecteur nul")
	_check_error(t, Vec3d.new(0.0, INF, 0.0).norm(),
		OpResult.ErrorCategory.INVALID_VALUE, "norm : Inf en entrée")
	# Grande amplitude : somme des carrés naïve débordante, norme représentable.
	_check_float(t, Vec3d.new(3.0 * pow(2.0, 1000.0), 4.0 * pow(2.0, 1000.0), 0.0).norm(),
		5.0 * pow(2.0, 1000.0), "norm : grande amplitude 3-4 (2^1000)")
	_check_float(t, Vec3d.new(1.0e200, 1.0e200, 1.0e200).norm(),
		1.0e200 * sqrt(3.0), "norm : carrés naïfs débordants, norme finie")
	_check_float(t, Vec3d.new(1.7e308, 0.0, 0.0).norm(), 1.7e308, "norm : composante maximale seule")
	# Petite amplitude : carrés naïfs sous-débordants, norme représentable.
	_check_float(t, Vec3d.new(1.0e-200, 1.0e-200, 0.0).norm(),
		1.0e-200 * sqrt(2.0), "norm : petite amplitude (carrés nuls en naïf)")
	_check_float(t, Vec3d.new(3.0 * pow(2.0, -1074.0), 4.0 * pow(2.0, -1074.0), 0.0).norm(),
		5.0 * pow(2.0, -1074.0), "norm : subnormales exactes 3-4")
	_check_float(t, Vec3d.new(pow(2.0, -1074.0), 0.0, 0.0).norm(),
		pow(2.0, -1074.0), "norm : plus petite subnormale seule")
	# Résultat réellement non représentable : 1,7e308 · √2 > float64 max.
	_check_error(t, Vec3d.new(1.7e308, 1.7e308, 0.0).norm(),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "norm : résultat réel débordant")

	# Frontière float64 max : F = (2 - 2^-52) · 2^1023 est exact.
	var f_max: float = (2.0 - pow(2.0, -52.0)) * pow(2.0, 1023.0)
	_check_float(t, Vec3d.new(f_max, 0.0, 0.0).norm(), f_max, "norm : float64 max seul")
	# Contrat A : ||v|| > F est un overflow, même si l'arrondi donnerait F.
	_check_error(t, Vec3d.new(f_max, pow(2.0, -1074.0), 0.0).norm(),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "norm : max + subnormale, overflow (contrat A)")
	_check_error(t, Vec3d.new(f_max, pow(2.0, -27.0) * f_max, 0.0).norm(),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "norm : max + 2^-27·max, overflow (contrat A)")
	_check_error(t, Vec3d.new(f_max, pow(2.0, -26.0) * f_max, 0.0).norm(),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "norm : max + 2^-26·max, overflow (contrat A)")
	_check_error(t, Vec3d.new(f_max, 0.0, pow(2.0, -1074.0)).norm(),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "norm : max + subnormale en z, overflow")
	_check_error(t, Vec3d.new(f_max, f_max, 0.0).norm(),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "norm : max + max, débordement réel")
	# B0 : au plus une composante non nulle, norme exacte = m.
	var f_below: float = f_max - pow(2.0, 971.0)
	_check_float(t, Vec3d.new(f_below, 0.0, 0.0).norm(), f_below, "norm B0 : max - ulp seul")
	_check_float(t, Vec3d.new(pow(2.0, -1074.0), 0.0, 0.0).norm(), pow(2.0, -1074.0), "norm B0 : subnormale seule")
	# B3 en repli exact : max - ulp avec composante secondaire sous la frontière (valide) ou au-dessus (overflow).
	_check_vec_norm_bounds(t, Vec3d.new(f_below, pow(2.0, 997.0), 0.0), f_max, f_below, "norm B3 : max-ulp, 2^997 (valide exact)")
	_check_error(t, Vec3d.new(f_below, pow(2.0, 998.0), 0.0).norm(),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "norm B3 : max-ulp, 2^998 (overflow exact)")
	_check_error(t, Vec3d.new(f_below, pow(2.0, 999.0), 0.0).norm(),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "norm B3 : max-ulp, 2^999 (overflow exact)")
	_check_vec_norm_bounds(t, Vec3d.new(f_below, pow(2.0, -1074.0), 0.0), f_max, f_below, "norm B3 : max-ulp, subnormale (valide)")
	# B3 : les trois issues de la décision rapide, vérifiées directement.
	# Chemin rapide « overflow sûr » (décision 1) : ||v||² ≈ 2·m², très au-dessus de F².
	t.eq(Vec3d.new(1.7e308, 1.7e308, 0.0)._fast_decision(1.7e308), 1, "norm B3 : décision rapide overflow")
	# Chemin rapide « valide sûr » (décision 0) : ||v||² ≈ m²(1 + 3,4e-5), sous F² avec marge.
	var v_fast_valid: Vec3d = Vec3d.new(1.7e308, 1.0e307, 0.0)
	t.eq(v_fast_valid._fast_decision(1.7e308), 0, "norm B3 : décision rapide valide")
	_check_vec_norm_bounds(t, v_fast_valid, f_max, 1.7e308, "norm B3 : chemin rapide valide (1.7e308, 1e307, 0)")
	# Repli exact (décision 2) : écart à F² inférieur à la marge, arbitrage en arithmétique entière.
	t.eq(Vec3d.new(f_below, pow(2.0, 997.0), 0.0)._fast_decision(f_below), 2, "norm B3 : décision indécidable, repli exact")
	# B1 : amplitudes très différentes, valeur >= m, finie, > 0.
	_check_vec_norm_bounds(t, Vec3d.new(1.0e-300, 1.0e300, 1.0e-5), f_max, 1.0e300, "norm B1 : amplitudes très différentes")
	_check_vec_norm_bounds(t, Vec3d.new(pow(2.0, -1074.0), pow(2.0, -1074.0), pow(2.0, -1074.0)), f_max, pow(2.0, -1074.0), "norm B1 : trois subnormales proches de zéro")


# --- Distance ----------------------------------------------------------------

func _test_distance(t: TestHarness) -> void:
	var a: Vec3d = Vec3d.new(1.0, 2.0, 3.0)
	var b: Vec3d = Vec3d.new(4.0, 6.0, 3.0)
	_check_float(t, a.distance_to(b), 5.0, "distance : triplet 3-4-0")
	_check_float(t, a.distance_to(a), 0.0, "distance : point identique")
	t.eq(a.distance_to(b).get_value(), b.distance_to(a).get_value(), "distance : symétrie exacte")
	# Distance représentable dont la somme naïve des carrés déborde.
	_check_float(t, Vec3d.new(1.0e308, 1.0e308, 0.0).distance_to(Vec3d.new(0.0, 0.0, 0.0)),
		1.0e308 * sqrt(2.0), "distance : carrés naïfs débordants, distance finie")
	# Différences grandes, distance représentable (1,5e308 ; carré naïf débordant).
	# Différence arrondie M = 1,5e308 ; s = 1 ; valeur = nextUp(M) (>= distance exacte arrondie).
	_check_float(t, Vec3d.new(1.0e308, 0.0, 0.0).distance_to(Vec3d.new(-5.0e307, 0.0, 0.0)),
		Vec3d._next_up(1.0e308 + 5.0e307), "distance : grandes différences, distance finie")
	# Distance très petite : carrés naïfs sous-débordants.
	_check_float(t, Vec3d.new(3.0 * pow(2.0, -600.0), 4.0 * pow(2.0, -600.0), 0.0).distance_to(Vec3d.new(0.0, 0.0, 0.0)),
		5.0 * pow(2.0, -600.0), "distance : très petite amplitude")
	# Différence débordante : distance réellement non représentable.
	_check_error(t, Vec3d.new(1.7e308, 0.0, 0.0).distance_to(Vec3d.new(-1.7e308, 0.0, 0.0)),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "distance : différence débordante (distance non représentable)")
	_check_error(t, Vec3d.new(1.7e308, 1.7e308, 0.0).distance_to(Vec3d.new(0.0, 0.0, 0.0)),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "distance : norme réelle débordante")
	# Frontière : distance float64 max exacte ; excès sous 1/2 ulp arrondi à max.
	var f_max: float = (2.0 - pow(2.0, -52.0)) * pow(2.0, 1023.0)
	_check_float(t, Vec3d.new(f_max, 0.0, 0.0).distance_to(Vec3d.new(0.0, 0.0, 0.0)), f_max,
		"distance : float64 max exacte")
	# Distance exacte F + 2^-1074 > F : la soustraction arrondie tombe sur F, mais la classification exacte déborde.
	_check_error(t, Vec3d.new(f_max, 0.0, 0.0).distance_to(Vec3d.new(-pow(2.0, -1074.0), 0.0, 0.0)),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "distance : max + subnormale, débordement exact (arrondi à max)")
	_check_error(t, Vec3d.new(-pow(2.0, -1074.0), 0.0, 0.0).distance_to(Vec3d.new(f_max, 0.0, 0.0)),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "distance : symétrie, débordement exact (arrondi à max)")
	# Différence qui déborde à partir d'opérandes finis : distance non représentable.
	_check_error(t, Vec3d.new(f_max, 0.0, 0.0).distance_to(Vec3d.new(-f_max, 0.0, 0.0)),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "distance : différence max - (-max) débordante")
	_test_distance_exact(t, f_max)
	_test_next_up(t)
	_test_distance_oracle(t, f_max)
	_check_error(t, Vec3d.new(NAN, 0.0, 0.0).distance_to(a),
		OpResult.ErrorCategory.INVALID_VALUE, "distance : NaN en entrée")


# Oracle exact externe : tests/fixtures/vec3d_distance_oracle.tsv (généré par le script Python
# voisin, arithmétique rationnelle). Deux assertions par ligne : classification ; valeur.
const ORACLE_PATH: String = "res://tests/fixtures/vec3d_distance_oracle.tsv"
const ORACLE_ROWS: int = 150


func _test_distance_oracle(t: TestHarness, f_max: float) -> void:
	var rows: int = 0
	var lines: PackedStringArray = FileAccess.get_file_as_string(ORACLE_PATH).split("\n")
	for line in lines:
		if line == "" or line.begins_with("#"):
			continue
		var c: PackedStringArray = line.split("\t")
		var a: Vec3d = Vec3d.new(_bits_to_float(c[0]), _bits_to_float(c[1]), _bits_to_float(c[2]))
		var b: Vec3d = Vec3d.new(_bits_to_float(c[3]), _bits_to_float(c[4]), _bits_to_float(c[5]))
		var expect_overflow: bool = c[6] == "1"
		var r: OpResult = a.distance_to(b)
		var label: String = "oracle ligne " + str(rows + 1)
		var is_overflow: bool = r.is_error() and r.get_error_category() == OpResult.ErrorCategory.NUMERIC_OVERFLOW
		t.eq(is_overflow, expect_overflow, label + " : classification")
		if expect_overflow:
			t.ok(r.get_value() == null, label + " : aucune valeur pour un débordement")
		else:
			var min_value: float = _bits_to_float(c[7])
			var v: float = NAN
			if r.get_value() != null:
				v = r.get_value()
			t.ok(r.get_status() == OpResult.OpStatus.OK and is_finite(v) and v > 0.0 and v <= f_max and v >= min_value,
				label + " : valeur finie, > 0, <= F, >= max|D_i| exact")
		rows += 1
	t.eq(rows, ORACLE_ROWS, "oracle : nombre de lignes lues")


# Motif binaire int64 (décimal exact) vers float64, sans parsing décimal.
static func _bits_to_float(text: String) -> float:
	var buf: PackedByteArray = PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])
	buf.encode_s64(0, text.to_int())
	return buf.decode_double(0)


# _next_up : bornes de l'intervalle 0 <= v < F (zéro positif, sous-normaux, passage au normal,
# plus grand finie). Le tampon est local : les appels intercalés ne doivent rien modifier.
# Hors domaine : négatifs et -0.0 (jamais transmis par distance_to, m >= 0 par construction).
func _test_next_up(t: TestHarness) -> void:
	var tiny: float = pow(2.0, -1074.0)
	var min_normal: float = pow(2.0, -1022.0)
	var max_subnormal: float = min_normal - tiny
	var r1: float = Vec3d._next_up(1.0)
	t.eq(Vec3d._next_up(0.0), tiny, "next_up : zéro positif -> plus petit sous-normal")
	t.eq(Vec3d._next_up(tiny), pow(2.0, -1073.0), "next_up : sous-normal minimal")
	t.eq(Vec3d._next_up(max_subnormal), min_normal, "next_up : plus grand sous-normal -> plus petit normal")
	t.eq(Vec3d._next_up(min_normal), min_normal + tiny, "next_up : plus petit normal")
	t.eq(r1, 1.0 + pow(2.0, -52.0), "next_up : 1.0 -> 1 + 2^-52")
	t.eq(Vec3d._next_up(pow(2.0, 1023.0)), pow(2.0, 1023.0) + pow(2.0, 971.0), "next_up : 2^1023")
	t.ok(is_inf(Vec3d._next_up(1.7976931348623157e308)),
		"next_up : v = F (borne exclue du domaine) -> +inf")
	# Appel intercalé avec une autre entrée : résultat inchangé (pas d'état résiduel).
	Vec3d._next_up(2.0e300)
	t.eq(Vec3d._next_up(1.0), r1, "next_up : résultat indépendant des appels précédents")


# Distance : cas exacts (F, sous-normaux, signes, décisions) et arithmétique entière.
# Valeurs d'oracle vérifiées indépendamment par aritmétique rationnelle (Fraction).
func _test_distance_exact(t: TestHarness, f_max: float) -> void:
	var p969: float = pow(2.0, 969.0)
	var tiny: float = pow(2.0, -1074.0)

	# C1 : F + 2^969 arrondi à F (lone composante). Déborde en exact.
	_check_error(t, Vec3d.new(f_max, 0.0, 0.0).distance_to(Vec3d.new(-p969, 0.0, 0.0)),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "distance C1 : F + 2^969, débordement exact")
	_check_error(t, Vec3d.new(-p969, 0.0, 0.0).distance_to(Vec3d.new(f_max, 0.0, 0.0)),
		OpResult.ErrorCategory.NUMERIC_OVERFLOW, "distance C1 symétrique : débordement exact")
	# C3 : faux débordement corrigé. (F − 2^969, 2^-1074) a une norme < F ; valide, valeur = F.
	var c3: Vec3d = Vec3d.new(f_max, tiny, 0.0)
	var r_c3: OpResult = c3.distance_to(Vec3d.new(p969, 0.0, 0.0))
	_check_float(t, r_c3, f_max, "distance C3 : valide, valeur F (arrondi de F − 2^969)")
	_check_float(t, Vec3d.new(p969, 0.0, 0.0).distance_to(c3), f_max, "distance C3 symétrique : valide, valeur F")
	# Égalité exacte à F avec signes opposés : 0,5F − (−0,5F) = F exactement, valide.
	var half: float = f_max / 2.0
	_check_float(t, Vec3d.new(half, 0.0, 0.0).distance_to(Vec3d.new(-half, 0.0, 0.0)), f_max,
		"distance : égalité exacte à F, signes opposés")
	# Même signe, distance exacte F/2 < 2^1023 : valeur = nextUp(F/2).
	_check_float(t, Vec3d.new(f_max, 0.0, 0.0).distance_to(Vec3d.new(half, 0.0, 0.0)), Vec3d._next_up(half),
		"distance : F − F/2 (même signe), valeur nextUp")

	# nextUp : la différence exacte 1 + 2^-52 + 2^-60 dépasse M = 1 + 2^-52 ; valeur = nextUp(M) >= exact.
	var one_ulp: float = 1.0 + pow(2.0, -52.0)
	_check_float(t, Vec3d.new(one_ulp, 0.0, 0.0).distance_to(Vec3d.new(-pow(2.0, -60.0), 0.0, 0.0)),
		Vec3d._next_up(one_ulp), "distance : différence exacte > M, valeur nextUp(M)")

	# Sous-normaux : M = 2^-1074 ; valeur = nextUp(M) ; signes opposés : D = 2^-1073 exact.
	_check_float(t, Vec3d.new(tiny, 0.0, 0.0).distance_to(Vec3d.new(0.0, 0.0, 0.0)), Vec3d._next_up(tiny),
		"distance : sous-normale seule")
	_check_float(t, Vec3d.new(tiny, -tiny, 0.0).distance_to(Vec3d.new(0.0, 0.0, 0.0)), Vec3d._next_up(tiny),
		"distance : deux sous-normales de signes opposés")
	_check_float(t, Vec3d.new(tiny, 0.0, 0.0).distance_to(Vec3d.new(-tiny, 0.0, 0.0)), Vec3d._next_up(pow(2.0, -1073.0)),
		"distance : sous-normales, signes opposés, D = 2^-1073")
	_check_float(t, Vec3d.new(0.0, 0.0, 0.0).distance_to(Vec3d.new(0.0, 0.0, 0.0)), 0.0,
		"distance : nulle, valeur exacte 0")

	# Décisions : les trois issues du chemin rapide et la décision indécidable.
	t.eq(Vec3d._distance_fast_decision(1.7e308, 1.7e308, 0.0, 1.7e308), 1, "distance décision : overflow sûr")
	t.eq(Vec3d._distance_fast_decision(1.7e308, 1.0e307, 0.0, 1.7e308), 0, "distance décision : valide sûr")
	t.eq(Vec3d._distance_fast_decision(f_max, 0.0, 0.0, f_max), 2, "distance décision : repli exact (C1)")
	t.eq(Vec3d._distance_fast_decision(f_max, tiny, 0.0, f_max), 2, "distance décision : repli exact (C3)")
	# Chemin rapide valide : valeur finie dans [m, F].
	var r_fast: OpResult = Vec3d.new(1.7e308, 1.0e307, 0.0).distance_to(Vec3d.new(0.0, 0.0, 0.0))
	t.eq(r_fast.get_status(), OpResult.OpStatus.OK, "distance chemin rapide valide : statut OK")
	var v_fast: float = r_fast.get_value()
	t.ok(is_finite(v_fast) and v_fast >= 1.7e308 and v_fast <= f_max, "distance chemin rapide valide : finie, dans [m, F]")

	# Repli exact : classification de Σ(a_i − b_i)² > F².
	t.ok(Vec3d._exact_distance_exceeds_max(f_max, 0.0, 0.0, -p969, 0.0, 0.0), "repli exact : C1 déborde")
	t.ok(not Vec3d._exact_distance_exceeds_max(f_max, tiny, 0.0, p969, 0.0, 0.0), "repli exact : C3 valide")
	t.ok(not Vec3d._exact_distance_exceeds_max(f_max, 0.0, 0.0, 0.0, 0.0, 0.0), "repli exact : F exact valide")
	t.ok(Vec3d._exact_distance_exceeds_max(f_max, f_max, 0.0, 0.0, 0.0, 0.0), "repli exact : F·√2 déborde")

	# Arithmétique entière : |a − b|·2^1074 pour les quatre combinaisons de signes.
	var two_units: Array[int] = Vec3d._bn_shl([2], 1074)
	t.eq(Vec3d._bn_cmp(Vec3d._bn_scaled_abs_difference(1.0, 3.0), two_units), 0, "bn : |1 − 3| même signe, soustraction")
	t.eq(Vec3d._bn_cmp(Vec3d._bn_scaled_abs_difference(3.0, 1.0), two_units), 0, "bn : |3 − 1| soustraction inverse")
	t.eq(Vec3d._bn_cmp(Vec3d._bn_scaled_abs_difference(1.0, -1.0), two_units), 0, "bn : |1 − (−1)| signes opposés, addition")
	t.eq(Vec3d._bn_cmp(Vec3d._bn_scaled_abs_difference(-1.0, -3.0), two_units), 0, "bn : |−1 − (−3)| soustraction")
	t.eq(Vec3d._bn_cmp(Vec3d._bn_scaled_abs_difference(2.0, 2.0), [0]), 0, "bn : a = b, différence nulle")

	# _bn_sub : résultat exact, emprunts sur plusieurs limbes, égalité, normalisation.
	t.eq(Vec3d._bn_cmp(Vec3d._bn_sub([7], [3]), [4]), 0, "bn_sub : 7 − 3 = 4")
	t.eq(Vec3d._bn_cmp(Vec3d._bn_sub([0, 1], [1]), [16777215]), 0, "bn_sub : emprunt sur un limbe (2^24 − 1)")
	t.eq(Vec3d._bn_cmp(Vec3d._bn_sub([0, 0, 1], [1]), [16777215, 16777215]), 0, "bn_sub : emprunt sur deux limbes (2^48 − 1)")
	t.eq(Vec3d._bn_cmp(Vec3d._bn_sub([0, 0, 1], [0, 1]), [0, 16777215]), 0, "bn_sub : emprunt en chaîne (2^48 − 2^24)")
	t.eq(Vec3d._bn_sub([5, 3], [5, 3]).size(), 1, "bn_sub : égalité, résultat normalisé")
	t.eq(Vec3d._bn_sub([5, 3], [5, 3])[0], 0, "bn_sub : égalité, valeur nulle")
	t.eq(Vec3d._bn_sub([7, 0, 0], [3]).size(), 1, "bn_sub : limbes de tête nuls retirés")
	t.eq(Vec3d._bn_sub([7, 0, 0], [3])[0], 4, "bn_sub : normalisation, valeur 4")


# --- Normalisation -----------------------------------------------------------

func _test_normalized(t: TestHarness) -> void:
	_check_vec(t, Vec3d.new(3.0, 0.0, 0.0).normalized(), 1.0, 0.0, 0.0, "normalized : axe x")
	_check_vec(t, Vec3d.new(0.0, 0.0, 2.0).normalized(), 0.0, 0.0, 1.0, "normalized : axe z")
	_check_vec(t, Vec3d.new(1.0, 2.0, 2.0).normalized(), 1.0 / 3.0, 2.0 / 3.0, 2.0 / 3.0, "normalized : 1-2-2")

	# Vecteur nul : erreur explicite, jamais une direction de remplacement.
	_check_error(t, Vec3d.new(0.0, 0.0, 0.0).normalized(),
		OpResult.ErrorCategory.INVALID_VALUE, "normalized : vecteur nul")
	# Grande amplitude (carrés naïfs débordants) : normalisation exacte.
	_check_vec(t, Vec3d.new(1.0e200, 1.0e200, 1.0e200).normalized(),
		1.0 / sqrt(3.0), 1.0 / sqrt(3.0), 1.0 / sqrt(3.0), "normalized : grande amplitude égale")
	_check_vec(t, Vec3d.new(1.7e308, 0.0, 0.0).normalized(), 1.0, 0.0, 0.0, "normalized : composante maximale")
	var f_max: float = (2.0 - pow(2.0, -52.0)) * pow(2.0, 1023.0)
	_check_vec(t, Vec3d.new(f_max, f_max, 0.0).normalized(), 1.0 / sqrt(2.0), 1.0 / sqrt(2.0), 0.0,
		"normalized : max et max (pas de débordement)")
	_check_vec(t, Vec3d.new(3.0 * pow(2.0, 1000.0), 4.0 * pow(2.0, 1000.0), 0.0).normalized(),
		0.6, 0.8, 0.0, "normalized : grande amplitude 3-4")
	# Petite amplitude (carrés naïfs sous-débordants) : normalisation exacte.
	_check_vec(t, Vec3d.new(pow(2.0, -1074.0), 0.0, 0.0).normalized(), 1.0, 0.0, 0.0, "normalized : plus petite subnormale")
	_check_vec(t, Vec3d.new(3.0 * pow(2.0, -600.0), 4.0 * pow(2.0, -600.0), 0.0).normalized(),
		0.6, 0.8, 0.0, "normalized : très petite amplitude 3-4")
	_check_vec(t, Vec3d.new(3.0 * pow(2.0, -1074.0), 4.0 * pow(2.0, -1074.0), 0.0).normalized(),
		0.6, 0.8, 0.0, "normalized : subnormales 3-4")
	_check_error(t, Vec3d.new(NAN, 0.0, 1.0).normalized(),
		OpResult.ErrorCategory.INVALID_VALUE, "normalized : NaN en entrée")

	# L'opérande n'est pas modifié.
	var src: Vec3d = Vec3d.new(3.0, 4.0, 0.0)
	var unit: OpResult = src.normalized()
	t.eq(src.x, 3.0, "normalized : opérande x inchangé")
	t.eq(src.y, 4.0, "normalized : opérande y inchangé")
	t.eq(src.z, 0.0, "normalized : opérande z inchangé")
	t.ok(unit.get_value() != src, "normalized : nouvelle instance retournée")


# --- Clamp -------------------------------------------------------------------

func _test_clamped(t: TestHarness) -> void:
	var lo: Vec3d = Vec3d.new(0.0, 0.0, 0.0)
	var hi: Vec3d = Vec3d.new(1.0, 1.0, 1.0)

	_check_vec(t, Vec3d.new(-1.0, 0.5, 2.0).clamped(lo, hi), 0.0, 0.5, 1.0, "clamped : bornes croisées")
	_check_vec(t, Vec3d.new(0.25, 0.5, 0.75).clamped(lo, hi), 0.25, 0.5, 0.75, "clamped : déjà dans les bornes")
	_check_vec(t, Vec3d.new(5.0, 5.0, 5.0).clamped(Vec3d.new(2.0, 2.0, 2.0), Vec3d.new(2.0, 2.0, 2.0)),
		2.0, 2.0, 2.0, "clamped : lo == hi")
	# Bornes incohérentes (lo > hi en x) : erreur, pas de correction.
	_check_error(t, Vec3d.new(0.5, 0.5, 0.5).clamped(Vec3d.new(2.0, 0.0, 0.0), hi),
		OpResult.ErrorCategory.INVALID_VALUE, "clamped : lo > hi")
	_check_error(t, Vec3d.new(0.5, 0.5, 0.5).clamped(Vec3d.new(NAN, 0.0, 0.0), hi),
		OpResult.ErrorCategory.INVALID_VALUE, "clamped : borne NaN")
	_check_error(t, Vec3d.new(NAN, 0.5, 0.5).clamped(lo, hi),
		OpResult.ErrorCategory.INVALID_VALUE, "clamped : valeur NaN")

	var v: Vec3d = Vec3d.new(-1.0, 0.5, 2.0)
	var out: OpResult = v.clamped(lo, hi)
	t.eq(v.x, -1.0, "clamped : opérande x inchangé")
	t.eq(lo.x + lo.y + lo.z, 0.0, "clamped : borne inférieure inchangée")
	t.eq(hi.x + hi.y + hi.z, 3.0, "clamped : borne supérieure inchangée")
	t.ok(out.get_value() != v, "clamped : nouvelle instance retournée")


# --- Intégrité ---------------------------------------------------------------

func _test_integrity(t: TestHarness) -> void:
	var text: String = FileAccess.get_file_as_string(SOURCE_PATH)
	t.ok(text != "", "intégrité : source lisible")
	t.ok(not text.contains("Vector3"), "intégrité : aucune dépendance à Vector3 dans Vec3d")
	t.ok(Vec3d.new(0.0, 0.0, 0.0) is RefCounted, "intégrité : RefCounted, pas un Node")
