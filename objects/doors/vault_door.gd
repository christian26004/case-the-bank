extends LockedDoor

# Opens and shuts silently
func _init() -> void:
	open_sound = null
	close_sound = null

# Only the player, holding the vault key: not even security can open it
func _holds_key(body: Node2D) -> bool:
	return body.is_in_group("player") and body.get("has_vault_key") == true

# Too thick to shoot or punch through
func _can_be_damaged() -> bool:
	return false

# The vault stays locked when the power goes out
func on_power_cut() -> void:
	pass
