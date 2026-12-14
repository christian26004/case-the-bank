extends LockedDoor

# Can be shot or punched open, like any door (see Door.take_damage)

func _holds_key(body: Node2D) -> bool:
	return body.get("has_keycard") == true
