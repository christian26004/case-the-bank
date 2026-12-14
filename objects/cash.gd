extends InteractZone

@export var amount: int = 100

func _interact(player: Node2D) -> void:
	player.add_money(amount)
	queue_free()
