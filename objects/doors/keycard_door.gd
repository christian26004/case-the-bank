class_name KeycardDoor
extends LockedDoor

# Can be shot or punched open, like any door (see Door.take_damage). Security
# (guards and police) don't need a keycard, and find their way through (see
# LevelNavigation.join_security).

func _holds_key(body: Node2D) -> bool:
	return body.is_in_group("security") or body.get("has_keycard") == true
