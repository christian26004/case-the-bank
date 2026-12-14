extends InteractZone

@export var amount: int = 10000

func _ready() -> void:
	super._ready()
	add_to_group("money_bag")

func _interact(player: Node2D) -> void:
	player.add_money(amount)
	queue_free()
