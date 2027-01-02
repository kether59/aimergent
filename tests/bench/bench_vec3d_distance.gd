# AIMERGENT M1 — Benchmark de Vec3d.distance_to() (Godot 4.8, headless).
# Hors CI : n'est pas enregistré dans tests/test_runner.gd ni exécuté par run_tests.ps1.
#
# Lancement (depuis la racine du dépôt) :
#   D:/godot/Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/bench/bench_vec3d_distance.gd
#
# Mesures : ns par appel, médiane / min / max sur REPS répétitions après un échauffement.
# Jeux : distances ordinaires ; chemin rapide proche de la frontière (M > 2^1023, décision 0 ou 1) ;
# repli exact (décision 2). "ancien" = distance_to de origin/main (soustraction arrondie puis norm()),
# reproduit ici pour comparaison. Les entrées sont pré-générées (graine fixe) hors chronométrage.
extends SceneTree

const N_PER_REP: int = 200000
const N_EXACT: int = 2000  # le repli entier est bien plus coûteux : moins d'appels par répétition
const REPS: int = 7
const SEED: int = 42
const PAIRS: int = 4096


func _init() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	var f_max: float = Vec3d._max_float()

	var ordinary: Array = _pairs_ordinary(rng, PAIRS)
	var frontier: Array = _pairs_frontier(rng, f_max, PAIRS)
	var exact: Array = _pairs_exact(rng, f_max, PAIRS)
	print("jeux : ordinaire=%d frontière=%d repli=%d ; appels/répétition : %d (chemin rapide), %d (repli) ; %d répétitions + 1 échauffement"
		% [ordinary.size(), frontier.size(), exact.size(), N_PER_REP, N_EXACT, REPS])

	_report("ordinaire, nouveau", ordinary, false, N_PER_REP)
	_report("ordinaire, ancien", ordinary, true, N_PER_REP)
	_report("frontière (chemin rapide), nouveau", frontier, false, N_PER_REP)
	_report("repli exact, nouveau", exact, false, N_EXACT)
	quit(0)


# --- Jeux de données (graine fixe, pré-générés) -------------------------------

func _pairs_ordinary(rng: RandomNumberGenerator, count: int) -> Array:
	var out: Array = []
	for _i in range(count):
		var a: Vec3d = Vec3d.new(_uniform(rng, -1000.0, 1000.0), _uniform(rng, -1000.0, 1000.0), _uniform(rng, -1000.0, 1000.0))
		var b: Vec3d = Vec3d.new(_uniform(rng, -1000.0, 1000.0), _uniform(rng, -1000.0, 1000.0), _uniform(rng, -1000.0, 1000.0))
		out.append([a, b])
	return out


# Paires dont M = max|dx_i| > 2^1023 et dont la décision rapide est 0 ou 1 (pas de repli).
func _pairs_frontier(rng: RandomNumberGenerator, f_max: float, count: int) -> Array:
	var out: Array = []
	var tries: int = 0
	while out.size() < count and tries < count * 200:
		tries += 1
		var a: Vec3d = Vec3d.new(_signed(rng, f_max * 0.5, f_max * 0.999), _signed(rng, f_max * 0.5, f_max * 0.999), _signed(rng, 0.0, f_max * 0.999))
		var b: Vec3d = Vec3d.new(_signed(rng, 0.0, f_max * 0.5), _signed(rng, 0.0, f_max * 0.5), _signed(rng, 0.0, f_max * 0.5))
		var dx: float = a.x - b.x
		var dy: float = a.y - b.y
		var dz: float = a.z - b.z
		var m: float = maxf(maxf(absf(dx), absf(dy)), absf(dz))
		if not (m > pow(2.0, 1023.0) and is_finite(dx) and is_finite(dy) and is_finite(dz)):
			continue
		if Vec3d._distance_fast_decision(dx, dy, dz, m) != 2:
			out.append([a, b])
	return out


# Paires à décision 2 : dx = F (arrondi de F + v, v < 2^970), donc repli exact.
func _pairs_exact(rng: RandomNumberGenerator, f_max: float, count: int) -> Array:
	var out: Array = []
	for _i in range(count):
		var v: float = _uniform(rng, 0.0, 1.0) * pow(2.0, rng.randi_range(960, 969))
		var a: Vec3d = Vec3d.new(f_max, 0.0, 0.0)
		var b: Vec3d = Vec3d.new(-v, 0.0, 0.0)
		if Vec3d._distance_fast_decision(a.x - b.x, 0.0, 0.0, f_max) == 2:
			out.append([a, b])
	return out


# randf_range calcule en float32 (débordement pour ~1e308) : tirage en double à la main.
func _uniform(rng: RandomNumberGenerator, low: float, high: float) -> float:
	return low + rng.randf() * (high - low)


func _signed(rng: RandomNumberGenerator, low: float, high: float) -> float:
	var s: float = -1.0 if rng.randf() < 0.5 else 1.0
	return s * _uniform(rng, low, high)


# --- Chronométrage ----------------------------------------------------------

func _report(label: String, pairs: Array, old_impl: bool, n: int) -> void:
	var times: Array = []
	var checksum: float = 0.0
	var overflows: int = 0
	var mem_before: float = Performance.get_monitor(Performance.MEMORY_STATIC)
	for rep in range(REPS + 1):
		var t0: int = Time.get_ticks_usec()
		for i in range(n):
			var p: Array = pairs[i % pairs.size()]
			var r: OpResult = _old_distance(p[0], p[1]) if old_impl else p[0].distance_to(p[1])
			if r.is_error():
				overflows += 1
			else:
				checksum += r.get_value() * 1.0e-300  # contrôle : évite le débordement du cumul
		var elapsed_us: int = Time.get_ticks_usec() - t0
		if rep > 0:
			times.append(float(elapsed_us) * 1000.0 / float(n))
	var mem_after: float = Performance.get_monitor(Performance.MEMORY_STATIC)
	times.sort()
	var median: float = times[times.size() / 2]
	print("%s : médiane %.1f ns/appel | min %.1f | max %.1f | dispersion %.1f %% | débordements/répétition %d | contrôle %s | mémoire statique Δ %d o (indicatif)"
		% [label, median, times[0], times[times.size() - 1],
		100.0 * (times[times.size() - 1] - times[0]) / median, overflows / (REPS + 1), str(checksum / (REPS + 1)),
		int(mem_after - mem_before)])


# --- Ancien distance_to (origin/main), pour comparaison du chemin ordinaire ---

func _old_distance(a: Vec3d, b: Vec3d) -> OpResult:
	var dx: float = a.x - b.x
	var dy: float = a.y - b.y
	var dz: float = a.z - b.z
	if not (is_finite(dx) and is_finite(dy) and is_finite(dz)):
		return OpResult.error(OpResult.ErrorCategory.NUMERIC_OVERFLOW, "distance : différence de composante débordante")
	return Vec3d.new(dx, dy, dz).norm()
