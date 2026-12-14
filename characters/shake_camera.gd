class_name ShakeCamera
extends Camera2D

const DECAY := 12.0
# Leaning the view towards where the player's aiming (see look_toward)
const LOOK_SHARE := 0.15
const LOOK_DISTANCE := 18.0  # The most it leans, in world pixels
const LOOK_SPEED := 5.0

var shake: float = 0.0  # Current strength, in pixels the view can jump each frame
var look_target: Vector2 = Vector2.ZERO

# Stops the view at the edge of the level, whatever size it is
func _ready() -> void:
	var level: Node = get_parent().get_parent()
	var bounds: Rect2 = LevelNavigation.level_bounds(level)
	if bounds.has_area():
		limit_left = int(bounds.position.x)
		limit_top = int(bounds.position.y)
		limit_right = int(bounds.end.x)
		limit_bottom = int(bounds.end.y)

# Leans the view a little along to_aim (from the player to where they're
# aiming), so they can see more of what's in front of them.
func look_toward(to_aim: Vector2) -> void:
	look_target = to_aim.normalized() * minf(to_aim.length() * LOOK_SHARE, LOOK_DISTANCE)

# Rapid fire tops the shake up rather than stacking it into a blur
func add_shake(amount: float) -> void:
	shake = maxf(shake, amount)

func _process(delta: float) -> void:
	position = position.lerp(look_target, 1.0 - exp(-LOOK_SPEED * delta))
	shake = lerpf(shake, 0.0, 1.0 - exp(-DECAY * delta))
	if shake < 0.05:
		shake = 0.0
	offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake
