extends Control

@export_file("*.tscn") var next_scene: String = "res://levels/tutorial.tscn"
@export var preview_scale: float = 15.0

const CHARACTER_SCENE := preload("res://characters/character.tscn")
const TURN_ORDER := [Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2.RIGHT]
const BACKDROP_SCALE := 5.0  # Wall, floor and height chart pixels, on screen
const FLOOR_Y := 485.0  # Where the floor meets the wall, in the preview, just behind the feet
const CLOCK_AT := Vector2(109, 47)  # On the wall picture, in its pixels

@onready var preview: Control = $HBoxContainer/PreviewContainer/Preview
@onready var wall: TextureRect = $Wall
@onready var floor_tiles: TextureRect = $Floor
@onready var clock: WallClock = $Wall/Clock
@onready var options_list: GridContainer = $HBoxContainer/OptionsContainer/Panel/VBoxContainer/OptionsList
@onready var randomize_button: Button = $HBoxContainer/OptionsContainer/Panel/VBoxContainer/RandomizeButton
@onready var back_button: Button = $HBoxContainer/OptionsContainer/Panel/VBoxContainer/Buttons/BackButton
@onready var start_button: Button = $HBoxContainer/OptionsContainer/Panel/VBoxContainer/Buttons/StartButton

var preview_character: GameCharacter
var turn_index: int = 0
var rows: Dictionary = {}

func _ready() -> void:
	preview_character = CHARACTER_SCENE.instantiate()
	preview_character.position = preview.custom_minimum_size / 2
	preview_character.scale = Vector2.ONE * preview_scale
	preview_character.is_preview = true
	preview.add_child(preview_character)
	preview_character.add_child(BookingPlacard.new())
	preview.tooltip_text = "Click to turn"
	preview.gui_input.connect(_on_preview_input)

	for option in Appearance.OPTIONS:
		_add_row(option)

	randomize_button.pressed.connect(_on_randomize_pressed)
	back_button.pressed.connect(_on_back_pressed)
	start_button.pressed.connect(_on_start_pressed)
	_refresh()
	# The preview only gets its place once the containers have laid it out
	preview.item_rect_changed.connect(_place_backdrop)
	resized.connect(_place_backdrop)
	_place_backdrop.call_deferred()

# A police station: the wall down to where the height chart meets the floor,
# with its bottom row there so the navy trim always sits on the floor, and
# floor tiles from there to the bottom of the screen
func _place_backdrop() -> void:
	var floor_y: float = preview.global_position.y - global_position.y + FLOOR_Y
	var wall_height: float = wall.texture.get_height() * BACKDROP_SCALE
	var repeats: float = ceilf(floor_y / wall_height)
	wall.position = Vector2(0, floor_y - repeats * wall_height)
	wall.size = Vector2(ceilf(size.x / BACKDROP_SCALE), repeats * wall.texture.get_height())
	# On the bottom copy of the wall, with the corkboard
	clock.position = CLOCK_AT + Vector2(0, (repeats - 1) * wall.texture.get_height())
	floor_tiles.position = Vector2(0, floor_y)
	floor_tiles.size = (Vector2(size.x, maxf(size.y - floor_y, 0.0)) / BACKDROP_SCALE).ceil()

func _add_row(option: Dictionary) -> void:
	var title := Label.new()
	title.text = option["label"]
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var prev_button := Button.new()
	prev_button.text = "<"
	prev_button.custom_minimum_size = Vector2(36, 0)

	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(20, 20)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var value := Label.new()
	value.custom_minimum_size = Vector2(140, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var next_button := Button.new()
	next_button.text = ">"
	next_button.custom_minimum_size = Vector2(36, 0)

	# One child per grid column
	for cell in [title, prev_button, swatch, value, next_button]:
		options_list.add_child(cell)

	prev_button.pressed.connect(_step.bind(option["id"], -1))
	next_button.pressed.connect(_step.bind(option["id"], 1))
	rows[option["id"]] = {"value": value, "swatch": swatch}

func _step(option_id: String, amount: int) -> void:
	var choices := Appearance.get_choices(option_id)
	if choices.is_empty():
		return
	var hidden: Array = Appearance.get_option(option_id).get("player_hidden", [])
	var index: int = Appearance.player_selection[option_id]
	# Steps past choices the player can't wear, going at most once round
	for i in choices.size():
		index = posmod(index + amount, choices.size())
		if choices[index]["name"] not in hidden:
			break
	Appearance.player_selection[option_id] = index
	_refresh()

# A random choice for every option, leaving out any the player can't wear
func _on_randomize_pressed() -> void:
	for option in Appearance.OPTIONS:
		var id: String = option["id"]
		var hidden: Array = option.get("player_hidden", [])
		var allowed: Array[int] = []
		var choices := Appearance.get_choices(id)
		for i in choices.size():
			if choices[i]["name"] not in hidden:
				allowed.append(i)
		if not allowed.is_empty():
			Appearance.player_selection[id] = allowed.pick_random()
	_refresh()

func _refresh() -> void:
	for option in Appearance.OPTIONS:
		var id: String = option["id"]
		var choice := Appearance.get_choice(Appearance.player_selection, id)
		rows[id]["value"].text = choice.get("name", "-")
		rows[id]["swatch"].color = choice.get("color", Color.TRANSPARENT)
	preview_character.apply_look(Appearance.get_player_look())

func _on_preview_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		turn_index = (turn_index + 1) % TURN_ORDER.size()
		preview_character.face_direction(TURN_ORDER[turn_index])

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://ui/title_screen.tscn")

func _on_start_pressed() -> void:
	Appearance.save_selection()
	get_tree().change_scene_to_file(next_scene)
