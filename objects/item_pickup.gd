class_name ItemPickup
extends InteractZone

@export var item: String = ""

# Rounds left in a dropped gun, so dropping it doesn't refill it. -1 means full.
var ammo: int = -1

# Set on dropped items, which land under the player.
var wait_for_exit: bool = false

func _ready() -> void:
	super._ready()
	body_exited.connect(_on_body_exited)

func _can_interact(player: Node2D) -> bool:
	return not wait_for_exit and player.has_inventory_space()

func _interact(player: Node2D) -> void:
	player.add_item(item, _get_icon(), scene_file_path, ammo)
	queue_free()

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		wait_for_exit = false

# The inventory slot shows the same sprite the item has on the ground
func _get_icon() -> Texture2D:
	for child in get_children():
		if child is Sprite2D:
			return child.texture
	return null
