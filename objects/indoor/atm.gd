extends StaticBody2D

const CASH := preload("res://objects/cash.tscn")

@export var max_health: int = 60
@export var cash_drop: int = 2000
@export var damaged_color: Color = Color(1.0, 0.2, 0.2, 1.0)

var current_health: int

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	current_health = max_health

func take_damage(amount: int) -> void:
	current_health = clampi(current_health - amount, 0, max_health)

	var damage_ratio: float = 1.0 - (float(current_health) / float(max_health))
	sprite.modulate = Color.WHITE.lerp(damaged_color, damage_ratio)

	if current_health <= 0:
		_break_open()

func _break_open() -> void:
	var cash: Node2D = CASH.instantiate()
	cash.amount = cash_drop
	cash.position = position
	get_parent().add_child.call_deferred(cash)
	queue_free()
