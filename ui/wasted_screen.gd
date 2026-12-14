class_name WastedScreen
extends CanvasLayer

const SLOW_MOTION := 0.25
const BLUR_TIME := 1.5  # Seconds (real time) for the screen to fully blur
const TITLE_DELAY := 1.0
const TITLE_FADE := 0.6
const ZOOM_OUT := 0.8  # The camera ends at this fraction of its zoom
const DURATION := 5.0  # Seconds (real time) before the level restarts
const WASTED_COLOR := Color(0.82, 0.12, 0.12, 1)
const WASTED_SOUND := preload("res://assets/audio/sfx/ui/fail.ogg")

@onready var blur: ColorRect = $Blur
# Faded as one flattened image, so the outline doesn't show through the half-
# faded fill the way it does when a Label fades on its own
@onready var title_group: CanvasGroup = $TitleGroup
@onready var title: Label = $TitleGroup/Title

func _ready() -> void:
	visible = false
	get_viewport().size_changed.connect(_fit_title)
	_fit_title()

# Anchors don't reach through the CanvasGroup, so the title is stretched over
# the screen by hand, which keeps it centred
func _fit_title() -> void:
	var screen: Rect2 = get_viewport().get_visible_rect()
	title.position = screen.position
	title.size = screen.size

# Slows everything down so the seconds after the death play out in slow motion,
# blurs the screen, zooms the camera out and shows the title, then restarts.
func play(camera: Camera2D, text: String = "WASTED", color: Color = WASTED_COLOR, sound: AudioStream = WASTED_SOUND) -> void:
	Sound.play(self, sound, -2.0)
	title.text = text
	title.add_theme_color_override("font_color", color)
	visible = true
	Engine.time_scale = SLOW_MOTION
	var tween: Tween = create_tween().set_ignore_time_scale().set_parallel()
	tween.tween_property(blur.material, "shader_parameter/strength", 1.0, BLUR_TIME)
	tween.tween_property(camera, "zoom", camera.zoom * ZOOM_OUT, DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(title_group, "modulate:a", 1.0, TITLE_FADE).set_delay(TITLE_DELAY)
	await get_tree().create_timer(DURATION, false, false, true).timeout
	get_tree().reload_current_scene()

# Runs on the restart, and also if the player quits to the menu mid-sequence
func _exit_tree() -> void:
	Engine.time_scale = 1.0
