extends StaticBody2D

@export var max_health: int = 120
@export var damaged_color: Color = Color(1.0, 0.2, 0.2, 1.0)

var current_health: int
var has_power: bool = true

@onready var sprite: Sprite2D = $Generator

func _ready() -> void:
	current_health = max_health

func take_damage(amount: int) -> void:
	if not has_power:
		return

	current_health = clampi(current_health - amount, 0, max_health)

	var damage_ratio: float = 1.0 - (float(current_health) / float(max_health))
	sprite.modulate = Color.WHITE.lerp(damaged_color, damage_ratio)

	if current_health <= 0:
		_cut_power()

func _cut_power() -> void:
	has_power = false
	sprite.frame = 1
	sprite.modulate = Color.WHITE

	var lights := get_node_or_null("../Lights")
	if lights:
		for light in lights.get_children():
			if light is PointLight2D:
				light.queue_free()

	var doors := get_node_or_null("../Doors")
	if doors:
		for door in doors.get_children():
			if door.has_method("on_power_cut"):
				door.on_power_cut()

	get_tree().call_group("security_camera", "on_power_cut")
