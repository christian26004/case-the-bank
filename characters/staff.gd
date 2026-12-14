class_name Staff
extends GameCharacter

@export var drop_scene: PackedScene
# Each kind of staff wears their uniform (a jacket from the customizer, in
# uniform_color) over a white shirt.
@export var uniform_jacket: String
@export var uniform_color: String
@export var uniform_hat: String
@export var uniform_hat_color: String

var has_dropped: bool = false

func _ready() -> void:
	super._ready()
	add_to_group("npc")
	var selection := Appearance.random_selection()
	selection["shirt_color"] = Appearance.find_choice("shirt_color", "White")
	selection["jacket"] = Appearance.find_choice("jacket", uniform_jacket)
	selection["jacket_color"] = Appearance.find_choice("jacket_color", uniform_color)
	if uniform_hat != "":
		selection["hair"] = Appearance.find_choice("hair", uniform_hat)
		selection["hair_color"] = Appearance.find_choice("hair_color", uniform_hat_color)
	apply_look(Appearance.build_look(selection))

# Drops what they carry (a keycard, the vault key) as they bolt, so it isn't
# lost off the map with them
func _start_fleeing() -> void:
	_drop_carried()

func _on_death() -> void:
	_drop_carried()
	super._on_death()

func _drop_carried() -> void:
	if has_dropped or drop_scene == null:
		return
	has_dropped = true
	drop_item(drop_scene.instantiate())
