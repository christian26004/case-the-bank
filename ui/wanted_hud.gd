class_name WantedHud
extends CanvasLayer

const STAR_FULL := preload("res://assets/ui/wanted/star_full.png")
const STAR_EMPTY := preload("res://assets/ui/wanted/star_empty.png")
const STAR_SCALE := 3  # Screen pixels per star pixel
const POP_SCALE := 1.6
const POP_TIME := 0.3
const FLASH_TIMES := 4
const FLASH_INTERVAL := 0.15
# Under the stars while the player's in a restricted zone (see RestrictedZone)
const ZONE_TEXT := {Wanted.TRESPASSING: "RESTRICTED AREA", Wanted.HIGH_SECURITY: "HIGH SECURITY AREA"}
const ZONE_COLOR := {Wanted.TRESPASSING: Color(1.0, 0.85, 0.3), Wanted.HIGH_SECURITY: Color(1.0, 0.3, 0.25)}
const ZONE_FONT_SIZE := 24
const ZONE_GAP := 6  # Pixels below the stars

@onready var row: HBoxContainer = $Stars
var stars: Array[TextureRect] = []
var shown_level: int = 0
var zone_label: Label

func _ready() -> void:
	for i in Wanted.MAX_STARS:
		var star := TextureRect.new()
		star.texture = STAR_EMPTY
		star.custom_minimum_size = STAR_EMPTY.get_size() * STAR_SCALE
		star.stretch_mode = TextureRect.STRETCH_SCALE
		star.pivot_offset = star.custom_minimum_size / 2
		row.add_child(star)
		stars.append(star)
	zone_label = Label.new()
	zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	zone_label.add_theme_font_size_override("font_size", ZONE_FONT_SIZE)
	zone_label.add_theme_constant_override("outline_size", 6)
	zone_label.add_theme_color_override("font_outline_color", Color.BLACK)
	zone_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	zone_label.offset_left = row.offset_left
	zone_label.offset_right = row.offset_right
	zone_label.offset_top = row.offset_bottom + ZONE_GAP
	zone_label.hide()
	add_child(zone_label)

# Fills in level stars from the right, popping and blinking any that are new
func show_level(level: int) -> void:
	var first_full: int = stars.size() - level
	for i in stars.size():
		stars[i].texture = STAR_FULL if i >= first_full else STAR_EMPTY
	for i in range(first_full, stars.size() - shown_level):
		_pop(stars[i])
	shown_level = level

func _pop(star: TextureRect) -> void:
	star.scale = Vector2.ONE * POP_SCALE
	var tween: Tween = star.create_tween()
	tween.tween_property(star, "scale", Vector2.ONE, POP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in FLASH_TIMES:
		tween.tween_property(star, "modulate:a", 0.2, FLASH_INTERVAL / 2)
		tween.tween_property(star, "modulate:a", 1.0, FLASH_INTERVAL / 2)

# Which kind of zone they're in by its stars, or 0 for none
func show_zone(zone_stars: int) -> void:
	zone_label.visible = ZONE_TEXT.has(zone_stars)
	if zone_label.visible:
		zone_label.text = ZONE_TEXT[zone_stars]
		zone_label.add_theme_color_override("font_color", ZONE_COLOR[zone_stars])
