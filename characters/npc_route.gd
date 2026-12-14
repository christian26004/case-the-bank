@tool
class_name NpcRoute
extends Path2D

# The way a customer, staff member or guard walks round the level.

const LINE_WIDTH := 2.0
const STOP_RADIUS := 6.0
const ARROW_SIZE := 6.0
const FONT_SIZE := 12
const OUTLINE := Color(0, 0, 0, 0.8)
# Whose route it is, by the character's scene, and the colour it's drawn in
const COLORS := {
	"guard.tscn": Color(0.35, 0.5, 0.9),
	"manager.tscn": Color(0.3, 0.3, 0.33),
	"teller.tscn": Color(0.4, 0.75, 0.4),
}
const CUSTOMER_COLOR := Color(1.0, 0.85, 0.3)
const NEW_ROUTE := [Vector2.ZERO, Vector2(60, 0)]

func _ready() -> void:
	if not Engine.is_editor_hint():
		return
	if curve == null:
		curve = Curve2D.new()
		for point in NEW_ROUTE:
			curve.add_point(point)
	_stop_sharing_curve()
	curve.changed.connect(queue_redraw)

# The stops in world space, in order, leaving off a last stop drawn back on top
# of the first (that's just the way back round)
func stops() -> PackedVector2Array:
	var points := PackedVector2Array()
	if curve == null:
		return points
	for i in curve.point_count:
		points.append(to_global(curve.get_point_position(i)))
	if points.size() > 2 and points[-1].distance_to(points[0]) < 1.0:
		points.remove_at(points.size() - 1)
	return points

# Duplicating a character or a route shares the same stops between both, so
# moving one would move the other.
func _stop_sharing_curve() -> void:
	var scene: Node = get_tree().edited_scene_root if is_inside_tree() else null
	if scene == null:
		return
	for other in scene.find_children("*", "NpcRoute", true, false):
		if other != self and other.curve == curve:
			curve = curve.duplicate()
			return

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()

func _draw() -> void:
	if not Engine.is_editor_hint() or curve == null:
		return
	var color: Color = COLORS.get(get_parent().scene_file_path.get_file(), CUSTOMER_COLOR)
	var points := PackedVector2Array()
	for i in curve.point_count:
		points.append(curve.get_point_position(i))
	var looped: bool = points.size() > 2 and points[-1].distance_to(points[0]) < 1.0
	if looped:
		points.remove_at(points.size() - 1)
	for i in points.size() - 1:
		_draw_leg(points[i], points[i + 1], color, false)
	if points.size() > 1:
		_draw_leg(points[-1], points[0], color, true)
	var font: Font = PixelFont.FONT
	for i in points.size():
		draw_circle(points[i], STOP_RADIUS + 1.0, OUTLINE)
		draw_circle(points[i], STOP_RADIUS, color)
		var label: String = str(i + 1)
		var size: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
		var at: Vector2 = points[i] + Vector2(-size.x / 2, size.y / 3)
		draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 3, OUTLINE)
		draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color.WHITE)

# A line from one stop to the next with an arrow halfway along
func _draw_leg(from: Vector2, to: Vector2, color: Color, dashed: bool) -> void:
	if from.distance_to(to) < 1.0:
		return
	if dashed:
		draw_dashed_line(from, to, OUTLINE, LINE_WIDTH + 2.0, 6.0)
		draw_dashed_line(from, to, color, LINE_WIDTH, 6.0)
	else:
		draw_line(from, to, OUTLINE, LINE_WIDTH + 2.0)
		draw_line(from, to, color, LINE_WIDTH)
	var direction: Vector2 = from.direction_to(to)
	var tip: Vector2 = from.lerp(to, 0.5) + direction * ARROW_SIZE / 2
	var arrow := PackedVector2Array([
		tip,
		tip - direction * ARROW_SIZE + direction.orthogonal() * ARROW_SIZE * 0.6,
		tip - direction * ARROW_SIZE - direction.orthogonal() * ARROW_SIZE * 0.6,
	])
	draw_colored_polygon(arrow, OUTLINE if dashed else color)
