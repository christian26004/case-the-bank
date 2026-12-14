class_name AlertIcon
extends Node2D

# The "!" or "?" over a guard or officer's head: !

const HEIGHT := 34.0
const FONT_SIZE := 24
const SPOTTED_COLOR := Color(1.0, 0.2, 0.15)
const SEARCHING_COLOR := Color(1.0, 0.85, 0.2)
const POP_SCALE := 1.6
const POP_TIME := 0.15
const DRAW_ORDER := 50
const SPOTTED_SOUND := preload("res://assets/audio/sfx/ui/alert.ogg")
const SOUND_GAP := 1500  # Milliseconds before another icon of the same kind makes a sound, so a crowd spotting the player at once plays it once

static var last_sound_at: Dictionary = {}

var character: GameCharacter
var view_cone: ViewCone
var search: Search
var symbol: String = ""

func _init(owner_character: GameCharacter, cone: ViewCone, character_search: Search) -> void:
	character = owner_character
	view_cone = cone
	search = character_search
	z_index = DRAW_ORDER
	owner_character.get_parent().add_child.call_deferred(self)
	owner_character.tree_exiting.connect(queue_free)

func _process(_delta: float) -> void:
	global_position = character.global_position + Vector2(0, -HEIGHT)
	var now: String = ""
	if not character.is_dead:
		if view_cone.spotted:
			now = "!"
		elif search.is_looking_around():
			now = "?"
	if now != symbol:
		symbol = now
		queue_redraw()
		if symbol != "":
			scale = Vector2.ONE * POP_SCALE
			create_tween().tween_property(self, "scale", Vector2.ONE, POP_TIME)
			_play_sound()

func _play_sound() -> void:
	var now: int = Time.get_ticks_msec()
	if now - last_sound_at.get(symbol, -SOUND_GAP) < SOUND_GAP:
		return
	last_sound_at[symbol] = now
	Sound.play_at(self, global_position, SPOTTED_SOUND, -6.0)

func _draw() -> void:
	if symbol == "":
		return
	var font: Font = PixelFont.FONT
	var size: Vector2 = font.get_string_size(symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
	var at := Vector2(-size.x / 2, size.y / 3)
	var color: Color = SPOTTED_COLOR if symbol == "!" else SEARCHING_COLOR
	draw_string_outline(font, at, symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 4, Color.BLACK)
	draw_string(font, at, symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)
