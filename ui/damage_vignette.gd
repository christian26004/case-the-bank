class_name DamageVignette
extends CanvasLayer

const SHOW_BELOW := 0.5  # Fraction of max health the red starts at
const DAMAGE_TINT := Color(0.7, 0.0, 0.0, 1.0)
const HIDDEN_TINT := Color(0.0, 0.0, 0.0, 1.0)
const HIDDEN_STRENGTH := 0.8  # How strong the black is while hidden
const HIDDEN_FADE := 4.0  # How fast the black follows the player in and out, per second
const DAMAGE_TAKES_OVER := 0.15  # Red intensity at which it has fully replaced the black

var damage: float = 0.0
var hidden_target: float = 0.0
var hidden: float = 0.0
var full_tint: Color = Color.TRANSPARENT  # Set when busted: overrides everything

@onready var overlay: ColorRect = $Overlay

func _ready() -> void:
	show_health(1.0)

func _process(delta: float) -> void:
	if hidden != hidden_target:
		hidden = move_toward(hidden, hidden_target, HIDDEN_FADE * delta)
		_refresh()

# Nothing above SHOW_BELOW, then deeper red the closer to dead
func show_health(fraction: float) -> void:
	damage = clampf((SHOW_BELOW - fraction) / SHOW_BELOW, 0.0, 1.0)
	_refresh()

# Black edges while the player is hidden from guards, the same anywhere in a
# bush. Fades in and out as they become hidden or seen, and gives way to red or blue.
func show_hidden(hiding: bool) -> void:
	hidden_target = HIDDEN_STRENGTH if hiding else 0.0

# Edges at full strength in another colour, like blue for getting busted
func show_full(tint: Color) -> void:
	full_tint = tint
	_refresh()

func _refresh() -> void:
	var tint: Color
	var intensity: float
	if full_tint.a > 0.0:
		tint = full_tint
		intensity = 1.0
	else:
		# Red blends in over the black as soon as there's any damage to show
		tint = HIDDEN_TINT.lerp(DAMAGE_TINT, clampf(damage / DAMAGE_TAKES_OVER, 0.0, 1.0))
		intensity = maxf(damage, hidden)
	overlay.material.set_shader_parameter("tint", tint)
	overlay.material.set_shader_parameter("intensity", intensity)
