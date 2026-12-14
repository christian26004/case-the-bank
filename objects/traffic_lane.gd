@tool
class_name TrafficLane
extends Marker2D

# One lane of traffic.

const CAR_HALF_WIDTH := 21.0
const EDITOR_COLOR := Color(1.0, 0.8, 0.2, 0.35)
const ARROW_SPACING := 96.0
const ARROW_SIZE := 10.0
const NEW_END_OFFSET := Vector2(400, 0)

func _enter_tree() -> void:
	if Engine.is_editor_hint():
		_add_marker_if_missing("Start", Vector2.ZERO)
		_add_marker_if_missing("End", NEW_END_OFFSET)

func _add_marker_if_missing(marker_name: String, at: Vector2) -> void:
	if has_node(marker_name):
		return
	var marker := Marker2D.new()
	marker.name = marker_name
	marker.position = at
	marker.gizmo_extents = 16.0
	add_child(marker)
	marker.owner = get_tree().edited_scene_root

# Where the lane starts, relative to the lane.
func _start_offset() -> Vector2:
	return $Start.position if has_node("Start") else Vector2.ZERO

func start_point() -> Vector2:
	return to_global(_start_offset())

func end_point() -> Vector2:
	return $End.global_position

func heading() -> Vector2:
	return start_point().direction_to(end_point())

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()

func _draw() -> void:
	if not Engine.is_editor_hint() or not has_node("End"):
		return
	var from: Vector2 = _start_offset()
	var to_end: Vector2 = $End.position - from
	var length: float = to_end.length()
	if length < 1.0:
		return
	var dir: Vector2 = to_end / length
	draw_line(from, from + to_end, EDITOR_COLOR, CAR_HALF_WIDTH * 2)
	var arrow_color := Color(EDITOR_COLOR, 0.9)
	var along: float = ARROW_SPACING / 2
	while along < length:
		var tip: Vector2 = from + dir * (along + ARROW_SIZE / 2)
		var back: Vector2 = from + dir * (along - ARROW_SIZE / 2)
		draw_line(back + dir.orthogonal() * ARROW_SIZE / 2, tip, arrow_color, 2.0)
		draw_line(back - dir.orthogonal() * ARROW_SIZE / 2, tip, arrow_color, 2.0)
		along += ARROW_SPACING
