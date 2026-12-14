@tool
class_name FloorLayer
extends TileMapLayer

# Breaks up grass: every grass cell gets one of several looks, picked from its
# position so the same spot always looks the same.

const SOURCE := 1
const GRASS := Vector2i(0, 3)
const PLAIN_GRASS := [
	GRASS,
	Vector2i(0, 4), Vector2i(1, 4), Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4), Vector2i(5, 4),
	Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5),
]
const FLOWER_GRASS := [Vector2i(4, 5), Vector2i(5, 5)]
const FLOWER_CHANCE := 0.04

var update_queued: bool = false

static func is_grass(coords: Vector2i) -> bool:
	return coords in PLAIN_GRASS or coords in FLOWER_GRASS

func _ready() -> void:
	_vary_grass()

# Godot calls this whenever cells change, painting included.
func _update_cells(_coords: Array[Vector2i], _forced_cleanup: bool) -> void:
	if not update_queued:
		update_queued = true
		_vary_grass.call_deferred()

func _vary_grass() -> void:
	update_queued = false
	for cell in get_used_cells_by_id(SOURCE):
		var coords: Vector2i = get_cell_atlas_coords(cell)
		if not is_grass(coords):
			continue
		var piece: Vector2i = _grass_for(cell)
		if coords != piece:
			set_cell(cell, SOURCE, piece)

func _grass_for(cell: Vector2i) -> Vector2i:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell)
	if rng.randf() < FLOWER_CHANCE:
		return FLOWER_GRASS[rng.randi() % FLOWER_GRASS.size()]
	return PLAIN_GRASS[rng.randi() % PLAIN_GRASS.size()]
