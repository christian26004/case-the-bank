extends Control

const CHARACTER_SCENE := preload("res://characters/character.tscn")
# The player lies dead on the menu: one way a heist can end, like the busted and
# wasted screens. Head towards the money bag.
const BODY_TURN := -PI / 2
# The grass starts this far down the screen. A big logo is centred in the wall
# above it on the right, with the body and the bag lying on the grass below it,
# and the buttons are on the left.
const GROUND_FRACTION := 0.74
const SCENE_X_FRACTION := 0.725  # Under the middle of the logo (see LogoColumn)
# From where the middle under the logo meets the ground
const BODY_OFFSET := Vector2(50, 80)
const BAG_BOTTOM_LEFT := Vector2(-300, 95)  # Sitting by his head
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
const SCENE_SCALE := 12.0  # Screen pixels per art pixel, for the body and the bag
const GROUND_SCALE := 5.0  # Same pixel size as the brick wall
const GRASS_BLADES := 3  # Rows of the edge texture that stick up above the ground

@export var cash_texture: Texture2D

@onready var title: TextureRect = $LogoColumn/Title
@onready var start_button: Button = $MenuColumn/Buttons/StartButton
@onready var tutorial_button: Button = $MenuColumn/Buttons/TutorialButton
@onready var options_button: Button = $MenuColumn/Buttons/OptionsButton
@onready var quit_button: Button = $MenuColumn/Buttons/QuitButton
@onready var scene: Control = $Scene
@onready var money_bag: TextureButton = $Scene/MoneyBag
@onready var brick_wall: TextureRect = $BrickWall
@onready var grass: TextureRect = $Grass
@onready var grass_edge: TextureRect = $GrassEdge

func _ready() -> void:
	# The first time the game opens, the intro plays first and starts the music
	if Intro.played:
		MusicManager.play_music()
	else:
		var intro := Intro.new()
		intro.target = title
		add_child(intro)

	var body: GameCharacter = CHARACTER_SCENE.instantiate()
	body.position = BODY_OFFSET
	body.scale = Vector2.ONE * SCENE_SCALE
	body.is_preview = true
	scene.add_child(body)
	body.apply_look(Appearance.get_player_look())
	body.lie_dead(BODY_TURN)
	money_bag.scale = Vector2.ONE * SCENE_SCALE
	_set_bag_bottom_left(BAG_BOTTOM_LEFT)
	_show_wall()
	Settings.changed.connect(_show_wall)

	start_button.pressed.connect(_on_start_pressed)
	tutorial_button.pressed.connect(_on_tutorial_pressed)
	options_button.pressed.connect(func() -> void: OptionsMenu.go_to(get_tree(), scene_file_path))
	quit_button.pressed.connect(_on_quit_pressed)
	quit_button.visible = not OS.has_feature("web")  # A web page can't close itself
	money_bag.pressed.connect(_on_money_bag_pressed)
	resized.connect(_place_ground)
	_place_ground()

# Grass from GROUND_FRACTION down the screen to the bottom, with blades
# sticking up where it meets the wall, and the body and bag lying on it
func _place_ground() -> void:
	var ground_y: float = roundf(size.y * GROUND_FRACTION)
	scene.position = Vector2(roundf(size.x * SCENE_X_FRACTION), ground_y)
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

func _set_bag_bottom_left(at: Vector2) -> void:
	money_bag.size = money_bag.texture_normal.get_size()
	money_bag.position = at - Vector2(0, money_bag.size.y * money_bag.scale.y)

# Easter egg: the bag turns into a wad of cash, sitting where the bag sat
func _on_money_bag_pressed() -> void:
	var bottom_centre: Vector2 = money_bag.position + money_bag.size * money_bag.scale * Vector2(0.5, 1.0)
	money_bag.texture_normal = cash_texture
	money_bag.size = cash_texture.get_size()
	money_bag.position = bottom_centre - money_bag.size * money_bag.scale * Vector2(0.5, 1.0)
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
