@tool
extends TileMapLayer

# Bolts fences to brick walls.

const BRICK_SOURCE := 1
const FENCE_SOURCE := 2
const SIDES := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

# Fence pieces by what's on each side, N E S W: f = fence, w = wall, n = nothing
const PLAIN := {
	"nfnf": Vector2i(0, 0),
	"nfff": Vector2i(1, 0),
	"nnff": Vector2i(2, 0),
	"nffn": Vector2i(3, 0),
	"fnfn": Vector2i(0, 1),
	"ffnn": Vector2i(1, 1),
	"ffnf": Vector2i(2, 1),
	"fnnf": Vector2i(3, 1),
	"nnnn": Vector2i(0, 2),
	"ffff": Vector2i(1, 2),
	"fnff": Vector2i(2, 2),
	"fffn": Vector2i(3, 2),
	"nnnf": Vector2i(0, 3),
	"nfnn": Vector2i(1, 3),
	"fnnn": Vector2i(2, 3),
	"nnfn": Vector2i(3, 3),
}
const MOUNTED := {
	"nnfw": Vector2i(0, 4),
	"nnwf": Vector2i(1, 4),
	"nfnw": Vector2i(2, 4),
	"nffw": Vector2i(3, 4),
	"nfwn": Vector2i(4, 4),
	"nfwf": Vector2i(5, 4),
	"nfww": Vector2i(6, 4),
	"nwnf": Vector2i(7, 4),
	"nwfn": Vector2i(0, 5),
	"nwff": Vector2i(1, 5),
	"nwfw": Vector2i(2, 5),
	"nwwf": Vector2i(3, 5),
	"fnnw": Vector2i(4, 5),
	"fnfw": Vector2i(5, 5),
	"fnwn": Vector2i(6, 5),
	"fnwf": Vector2i(7, 5),
	"fnww": Vector2i(0, 6),
	"ffnw": Vector2i(1, 6),
	"fffw": Vector2i(2, 6),
	"ffwn": Vector2i(3, 6),
	"ffwf": Vector2i(4, 6),
	"ffww": Vector2i(5, 6),
	"fwnn": Vector2i(6, 6),
	"fwnf": Vector2i(7, 6),
	"fwnw": Vector2i(0, 7),
	"fwfn": Vector2i(1, 7),
	"fwff": Vector2i(2, 7),
	"fwfw": Vector2i(3, 7),
	"fwwn": Vector2i(4, 7),
	"fwwf": Vector2i(5, 7),
	"fwww": Vector2i(6, 7),
	"wnnf": Vector2i(7, 7),
	"wnfn": Vector2i(0, 8),
	"wnff": Vector2i(1, 8),
	"wnfw": Vector2i(2, 8),
	"wnwf": Vector2i(3, 8),
	"wfnn": Vector2i(4, 8),
	"wfnf": Vector2i(5, 8),
	"wfnw": Vector2i(6, 8),
	"wffn": Vector2i(7, 8),
	"wfff": Vector2i(0, 9),
	"wffw": Vector2i(1, 9),
	"wfwn": Vector2i(2, 9),
	"wfwf": Vector2i(3, 9),
	"wfww": Vector2i(4, 9),
	"wwnf": Vector2i(5, 9),
	"wwfn": Vector2i(6, 9),
	"wwff": Vector2i(7, 9),
	"wwfw": Vector2i(0, 10),
	"wwwf": Vector2i(1, 10),
}

var update_queued: bool = false

func _ready() -> void:
	_update_fences()

# Godot calls this whenever cells change, painting included.
func _update_cells(_coords: Array[Vector2i], _forced_cleanup: bool) -> void:
	if not update_queued:
		update_queued = true
		_update_fences.call_deferred()

func _update_fences() -> void:
	update_queued = false
	for cell in get_used_cells_by_id(FENCE_SOURCE):
		var sides: Array[String] = []
		for side in SIDES:
			sides.append("f" if get_cell_source_id(cell + side) == FENCE_SOURCE else "n")
		for i in SIDES.size():
			var runs_into_wall: bool = sides[i] == "n" and sides[(i + 2) % 4] == "f"
			if runs_into_wall and get_cell_source_id(cell + SIDES[i]) == BRICK_SOURCE:
				sides[i] = "w"
		var code: String = "".join(sides)
		var piece: Vector2i = MOUNTED[code] if "w" in sides else PLAIN[code]
		if get_cell_atlas_coords(cell) != piece:
			set_cell(cell, FENCE_SOURCE, piece)
