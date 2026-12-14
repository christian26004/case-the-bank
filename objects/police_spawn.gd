@tool
class_name PoliceSpawn
extends Marker2D

# Somewhere police and SWAT can turn up.

const OUT_OF_BOUNDS := 300.0
const OK_COLOR := Color(1, 1, 1)
const INSIDE_COLOR := Color(1.0, 0.65, 0.2)
const TOO_FAR_COLOR := Color(1.0, 0.3, 0.3)
const FONT_SIZE := 12
const LABEL_GAP := 12.0
const AREA_FILL := Color(0.25, 0.45, 0.95, 0.15)
const AREA_EDGE := Color(0.4, 0.6, 1.0)

@export var radius: float = 40.0:
	set(value):
		radius = maxf(value, 0.0)
		queue_redraw()
@export var show_in_game: bool = false

var label: String = "POLICE"
var label_color: Color = OK_COLOR

@onready var badge: Sprite2D = $Badge

func _enter_tree() -> void:
	add_to_group("police_spawn")

func _ready() -> void:
	if not Engine.is_editor_hint():
		visible = show_in_game

# Rechecked every frame in the editor, so the colour follows it as it's dragged
func _process(_delta: float) -> void:
	if not Engine.is_editor_hint() and not show_in_game:
		return
	var placement: Array = _placement()
	if placement[0] != label:
		label = placement[0]
		label_color = placement[1]
		badge.modulate = label_color
		queue_redraw()

func random_point() -> Vector2:
	return global_position + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * radius

func _draw() -> void:
	var fine: bool = label_color == OK_COLOR
	var edge: Color = AREA_EDGE if fine else label_color
	draw_circle(Vector2.ZERO, radius, AREA_FILL if fine else Color(label_color, AREA_FILL.a))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, edge, 1.5)
	var font: Font = PixelFont.FONT
	var width: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var at := Vector2(-width / 2, maxf(radius, 12.0) + LABEL_GAP)
	draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 3, Color.BLACK)
	draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, label_color)

# [label, colour] for where it is relative to the level
func _placement() -> Array:
	var level: Rect2 = _level_rect()
	if not level.has_area():
		return ["POLICE", OK_COLOR]
	if level.has_point(global_position):
		return ["INSIDE MAP", INSIDE_COLOR]
	if not level.grow(OUT_OF_BOUNDS).has_point(global_position):
		return ["TOO FAR", TOO_FAR_COLOR]
	return ["POLICE", OK_COLOR]

# Everything the level's tile layers cover, worked out here rather than with
# LevelNavigation.level_bounds, since that script doesn't run in the editor
func _level_rect() -> Rect2:
	var level: Node = owner if owner else get_parent()
	var bounds := Rect2()
	if level == null:
		return bounds
	for layer: TileMapLayer in level.find_children("*", "TileMapLayer", true, false):
		var used: Rect2i = layer.get_used_rect()
		if not used.has_area() or layer.tile_set == null:
			continue
		var half_tile: Vector2 = Vector2(layer.tile_set.tile_size) / 2
		var top_left: Vector2 = layer.to_global(layer.map_to_local(used.position) - half_tile)
		var bottom_right: Vector2 = layer.to_global(layer.map_to_local(used.end) - half_tile)
		var rect := Rect2(top_left, bottom_right - top_left)
		bounds = rect if not bounds.has_area() else bounds.merge(rect)
	return bounds
