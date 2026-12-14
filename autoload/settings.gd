extends Node

# Options the player can change on the options screen (see OptionsMenu), saved
# between sessions.

signal changed  # Whenever an option is changed and saved

const SAVE_PATH := "user://settings.cfg"

var gore: bool = true
var show_view_cones: bool = false
var music_volume: float = 0.8
var sfx_volume: float = 0.8

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		gore = cfg.get_value("options", "gore", gore)
		show_view_cones = cfg.get_value("options", "show_view_cones", show_view_cones)
		music_volume = cfg.get_value("options", "music_volume", music_volume)
		sfx_volume = cfg.get_value("options", "sfx_volume", sfx_volume)
	apply_volumes()

func apply_volumes() -> void:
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
	cfg.set_value("options", "music_volume", music_volume)
	cfg.set_value("options", "sfx_volume", sfx_volume)
	cfg.save(SAVE_PATH)
	changed.emit()
