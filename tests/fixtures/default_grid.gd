# AIMERGENT M1 — Fixture grille 3D régulière (exemple)

class_name DefaultGrid

var world_min: Vector3 = Vector3.new(-100.0, 0.0, -100.0)
var world_max: Vector3 = Vector3.new(100.0, 50.0, 100.0)
var grid_origin: Vector3 = Vector3.new(world_min)   # convention M1
var cell_size: float = 10.0
var grid_dims: Vector3i = Vector3i.new(20, 10, 20)

func verify_bounds():
    assert(world_min.x < world_max.x, "world_min < world_max x")
    assert(world_min.y < world_max.y, "world_min < world_max y")
    assert(world_min.z < world_max.z, "world_min < world_max z")
    assert(grid_origin.x <= world_min.x, "grid_origin <= world_min x")
    assert(cell_size > 0, "cell_size > 0")
    assert(grid_dims.x >= 1, "grid_dims x >= 1")
