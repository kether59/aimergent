# AIMERGENT M1 — Volume aquatique et grille spatiale (02 §3.5, 01 §9.1).
#
# Nommée AquaticEnvironment et non Environment : « Environment » est une classe
# native de Godot 4 et ne peut pas servir de class_name.
#
# Cette classe porte la géometrie et les cellules. Elle ne contient aucune règle :
# la validation et l'indexation sont dans EnvironmentGrid.

class_name AquaticEnvironment
extends RefCounted

var world_min: Vector3 = Vector3.ZERO
var world_max: Vector3 = Vector3.ZERO
var grid_origin: Vector3 = Vector3.ZERO
var cell_size: float = 0.0
var grid_dims: Vector3i = Vector3i.ZERO
# Index = cell_id (02 §5.5). Vide tant que la grille n'est pas initialisée.
var cells: Array[Cell] = []
