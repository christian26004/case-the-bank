@tool
class_name SecurityCamera
extends StaticBody2D

# A camera on the wall that sweeps from side to side.

const SPOTTED_SOUND := preload("res://assets/audio/sfx/ui/alert.ogg")
const SPARKS := preload("res://objects/effects/stun_sparks.tscn")
const EDITOR_COLOR := Color(1.0, 0.85, 0.3, 0.15)
const EDITOR_EDGE := Color(1.0, 0.85, 0.3, 0.6)
const CONE_ANGLE := 60.0  # Degrees across what it sees at any moment

@export var sweep_angle: float = 90.0:  # Degrees it turns through, side to side
	set(value):
		sweep_angle = value
		queue_redraw()
@export var sweep_time: float = 3.0  # Seconds to turn from one side to the other
@export var pause_time: float = 1.0  # Seconds it holds at each side
@export var sight_range: float = 160.0:
	set(value):
		sight_range = value
		queue_redraw()

var current_facing_dir: Vector2 = Vector2.RIGHT
var is_dead: bool = false
var is_broken: bool = false  # Shot, rather than just switched off
var view_cone: ViewCone
var time: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group("security_camera")
	time = randf() * _cycle()
	view_cone = ViewCone.new(self, sight_range, CONE_ANGLE)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or is_dead:
		return
	time += delta
	var turn: float = _sweep_offset()
	sprite.rotation = turn
	current_facing_dir = Vector2.from_angle(global_rotation + turn)
	_watch()

func _cycle() -> float:
	return 2.0 * (sweep_time + pause_time)

# How far it's turned from the middle of its sweep right now, in radians: easing
# across to one side, holding, then back across to the other
func _sweep_offset() -> float:
	var half: float = deg_to_rad(sweep_angle) / 2.0
	var leg: float = sweep_time + pause_time
	var in_cycle: float = fmod(time, _cycle())
	var going_back: bool = in_cycle >= leg
	var progress: float = clampf((in_cycle - (leg if going_back else 0.0)) / maxf(sweep_time, 0.01), 0.0, 1.0)
	var from: float = half if going_back else -half
	return lerpf(from, -from, smoothstep(0.0, 1.0, progress))

func _watch() -> void:
	var player: Player = get_tree().get_first_node_in_group("player")
	var sees: bool = player != null and not player.is_dead and _can_see(player)
	var caught: bool = sees and (player.is_acting_suspicious() or player.is_trespassing() or player.wanted_level > 0)
	if caught:
		if not view_cone.spotted:
			Sound.play_at(self, global_position, SPOTTED_SOUND, -8.0)
		if player.is_acting_suspicious():
			player.raise_wanted(Wanted.ON_CAMERA)
		player.report_seen()
	view_cone.spotted = caught

# In its view, not hiding in a bush, and nothing solid in between.
func _can_see(player: Player) -> bool:
	if not view_cone.covers(player.global_position) or player.is_hidden():
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position, player.global_position, GameCharacter.BULLET_MASK, [get_rid()])
	while true:
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or hit.collider == player:
			return true
		if not hit.collider is CharacterBody2D:
			return false
		query.exclude += [hit.rid]
	return false

# Any hit breaks it: it sparks, goes dark and stops watching. One that's already
# off from a power cut just looks broken, with no power left to spark.
func take_damage(_amount: int) -> void:
	if is_broken:
		return
	is_broken = true
	sprite.frame = 1
	if is_dead:
		return
	_shut_down()
	var sparks: CPUParticles2D = SPARKS.instantiate()
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = 16
	get_parent().add_child(sparks)
	sparks.global_position = sprite.global_position + Vector2.from_angle(global_rotation + sprite.rotation) * 8.0
	sparks.finished.connect(sparks.queue_free)

# Triggered by the generator when it is destroyed: stops watching but still
# looks intact
func on_power_cut() -> void:
	if not is_dead:
		_shut_down()

func _shut_down() -> void:
	is_dead = true
	view_cone.spotted = false

# In the editor: the whole area it sweeps over, and its two furthest edges
func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var half: float = deg_to_rad(sweep_angle + CONE_ANGLE) / 2.0
	var points := PackedVector2Array([Vector2.ZERO])
	var steps: int = 24
	for i in steps + 1:
		points.append(Vector2.from_angle(-half + 2.0 * half * i / steps) * sight_range)
	draw_colored_polygon(points, EDITOR_COLOR)
	draw_line(Vector2.ZERO, points[1], EDITOR_EDGE, 1.0)
	draw_line(Vector2.ZERO, points[-1], EDITOR_EDGE, 1.0)
	draw_polyline(points.slice(1), EDITOR_EDGE, 1.0)
