extends GameCharacter

@export var random_look: bool = true

func _ready() -> void:
	super._ready()
	add_to_group("npc")
	if random_look:
		apply_look(Appearance.build_look(Appearance.random_selection()))
