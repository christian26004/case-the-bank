class_name OptionsMenu
extends Control

# The options screen, a scene of its own on a solid background so nothing
# behind it gets in the way of reading it. From the title screen it replaces
# that scene (OptionsMenu.go_to). In a level it covers the whole screen while
# the game stays paused underneath (OptionsMenu.open), since leaving the scene
# would lose the level. It's split into pages, picked with the tabs along the
# top: Game, Audio and Keybinds. Each page scrolls once it's too long to fit.

signal closed
const SCENE_PATH := "res://ui/options_menu.tscn"
const LAYER := 50  # Above every HUD and the pause menu
const FONT_SIZE := 24
const ROW_HEIGHT := 48
const BIND_WIDTH := 190
const UNSELECTED_TAB := Color(1, 1, 1, 0.55)
const NOTE_COLOR := Color(1.0, 0.85, 0.3)
const HINT_COLOR := Color(1, 1, 1, 0.6)
const LISTENING_TEXT := "Press a key..."
const EMPTY_TEXT := "-"

static var return_to: String = ""  # The scene Back goes to when it's its own scene
static var last_page: int = 0  # Reopens on the page it was left on

@onready var tabs: Array[Node] = %Tabs.get_children()
@onready var pages: Array[Node] = [%GamePage, %AudioPage, %KeybindsPage]
@onready var back_button: Button = %BackButton

var bind_buttons: Dictionary = {}  # "action:slot" to its button
var listening: Array = []  # [action, slot] waiting for a key or button, or empty
var keybind_note: Label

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
	_build_game_page(%GamePage)
	_build_audio_page(%AudioPage)
	_build_keybinds_page(%KeybindsPage)
	var group := ButtonGroup.new()
	for i in tabs.size():
		tabs[i].button_group = group
		tabs[i].pressed.connect(_show_page.bind(i))
	_show_page(last_page)
	back_button.pressed.connect(close)
	back_button.grab_focus()

func _show_page(index: int) -> void:
	last_page = index
	_stop_listening()
	for i in pages.size():
		pages[i].visible = i == index
		tabs[i].set_pressed_no_signal(i == index)
		tabs[i].modulate = Color.WHITE if i == index else UNSELECTED_TAB

func _build_game_page(page: Control) -> void:
	_add_toggle(page, "Gore", Settings.gore, func(on: bool) -> void: Settings.gore = on)
	_add_toggle(page, "Show View Cones", Settings.show_view_cones, func(on: bool) -> void: Settings.show_view_cones = on)

func _build_audio_page(page: Control) -> void:
	_add_volume(page, "Master Volume", Settings.master_volume, func(v: float) -> void: Settings.master_volume = v)
	_add_volume(page, "Music Volume", Settings.music_volume, func(v: float) -> void: Settings.music_volume = v)
	_add_volume(page, "Sound Effects Volume", Settings.sfx_volume, func(v: float) -> void: Settings.sfx_volume = v)

# A row per action, with a button for each of its binding slots
func _build_keybinds_page(page: Control) -> void:
	page.add_child(_label("Click a binding, then press a key or mouse button.\nEsc cancels, right-click clears.", HINT_COLOR, 18))
	var header := HBoxContainer.new()
	header.add_child(_expanding(_label("Action", HINT_COLOR)))
	for heading in ["Main", "Spare"]:
		var label := _label(heading, HINT_COLOR)
		label.custom_minimum_size.x = BIND_WIDTH
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header.add_child(label)
	page.add_child(header)
	for entry in Settings.KEYBINDS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.add_child(_expanding(_label(entry[1])))
		for slot in Settings.BINDS_PER_ACTION:
			var button := Button.new()
			button.custom_minimum_size = Vector2(BIND_WIDTH, ROW_HEIGHT)
			button.add_theme_font_size_override("font_size", FONT_SIZE)
			button.clip_text = true
			button.pressed.connect(_start_listening.bind(entry[0], slot))
			button.gui_input.connect(_on_bind_gui_input.bind(button, entry[0], slot))
			bind_buttons[_bind_key(entry[0], slot)] = button
			row.add_child(button)
		page.add_child(row)
	keybind_note = _label("", NOTE_COLOR, 18)
	page.add_child(keybind_note)
	var reset := Button.new()
	reset.text = "Reset to Defaults"
	reset.custom_minimum_size = Vector2(280, ROW_HEIGHT)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	reset.add_theme_font_size_override("font_size", FONT_SIZE)
	reset.pressed.connect(func() -> void:
		_stop_listening()
		Settings.reset_binds()
		keybind_note.text = "Keybinds reset"
		_refresh_binds())
	page.add_child(reset)
	_refresh_binds()

