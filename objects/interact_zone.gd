class_name InteractZone
extends Area2D

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _can_interact(_player: Node2D) -> bool:
	return true

func _interact(_player: Node2D) -> void:
	pass

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and _can_interact(body):
		_interact(body)
