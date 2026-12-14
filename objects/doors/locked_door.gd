class_name LockedDoor
extends Door

var is_open: bool = false

# Opening is handled in _physics_process instead of on enter/exit, since the key
# can be taken out or put away while standing at the door
func _can_open(_body: Node2D) -> bool:
	return false

func _is_held_open() -> bool:
	return is_open

# Overridden to say whether the body is holding this door's key
func _holds_key(_body: Node2D) -> bool:
	return false

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if power_offline:
		return
	var key_held: bool = trigger.get_overlapping_bodies().any(_holds_key)
	if key_held != is_open:
		is_open = key_held
		if is_open:
			_on_unlocked()
		slide_to(open_pos if is_open else _get_rest_position())

# Runs as the key opens it
func _on_unlocked() -> void:
	pass
