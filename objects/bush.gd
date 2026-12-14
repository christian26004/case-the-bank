class_name Bush
extends Area2D

# Somewhere for the player to hide from guards (see Player.is_hidden).

const HIDING_ALPHA := 0.6

@onready var sprite: Sprite2D = $Sprite2D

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
