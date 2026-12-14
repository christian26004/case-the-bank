extends Control

const CHARACTER_SCENE := preload("res://characters/character.tscn")
# The backdrop with gore off, and with it on
const CLEAN := {
	"wall": preload("res://assets/ui/menu_bricks.png"),
	"grass": preload("res://assets/ui/menu_grass.png"),
	"edge": preload("res://assets/ui/menu_grass_edge.png"),
}
const BLOODY := {
	"wall": preload("res://assets/ui/menu_bricks_bloody.png"),
	"grass": preload("res://assets/ui/menu_grass_bloody.png"),
	"edge": preload("res://assets/ui/menu_grass_edge_bloody.png"),
}
const PREVIEW_SCALE := 15.0
const GROUND_Y := 525.0
const GROUND_SCALE := 5.0  # Same pixel size as the brick wall
const GRASS_BLADES := 3  # Rows of the edge texture that stick up above the ground
const GRASS_RISE := 75.0  # How far above the character's feet the grass starts, so they stand on it

@export var cash_texture: Texture2D

@onready var start_button: Button = $HBoxContainer/MenuColumn/VBoxContainer/Buttons/StartButton
@onready var tutorial_button: Button = $HBoxContainer/MenuColumn/VBoxContainer/Buttons/TutorialButton
@onready var options_button: Button = $HBoxContainer/MenuColumn/VBoxContainer/Buttons/OptionsButton
@onready var quit_button: Button = $HBoxContainer/MenuColumn/VBoxContainer/Buttons/QuitButton
@onready var preview_area: Control = $HBoxContainer/PreviewColumn/Preview
@onready var money_bag: TextureButton = $HBoxContainer/PreviewColumn/Preview/MoneyBag
@onready var brick_wall: TextureRect = $BrickWall
@onready var grass: TextureRect = $Grass
@onready var grass_edge: TextureRect = $GrassEdge

func _ready() -> void:
	MusicManager.play_music()
	_show_wall()
	Settings.changed.connect(_show_wall)

	var preview: GameCharacter = CHARACTER_SCENE.instantiate()
	preview.position = preview_area.custom_minimum_size / 2
	preview.scale = Vector2.ONE * PREVIEW_SCALE
	preview.is_preview = true
	preview_area.add_child(preview)
	preview.apply_look(Appearance.get_player_look())

	start_button.pressed.connect(_on_start_pressed)
	tutorial_button.pressed.connect(_on_tutorial_pressed)
	options_button.pressed.connect(func() -> void: OptionsMenu.go_to(get_tree(), scene_file_path))
	quit_button.pressed.connect(_on_quit_pressed)
	money_bag.pressed.connect(_on_money_bag_pressed)
	# The preview only gets its place once the containers have laid it out
	preview_area.item_rect_changed.connect(_place_ground)
	resized.connect(_place_ground)
	_place_ground.call_deferred()

# Grass from a little above where the character and the money bag stand down
# to the bottom of the screen, with blades sticking up where it meets the wall
func _place_ground() -> void:
	var ground_y: float = preview_area.global_position.y - global_position.y + GROUND_Y - GRASS_RISE
	grass.position = Vector2(0, ground_y)
	grass.size = (Vector2(size.x, maxf(size.y - ground_y, 0.0)) / GROUND_SCALE).ceil()
	grass_edge.position = Vector2(0, ground_y - GRASS_BLADES * GROUND_SCALE)
	grass_edge.size = Vector2(ceilf(size.x / GROUND_SCALE), grass_edge.texture.get_height())

# Blood all over the wall and the grass, unless gore is turned off. Switches
# straight away when it's toggled in the options.
func _show_wall() -> void:
	var look: Dictionary = BLOODY if Settings.gore else CLEAN
	brick_wall.texture = look["wall"]
	grass.texture = look["grass"]
	grass_edge.texture = look["edge"]

# Easter egg
func _on_money_bag_pressed() -> void:
	var center_x: float = money_bag.position.x + money_bag.size.x * money_bag.scale.x / 2
	money_bag.texture_normal = cash_texture
	money_bag.size = cash_texture.get_size()
	money_bag.position = Vector2(center_x - money_bag.size.x * money_bag.scale.x / 2, GROUND_Y - money_bag.size.y * money_bag.scale.y)
	money_bag.disabled = true

# Through the customizer to the map, without the hints
func _on_start_pressed() -> void:
	Level.show_hints = false
	get_tree().change_scene_to_file("res://ui/character_customizer.tscn")

# Straight to the same map, with the hints
func _on_tutorial_pressed() -> void:
	Level.show_hints = true
	get_tree().change_scene_to_file("res://levels/tutorial.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()
