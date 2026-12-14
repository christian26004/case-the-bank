extends Node

# Options the player can change on the options screen (see OptionsMenu), saved
# between sessions.

signal changed  # Whenever an option is changed and saved

const SAVE_PATH := "user://settings.cfg"

# The actions the keybinds page lists, in order, with what it calls them
const KEYBINDS := [
	["move_up", "Move Up"],
	["move_down", "Move Down"],
	["move_left", "Move Left"],
	["move_right", "Move Right"],
	["sprint", "Sprint"],
	["attack", "Attack / Shoot"],
	["reload", "Reload"],
	["drop", "Drop Item"],
	["slot_1", "Item Slot 1"],
	["slot_2", "Item Slot 2"],
	["slot_3", "Item Slot 3"],
]
const BINDS_PER_ACTION := 2  # A main key and a spare, like WASD and the arrow keys
const MOUSE_NAMES := {
	MOUSE_BUTTON_LEFT: "Left Click",
	MOUSE_BUTTON_RIGHT: "Right Click",
	MOUSE_BUTTON_MIDDLE: "Middle Click",
	MOUSE_BUTTON_XBUTTON1: "Mouse 4",
	MOUSE_BUTTON_XBUTTON2: "Mouse 5",
}

var gore: bool = true
var show_view_cones: bool = false
var master_volume: float = 1.0
var music_volume: float = 0.8
var sfx_volume: float = 0.8
var default_binds: Dictionary = {}  # Action to its events as the project sets them up

func _ready() -> void:
	for entry in KEYBINDS:
		default_binds[entry[0]] = InputMap.action_get_events(entry[0])
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		gore = cfg.get_value("options", "gore", gore)
		show_view_cones = cfg.get_value("options", "show_view_cones", show_view_cones)
		master_volume = cfg.get_value("options", "master_volume", master_volume)
		music_volume = cfg.get_value("options", "music_volume", music_volume)
		sfx_volume = cfg.get_value("options", "sfx_volume", sfx_volume)
		for entry in KEYBINDS:
			if cfg.has_section_key("keybinds", entry[0]):
				var saved: Variant = cfg.get_value("keybinds", entry[0])
				if saved is Array:
					_set_events(entry[0], saved.map(_event_from_data))
	apply_volumes()

func apply_volumes() -> void:
	_set_bus_volume("Master", master_volume)
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)

func _set_bus_volume(bus_name: String, volume: float) -> void:
	var bus: int = AudioServer.get_bus_index(bus_name)
	if bus == -1:
		return
	AudioServer.set_bus_mute(bus, volume <= 0.0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.0001)))

func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("options", "gore", gore)
	cfg.set_value("options", "show_view_cones", show_view_cones)
	cfg.set_value("options", "master_volume", master_volume)
	cfg.set_value("options", "music_volume", music_volume)
	cfg.set_value("options", "sfx_volume", sfx_volume)
	for entry in KEYBINDS:
		cfg.set_value("keybinds", entry[0], get_binds(entry[0]).map(_event_to_data))

	cfg.save(SAVE_PATH)
	changed.emit()

# The action's binding slots, BINDS_PER_ACTION long, with null for an empty one
func get_binds(action: String) -> Array:
	var binds: Array = InputMap.action_get_events(action).slice(0, BINDS_PER_ACTION)
	binds.resize(BINDS_PER_ACTION)
	return binds

# Puts event in one of action's slots (null empties it). Anything else already
# on that key or button loses it, and the name of what lost it is returned
# ("" if nothing did), so the player can be told.
func set_bind(action: String, slot: int, event: InputEvent) -> String:
	var taken_from: String = ""
	if event:
		for entry in KEYBINDS:
			var binds: Array = get_binds(entry[0])
			for i in binds.size():
				if binds[i] and same_input(binds[i], event) and not (entry[0] == action and i == slot):
					binds[i] = null
					taken_from = entry[1]
			_set_events(entry[0], binds)
	var binds: Array = get_binds(action)
	binds[slot] = event
	_set_events(action, binds)
	save()
	return taken_from

func reset_binds() -> void:
	for action in default_binds:
		_set_events(action, default_binds[action])
	save()

# Empty slots close up, so a lone binding always shows as the main one
func _set_events(action: String, events: Array) -> void:
	InputMap.action_erase_events(action)
	for event in events:
		if event:
			InputMap.action_add_event(action, event)

# What to call a key or button on screen, like "W", "Shift" or "Left Click"
func bind_name(event: InputEvent) -> String:
	if event is InputEventKey:
		return OS.get_keycode_string(_keycode_of(event))
	if event is InputEventMouseButton:
		return MOUSE_NAMES.get(event.button_index, "Mouse %d" % event.button_index)
	return "?"

# The first key or button on action, for labels like the inventory slot numbers
func action_name(action: String) -> String:
	for event in get_binds(action):
		if event:
			return bind_name(event)
	return ""

func same_input(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		return _keycode_of(a) == _keycode_of(b)
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return a.button_index == b.button_index
	return false

# Keys are bound by where they are on the keyboard, so WASD stays together on
# any layout, and named as they are on a US keyboard
func _keycode_of(event: InputEventKey) -> Key:
	if event.physical_keycode != KEY_NONE:
		return event.physical_keycode
	return event.keycode

func _event_to_data(event: InputEvent) -> Variant:
	if event is InputEventKey:
		return {"physical_keycode": event.physical_keycode, "keycode": event.keycode}
	if event is InputEventMouseButton:
		return {"mouse_button": event.button_index}
	return null

func _event_from_data(data: Variant) -> InputEvent:
	if not data is Dictionary:
		return null
	if data.has("mouse_button"):
		var button := InputEventMouseButton.new()
		button.button_index = data["mouse_button"]
		return button
	var key := InputEventKey.new()
	key.physical_keycode = data.get("physical_keycode", KEY_NONE)
	key.keycode = data.get("keycode", KEY_NONE)
	return key
