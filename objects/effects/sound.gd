class_name Sound

# Plays sound effects.

const BUS := &"SFX"
const FAR := 1200.0  # How far loud sounds carry, in pixels
const NEAR := 300.0
const PITCH_WOBBLE := 0.06
# The same sound starting again this soon (in milliseconds) is skipped, so a
# shotgun's pellets or every door opening at once in a power cut play once
# rather than stacking up into one deafening blast
const REPEAT_GAP := 40

static var last_started: Dictionary = {}

const FOOTSTEPS := {
	"wood": [
		preload("res://assets/audio/sfx/footsteps/step_wood.ogg"),
	],
	"concrete": [
		preload("res://assets/audio/sfx/footsteps/step_concrete.ogg"),
	],
	"grass": [
		preload("res://assets/audio/sfx/footsteps/step_grass.ogg"),
	],
}
const BUSH_RUSTLE := preload("res://assets/audio/sfx/footsteps/bush.ogg")
const HIT_FLESH := preload("res://assets/audio/sfx/impacts/gun_contact.ogg")
const PUNCH_HIT := preload("res://assets/audio/sfx/punch/punch_contact.ogg")
const SWING := preload("res://assets/audio/sfx/impacts/punch_air.ogg")

# Once, from at in the level
static func play_at(from: Node, at: Vector2, stream: Variant, volume_db: float = 0.0, reach: float = FAR) -> void:
	var level: Node = from.get_tree().current_scene
	if level == null or _just_played(stream):
		return
	var player := AudioStreamPlayer2D.new()
	_set_up(player, stream, volume_db)
	player.max_distance = reach
	player.position = level.to_local(at)
	level.add_child.call_deferred(player)

# Once, from nowhere in particular, even while paused
static func play(from: Node, stream: Variant, volume_db: float = 0.0) -> void:
	var player := AudioStreamPlayer.new()
	_set_up(player, stream, volume_db)
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	from.get_tree().root.add_child.call_deferred(player)

# Repeats until freed, from owner's position, or from nowhere if reach is 0
static func looping(owner: Node, stream: AudioStream, volume_db: float = 0.0, reach: float = 0.0) -> Node:
	var player: Node
	if reach > 0.0:
		player = AudioStreamPlayer2D.new()
		player.max_distance = reach
	else:
		player = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.bus = BUS
	player.autoplay = true
	owner.add_child(player)
	return player

# What a bullet makes when it hits target (null for a wall): only people make a
# sound, walls and everything else are silent
static func bullet_hit(from: Node, at: Vector2, target: Node) -> void:
	if target != null and target.is_in_group("character"):
		play_at(from, at, HIT_FLESH, -3.0)

static func _just_played(stream: Variant) -> bool:
	var now: int = Time.get_ticks_msec()
	if now - last_started.get(stream, -REPEAT_GAP) < REPEAT_GAP:
		return true
	last_started[stream] = now
	return false

static func _set_up(player: Node, stream: Variant, volume_db: float) -> void:
	player.stream = stream.pick_random() if stream is Array else stream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - PITCH_WOBBLE, 1.0 + PITCH_WOBBLE)
	player.bus = BUS
	# Added on the next frame (the level may be busy setting up), playing as it arrives
	player.autoplay = true
	player.finished.connect(player.queue_free)
