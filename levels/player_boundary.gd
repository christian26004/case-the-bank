class_name PlayerBoundary
extends Node

# An invisible wall round the edge of the level that only the player bumps into.

const LAYER := 3
const THICKNESS := 60.0

func _ready() -> void:
	_build.call_deferred()

func _build() -> void:
	var level: Node = get_parent().get_parent()
	var bounds: Rect2 = LevelNavigation.level_bounds(level)
	if not bounds.has_area():
		return
	var body := StaticBody2D.new()
	body.name = "PlayerBoundary"
	body.collision_layer = 0
	body.collision_mask = 0
	body.set_collision_layer_value(LAYER, true)
	# One slab along each edge, just outside it
	var grown: Rect2 = bounds.grow(THICKNESS)
	for slab in [
		Rect2(grown.position, Vector2(grown.size.x, THICKNESS)),
		Rect2(Vector2(grown.position.x, bounds.end.y), Vector2(grown.size.x, THICKNESS)),
		Rect2(grown.position, Vector2(THICKNESS, grown.size.y)),
		Rect2(Vector2(bounds.end.x, grown.position.y), Vector2(THICKNESS, grown.size.y)),
	]:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = slab.size
		shape.shape = rect
		shape.position = slab.get_center()
		body.add_child(shape)
	level.add_child(body)
	body.global_transform = Transform2D.IDENTITY
