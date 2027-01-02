# AIMERGENT M1 — Organisme unicellulaire, donnée d'état (design 02 §3.3).
#
# Donnée biologique pure : aucun Node Godot, aucune logique de métabolisme,
# de déplacement, de reproduction ou de mortalité.
#
# Choix (décision D5) : pas de champ `reserves_max`. La capacité de stockage
# est `SimulationConfig.reserves_max`, source normative unique (non implémentée).
#
# Les réactions sont des identifiants (int) référencés dans la configuration,
# pas des copies de MetabolicReaction.
#
# Aucune valeur par défaut biologique : le constructeur exige toutes les valeurs.
# Il ne valide pas la position ni la direction (composants de création, hors
# périmètre) ; il copie position, direction et réactions pour garantir
# l'indépendance de l'instance vis-à-vis des objets fournis.

class_name Organism
extends RefCounted

## Identifiant unique, stable pour la durée de vie.
var id: int
## État : vivant ou mort.
var alive: bool
## Nombre de cycles biologiques vécus (incluant le cycle du décès).
var cycles_lived: int
## Position dans le volume aquatique (m), float64.
var position: Vec3d
## Direction actuelle du mouvement (float64, unitaire selon le contrat de création).
var direction: Vec3d
## Cycles restants avant renouvellement de direction.
var direction_cycles_remaining: int
## Réserves énergétiques courantes (UE).
var reserves: float
## Identifiants des réactions que l'organisme peut exécuter (résolus via la configuration).
var reactions: Array[int]


func _init(
		p_id: int,
		p_alive: bool,
		p_cycles_lived: int,
		p_position: Vec3d,
		p_direction: Vec3d,
		p_direction_cycles_remaining: int,
		p_reserves: float,
		p_reactions: Array[int]) -> void:
	id = p_id
	alive = p_alive
	cycles_lived = p_cycles_lived
	position = Vec3d.new(p_position.x, p_position.y, p_position.z)
	direction = Vec3d.new(p_direction.x, p_direction.y, p_direction.z)
	direction_cycles_remaining = p_direction_cycles_remaining
	reserves = p_reserves
	reactions = p_reactions.duplicate()
