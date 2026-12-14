class_name OptionsMenu
extends Control

# The options screen, a scene of its own on a solid background so nothing
# behind it gets in the way of reading it. From the title screen it replaces
# that scene (OptionsMenu.go_to). In a level it covers the whole screen while
# the game stays paused underneath (OptionsMenu.open), since leaving the scene
# would lose the level. New options go in the Options list, which scrolls once
# there are too many to fit.

signal closed
const SCENE_PATH := "res://ui/options_menu.tscn"
const LAYER := 50  # Above every HUD and the pause menu

static var return_to: String = ""  # The scene Back goes to when it's its own scene

@onready var gore_toggle: CheckButton = %GoreToggle
@onready var cones_toggle: CheckButton = %ConesToggle
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var back_button: Button = %BackButton

# Swaps to the options scene, and Back swaps to back_to
static func go_to(tree: SceneTree, back_to: String) -> void:
	return_to = back_to
	tree.change_scene_to_file(SCENE_PATH)

# Shows the options over everything without leaving the current scene
static func open(parent: Node) -> OptionsMenu:
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var menu: OptionsMenu = load(SCENE_PATH).instantiate()
	layer.add_child(menu)
	parent.add_child(layer)
	return menu

func _ready() -> void:
	gore_toggle.button_pressed = Settings.gore
	cones_toggle.button_pressed = Settings.show_view_cones
	gore_toggle.toggled.connect(func(on: bool) -> void:
		Settings.gore = on
		Settings.save())
	cones_toggle.toggled.connect(func(on: bool) -> void:
		Settings.show_view_cones = on
		Settings.save())
	music_slider.value = Settings.music_volume
	sfx_slider.value = Settings.sfx_volume
	music_slider.value_changed.connect(func(volume: float) -> void:
		Settings.music_volume = volume
		Settings.apply_volumes()
		Settings.save())
	sfx_slider.value_changed.connect(func(volume: float) -> void:
		Settings.sfx_volume = volume
		Settings.apply_volumes()
		Settings.save())
	back_button.pressed.connect(close)
	back_button.grab_focus()

# Escape backs out of here rather than reaching the pause menu underneath
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	closed.emit()
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(return_to)
	else:
		get_parent().queue_free()
