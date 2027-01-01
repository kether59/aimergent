# AIMERGENT M1 — Tests unitaires de Organism (production : src/data/organism.gd)
# Convention : expose `run_test(t: TestHarness)` et `expected_assertions()`.
# Contrat : design 02 §3.3 (champs), D5 (pas de reserves_max), 01 §9.0 (Vec3d).
# Aucune valeur biologique par défaut n'est inventée : tous les champs sont
# fournis explicitement au constructeur. Aucune validation de position ou de
# direction n'est effectuée ici (composants de création, hors périmètre).

class_name TestOrganism
extends RefCounted

const EXPECTED_ASSERTIONS: int = 24


func expected_assertions() -> int:
	return EXPECTED_ASSERTIONS


func _make(p_id: int, p_alive: bool, p_cycles: int, p_pos: Vec3d, p_dir: Vec3d, p_dir_cycles: int, p_reserves: float, p_reactions: Array[int]) -> Organism:
	return Organism.new(p_id, p_alive, p_cycles, p_pos, p_dir, p_dir_cycles, p_reserves, p_reactions)


func run_test(t: TestHarness) -> void:
	var reactions: Array[int] = [4, 7]
	var org: Organism = _make(12, true, 3, Vec3d.new(1.0, 2.0, 3.0), Vec3d.new(0.0, 0.0, 1.0), 5, 42.5, reactions)

	# --- Création et champs ---
	t.eq(org.id, 12, "champs : identifiant conservé")
	t.eq(org.alive, true, "champs : état vivant")
	t.eq(org.cycles_lived, 3, "champs : compteur de cycles")
	t.eq(org.direction_cycles_remaining, 5, "champs : cycles restants de direction")
	t.eq(org.reserves, 42.5, "champs : réserves")

	# --- Position et direction : Vec3d, valeurs conservées ---
	t.ok(org.position is Vec3d, "position : type Vec3d")
	t.ok(org.direction is Vec3d, "direction : type Vec3d")
	t.eq(org.position.x + org.position.y + org.position.z, 6.0, "position : composantes conservées")
	t.eq(org.direction.z, 1.0, "direction : composante conservée")
	t.ok(typeof(org.position) == TYPE_OBJECT and typeof(org.direction) == TYPE_OBJECT, "position et direction : objets, pas des Vector3")

	# --- État vivant / mort ---
	var no_reactions: Array[int] = []
	var dead: Organism = _make(13, false, 9, Vec3d.new(0.0, 0.0, 0.0), Vec3d.new(1.0, 0.0, 0.0), 0, 0.0, no_reactions)
	t.eq(dead.alive, false, "état : organisme mort")
	t.eq(dead.cycles_lived, 9, "état : cycles du décès conservés")

	# --- Réactions : identifiants, collection typée, copie ---
	t.eq(org.reactions.size(), 2, "réactions : nombre d'identifiants")
	t.eq(org.reactions[0], 4, "réactions : premier identifiant")
	t.eq(org.reactions[1], 7, "réactions : second identifiant")
	t.ok(org.reactions.is_typed(), "réactions : Array[int] typé")

	# --- Absence de reserves_max (D5) et de Node ---
	var has_reserves_max: bool = false
	for prop in org.get_property_list():
		if prop["name"] == "reserves_max":
			has_reserves_max = true
	t.ok(not has_reserves_max, "D5 : aucun champ reserves_max")
	var as_object: Object = org
	t.ok(org is RefCounted, "données : RefCounted")
	t.ok(not (as_object is Node), "données : aucun Node Godot")

	# --- Indépendance : collections et positions copiées à la création ---
	var src_reactions: Array[int] = [1]
	var src_pos: Vec3d = Vec3d.new(5.0, 5.0, 5.0)
	var src_dir: Vec3d = Vec3d.new(0.0, 1.0, 0.0)
	var a: Organism = _make(20, true, 0, src_pos, src_dir, 1, 1.0, src_reactions)
	src_reactions.append(99)
	src_pos.x = -1.0
	src_dir.y = -1.0
	t.eq(a.reactions.size(), 1, "indépendance : liste source modifiée sans effet")
	t.eq(a.position.x, 5.0, "indépendance : position source modifiée sans effet")
	t.eq(a.direction.y, 1.0, "indépendance : direction source modifiée sans effet")

	var b: Organism = _make(21, true, 0, Vec3d.new(0.0, 0.0, 0.0), Vec3d.new(1.0, 0.0, 0.0), 1, 1.0, no_reactions)
	a.reactions.append(55)
	t.eq(b.reactions.size(), 0, "indépendance : instances distinctes (réactions)")
	t.ok(a.position != b.position and a.direction != b.direction, "indépendance : instances distinctes (Vec3d)")
