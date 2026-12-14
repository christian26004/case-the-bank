extends Node

## Add a new customizer row by adding an entry to OPTIONS.
##   "style": every subfolder of "folder" becomes a choice. Each subfolder holds
##            front.png, back.png, left.png, right.png (30x30, same canvas as the head/body).
##   "color": tints the listed layers. Draw tintable art in white/light gray.
## "staff_only" names choices that random NPCs never get.
## "player_hidden" names choices the customizer skips, so the player can't wear them.
## "layers" are node paths inside character.tscn.

const SAVE_PATH := "user://appearance.cfg"
const DIRECTIONS := ["front", "back", "left", "right"]

const OPTIONS := [
	{
		"id": "hair",
		"label": "Hair Type",
		"type": "style",
		"folder": "res://assets/characters/hair/",
		"layers": ["Head/Hair"],
		"defaults": [{"name": "None"}],
		"staff_only": ["Swat Helmet"],
		"player_hidden": ["Swat Helmet"],
	},
	{
		"id": "hair_color",
		"label": "Hair Color",
		"type": "color",
		"layers": ["Head/Hair"],
		"colors": [
			{"name": "Black", "color": Color(0.25, 0.22, 0.22)},
			{"name": "Brown", "color": Color(0.55, 0.36, 0.22)},
			{"name": "Blonde", "color": Color(0.95, 0.82, 0.45)},
			{"name": "Red", "color": Color(0.8, 0.33, 0.18)},
			{"name": "Gray", "color": Color(0.75, 0.75, 0.78)},
		],
	},
	{
		"id": "skin_color",
		"label": "Skin Color",
		"type": "color",
		"layers": ["Head", "LeftHand", "RightHand"],
		"colors": [
			{"name": "Light", "color": Color(1, 1, 1)},
			{"name": "Tan", "color": Color(0.9, 0.78, 0.68)},
			{"name": "Brown", "color": Color(0.68, 0.5, 0.4)},
			{"name": "Dark", "color": Color(0.45, 0.32, 0.27)},
		],
	},
	{
		"id": "shirt_color",
		"label": "Shirt Color",
		"type": "color",
		"layers": ["Body"],
		"colors": [
			{"name": "White", "color": Color(1, 1, 1)},
			{"name": "Black", "color": Color(0.3, 0.3, 0.33)},
			{"name": "Red", "color": Color(0.85, 0.3, 0.3)},
			{"name": "Blue", "color": Color(0.35, 0.5, 0.9)},
			{"name": "Green", "color": Color(0.4, 0.75, 0.4)},
			{"name": "Yellow", "color": Color(0.95, 0.85, 0.35)},
			{"name": "Purple", "color": Color(0.6, 0.4, 0.8)},
			{"name": "Orange", "color": Color(0.95, 0.6, 0.3)},
			{"name": "Pink", "color": Color(0.95, 0.6, 0.75)},
		],
	},
	{
		"id": "jacket",
		"label": "Jacket",
		"type": "style",
		"folder": "res://assets/characters/jackets/",
		"layers": ["Body/Jacket"],
		"defaults": [{"name": "None"}],
		"staff_only": ["Employee", "Manager", "Police", "Security", "Swat"],
		"player_hidden": ["Police", "Security", "Swat"],
	},
	{
		"id": "jacket_color",
		"label": "Jacket Color",
		"type": "color",
		"layers": ["Body/Jacket"],
		"colors": [
			{"name": "Red", "color": Color(0.75, 0.36, 0.36)},
			{"name": "Black", "color": Color(0.25, 0.25, 0.28)},
			{"name": "Brown", "color": Color(0.5, 0.33, 0.22)},
			{"name": "Blue", "color": Color(0.25, 0.35, 0.65)},
			{"name": "Green", "color": Color(0.3, 0.5, 0.3)},
			{"name": "White", "color": Color(1, 1, 1)},
			{"name": "Purple", "color": Color(0.5, 0.33, 0.65)},
			{"name": "Yellow", "color": Color(0.85, 0.75, 0.3)},
		],
	},
]

var player_selection: Dictionary = {}
var _choices: Dictionary = {}

func _ready() -> void:
	for option in OPTIONS:
		_choices[option["id"]] = _build_choices(option)
		player_selection[option["id"]] = 0
	load_selection()

func _build_choices(option: Dictionary) -> Array:
	if option["type"] == "color":
		return option["colors"]

	var list: Array = []
	for preset in option.get("defaults", []):
		var choice := {"name": preset["name"], "textures": {}}
		for dir in DIRECTIONS:
			if preset.has(dir):
				choice["textures"][dir] = load(preset[dir])
		list.append(choice)

	var folder: String = option["folder"]
	if not DirAccess.dir_exists_absolute(folder):
		return list

	var styles: Array = []
	for entry in ResourceLoader.list_directory(folder):
		if entry.ends_with("/"):
			styles.append(entry.trim_suffix("/"))
	styles.sort()

	for style in styles:
		var choice := {"name": style.capitalize(), "textures": {}}
		for dir in DIRECTIONS:
			var path: String = folder.path_join(style).path_join(dir + ".png")
			if ResourceLoader.exists(path):
				choice["textures"][dir] = load(path)
		list.append(choice)
	return list

func get_option(option_id: String) -> Dictionary:
	for option in OPTIONS:
		if option["id"] == option_id:
			return option
	return {}

func get_choices(option_id: String) -> Array:
	return _choices.get(option_id, [])

func get_choice(selection: Dictionary, option_id: String) -> Dictionary:
	var list := get_choices(option_id)
	if list.is_empty():
		return {}
	return list[clampi(selection.get(option_id, 0), 0, list.size() - 1)]

func build_look(selection: Dictionary) -> Dictionary:
	var look := {"textures": {}, "tints": {}}
	for option in OPTIONS:
		var choice := get_choice(selection, option["id"])
		if choice.is_empty():
			continue
		for layer in option["layers"]:
			if option["type"] == "style":
				look["textures"][layer] = choice["textures"]
			else:
				look["tints"][layer] = choice["color"]
	return look

func get_player_look() -> Dictionary:
	return build_look(player_selection)

func random_selection() -> Dictionary:
	var selection := {}
	for option in OPTIONS:
		var allowed: Array = []
		var choices := get_choices(option["id"])
		for i in choices.size():
			if choices[i]["name"] not in option.get("staff_only", []):
				allowed.append(i)
		selection[option["id"]] = allowed.pick_random()
	return selection

func find_choice(option_id: String, choice_name: String) -> int:
	var choices := get_choices(option_id)
	for i in choices.size():
		if choices[i]["name"] == choice_name:
			return i
	return 0

func save_selection() -> void:
	var cfg := ConfigFile.new()
	for id in player_selection:
		cfg.set_value("look", id, player_selection[id])
	cfg.save(SAVE_PATH)

func load_selection() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for id in player_selection:
		player_selection[id] = cfg.get_value("look", id, 0)
