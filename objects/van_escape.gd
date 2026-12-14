extends Area2D

func _ready() -> void:
	add_to_group("escape_point")

# Polled so reaching the target while already at the van still counts
func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body.is_in_group("player") and body.has_reached_target():
			body.escape()
