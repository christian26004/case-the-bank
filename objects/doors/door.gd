class_name Door
extends Node2D

@export var slide_direction: Vector2 = Vector2.LEFT
@export var slide_distance: float = 30.0  # Pixels to slide
@export var slide_duration: float = 0.5
@export var max_health: int = 60
@export var damaged_color: Color = Color(1.0, 0.2, 0.2, 1.0)
@export var open_sound: AudioStream = preload("res://assets/audio/sfx/doors/door_opening.ogg")
@export var close_sound: AudioStream = preload("res://assets/audio/sfx/doors/door_closing.ogg")

const SOUND_VOLUME := -8.0
const SOUND_REACH := 500.0

@onready var door: StaticBody2D = $Door
@onready var door_shape: CollisionShape2D = $Door/CollisionShape2D
@onready var trigger: Area2D = $Trigger

var closed_pos: Vector2
var open_pos: Vector2
var tween: Tween
var bodies_in_zone: int = 0
var power_offline: bool = false
var current_health: int

# A door that's been told to close only does so once nothing is in its way
var wants_to_close: bool = false
var close_target: Vector2
var moving_to: Vector2

func _ready() -> void:
	closed_pos = door.position
	open_pos = closed_pos + (slide_direction * slide_distance)
	moving_to = closed_pos
	current_health = max_health

	trigger.body_entered.connect(_on_trigger_body_entered)
	trigger.body_exited.connect(_on_trigger_body_exited)

func _can_open(body: Node2D) -> bool:
	return body is CharacterBody2D

# Where the door sits when nobody is in the trigger zone.
func _get_rest_position() -> Vector2:
	return closed_pos.lerp(open_pos, _get_damage_ratio())

func _get_damage_ratio() -> float:
	return 1.0 - (float(current_health) / float(max_health))

# Whether something is holding the door open right now, so damage doesn't move it
func _is_held_open() -> bool:
	return bodies_in_zone > 0

func _can_be_damaged() -> bool:
	return true

# Shot or punched: turns redder, and closes less far, the more it's damaged
func take_damage(amount: int) -> void:
	if power_offline or not _can_be_damaged():
		return
	current_health = clampi(current_health - amount, 0, max_health)
	door.modulate = Color.WHITE.lerp(damaged_color, _get_damage_ratio())
	if not _is_held_open():
		slide_to(_get_rest_position())

func _on_trigger_body_entered(body: Node2D) -> void:
	if power_offline or not _can_open(body):
		return
	bodies_in_zone += 1
	slide_to(open_pos)

func _on_trigger_body_exited(body: Node2D) -> void:
	if power_offline or not _can_open(body):
		return
	bodies_in_zone = max(bodies_in_zone - 1, 0)
	if bodies_in_zone == 0:
		slide_to(_get_rest_position())

# Triggered by the generator when it is destroyed
func on_power_cut() -> void:
	power_offline = true
	slide_to(open_pos)

# Opening happens straight away.
func slide_to(target_pos: Vector2) -> void:
	wants_to_close = target_pos != open_pos
	close_target = target_pos
	if not wants_to_close:
		_move_to(open_pos)

func _physics_process(_delta: float) -> void:
	if not wants_to_close:
		return
	# Backs off again if someone steps in while it's already closing
	var target: Vector2 = open_pos if _is_blocked() else close_target
	if target != moving_to:
		_move_to(target)

# Swooshes open, or shut from open. Damage nudging a shut door doesn't.
func _move_to(target_pos: Vector2) -> void:
	if target_pos != moving_to and (target_pos == open_pos or moving_to == open_pos):
		var sound: AudioStream = open_sound if target_pos == open_pos else close_sound
		if sound != null:
			Sound.play_at(self, door.global_position, sound, SOUND_VOLUME, SOUND_REACH)
	moving_to = target_pos
	if tween:
		tween.kill()
	tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(door, "position", target_pos, slide_duration)

# True if a character or an item on the floor overlaps where the door closes to
func _is_blocked() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = door_shape.shape
	query.transform = global_transform * Transform2D(0, close_target + door_shape.position)
	query.collide_with_areas = true
	query.exclude = [door.get_rid(), trigger.get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if hit.collider is CharacterBody2D or hit.collider is InteractZone:
			return true
	return false
