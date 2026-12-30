# AIMERGENT M1 — Cellule de l'environnement (02 §3.4).
#
# Stock comptable d'une cellule : {substance_id: quantité en UQS}.
# Absence de clé = 0 UQS. Clé présente à 0 = stock nul.
# Seul EnvironmentGrid écrit dans ce dictionnaire (03 §2.C).

class_name Cell
extends RefCounted

var cell_id: int = 0
var substances: Dictionary[int, float] = {}


func _init(p_cell_id: int = 0) -> void:
	cell_id = p_cell_id
