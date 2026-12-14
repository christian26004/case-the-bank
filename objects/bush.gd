class_name Bush
extends Area2D

# Somewhere for the player to hide from guards (see Player.is_hidden).

const HIDING_ALPHA := 0.6

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision: CollisionShape2D = $Collision

func _ready() -> void:
	add_to_group("bush")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if not body is GameCharacter:
		return
	body.bushes_in += 1
	Sound.play_at(self, body.global_position, Sound.BUSH_RUSTLE, -6.0 if body is Player else -12.0, Sound.NEAR)
	if body is Player:
		sprite.modulate.a = HIDING_ALPHA

func _on_body_exited(body: Node2D) -> void:
	if not body is GameCharacter:
		return
	body.bushes_in -= 1
	if body is Player:
		sprite.modulate.a = 1.0

# How far into the bush body is: 0 just touching the edge, 1 at the middle
func cover(body: GameCharacter) -> float:
	var shape_radius: float = (collision.shape as CircleShape2D).radius
	var body_shape := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if body_shape == null or not "radius" in body_shape.shape:
		return 1.0
	var reach: float = shape_radius + body_shape.shape.radius
	return clampf(1.0 - body_shape.global_position.distance_to(collision.global_position) / reach, 0.0, 1.0)
