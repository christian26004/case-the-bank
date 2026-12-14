@tool
class_name RestrictedZone
extends Polygon2D

# Somewhere the player isn't allowed: the back offices, the vault.

const COLOR := Color(1.0, 0.85, 0.3)
const HIGH_SECURITY_COLOR := Color(1.0, 0.25, 0.2)
const FILL_ALPHA := 0.12
const GAME_COLOR := Color(1.0, 0.15, 0.1)
const GAME_FILL_ALPHA := 0.15
const HIGH_SECURITY_FILL_ALPHA := 0.25
const FLOOR_Z := -1
const FONT_SIZE := 12

@export var high_security: bool = false:
	set(value):
		high_security = value
		_update_color()

func _ready() -> void:
	z_index = FLOOR_Z
	_update_color()
	if Engine.is_editor_hint():
		return
	var area := Area2D.new()
	area.monitorable = false
	var shape := CollisionPolygon2D.new()
	shape.polygon = polygon
	area.add_child(shape)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)

# The fill, which the Polygon2D draws itself
func _update_color() -> void:
	if Engine.is_editor_hint():
		color = Color(HIGH_SECURITY_COLOR if high_security else COLOR, FILL_ALPHA)
	else:
		color = Color(GAME_COLOR, HIGH_SECURITY_FILL_ALPHA if high_security else GAME_FILL_ALPHA)
	queue_redraw()

# Stars for being seen in here
func stars() -> int:
	return Wanted.HIGH_SECURITY if high_security else Wanted.TRESPASSING

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		body.enter_zone(self)

func _on_body_exited(body: Node2D) -> void:
	if body is Player:
		body.leave_zone(self)

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()

# The outline and label over the fill
func _draw() -> void:
	if polygon.size() < 3:
		return
	var line_color: Color = Color(color, 1.0)
	var label: String = "HIGH SECURITY" if high_security else "RESTRICTED"
	var font: Font = PixelFont.FONT
	draw_polyline(polygon + PackedVector2Array([polygon[0]]), line_color, 2.0)
	var corner := Rect2(polygon[0], Vector2.ZERO)
	for point in polygon:
		corner = corner.expand(point)
	var at: Vector2 = corner.position + Vector2(4, FONT_SIZE + 2)
	draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 3, Color(0, 0, 0, 0.8))
	draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, line_color)