func _refresh_binds() -> void:
	for entry in Settings.KEYBINDS:
		var binds: Array = Settings.get_binds(entry[0])
		for slot in binds.size():
			bind_buttons[_bind_key(entry[0], slot)].text = Settings.bind_name(binds[slot]) if binds[slot] else EMPTY_TEXT

func _bind_key(action: String, slot: int) -> String:
	return "%s:%d" % [action, slot]

func _start_listening(action: String, slot: int) -> void:
	_stop_listening()
	listening = [action, slot]
	keybind_note.text = ""
	bind_buttons[_bind_key(action, slot)].text = LISTENING_TEXT

func _stop_listening() -> void:
	listening = []
	if keybind_note:
		_refresh_binds()

# Right-clicking a binding (while not waiting for one) empties it
func _on_bind_gui_input(event: InputEvent, button: Button, action: String, slot: int) -> void:
	if listening.is_empty() and event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_RIGHT:
		button.accept_event()
		Settings.set_bind(action, slot, null)
		keybind_note.text = ""
		_refresh_binds()

# _input rather than _unhandled_input, so a key being bound gets here before
# anything else acts on it, Escape included
func _input(event: InputEvent) -> void:
	if listening.is_empty() or not event.is_pressed() or event.is_echo():
		return
	var bound: InputEvent = null
	if event is InputEventKey:
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_stop_listening()
			return
		bound = InputEventKey.new()
		bound.physical_keycode = event.physical_keycode
		if event.physical_keycode == KEY_NONE:
			bound.keycode = event.keycode
	elif event is InputEventMouseButton and Settings.MOUSE_NAMES.has(event.button_index):
		bound = InputEventMouseButton.new()
		bound.button_index = event.button_index
	if bound == null:
		return
	get_viewport().set_input_as_handled()
	var taken_from: String = Settings.set_bind(listening[0], listening[1], bound)
	keybind_note.text = "%s was taken from %s" % [Settings.bind_name(bound), taken_from] if taken_from != "" else ""
	_stop_listening()

func _add_toggle(page: Control, text: String, on: bool, set_option: Callable) -> void:
	var toggle := CheckButton.new()
	toggle.text = text
	toggle.custom_minimum_size.y = ROW_HEIGHT
	toggle.add_theme_font_size_override("font_size", FONT_SIZE)
	toggle.button_pressed = on
	toggle.toggled.connect(func(pressed: bool) -> void:
		set_option.call(pressed)
		Settings.save())
	page.add_child(toggle)

# A label with the volume as a percentage, and its slider underneath
func _add_volume(page: Control, text: String, volume: float, set_option: Callable) -> void:
	var heading := HBoxContainer.new()
	heading.add_child(_expanding(_label(text)))
	var percent := _label("")
	heading.add_child(percent)
	page.add_child(heading)
	var slider := HSlider.new()
	slider.custom_minimum_size.y = 32
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = volume
	percent.text = "%d%%" % roundi(volume * 100)
	slider.value_changed.connect(func(value: float) -> void:
		percent.text = "%d%%" % roundi(value * 100)
		set_option.call(value)
		Settings.apply_volumes()
		Settings.save())
	page.add_child(slider)

func _label(text: String, colour: Color = Color.WHITE, font_size: int = FONT_SIZE) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	return label

func _expanding(control: Control) -> Control:
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return control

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
