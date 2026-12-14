class_name Movement
extends NavigationAgent2D

# How every NPC gets around.

enum Mode {
	IDLE,
	WALK,
	HURRY,
	AGGRESSIVE,
	SPOOKED,
}

const ARRIVE_DISTANCE := 3.0
const REPATH_INTERVAL := 0.3  # Seconds between route updates
const REPATH_DISTANCE := 32.0
const STUCK_TIME := 0.4
const STUCK_DISTANCE := 3.0
const SIDESTEP_TIME := 0.5
const UNSTICK_TIME := 0.15
const FLEE_REPICK := Vector2(1.0, 2.0)  # Seconds between picking somewhere new to run to
const FLEE_SWERVE := 0.9  # Radians either side of straight away they'll consider running
const FLEE_DISTANCE := 120.0
const FLEE_TRIES := 8
const FLEE_CLEARANCE := 28.0

var mode: Mode = Mode.IDLE
var spot: Vector2
var target: Node2D
var flee_spot: Vector2
var flee_timer: float = 0.0
var repath_timer: float = 0.0
var stuck_timer: float = 0.0
var stuck_from: Vector2
var last_steer_frame: int = -1
var sidestep_timer: float = 0.0
var sidestep_dir: Vector2

@onready var character: GameCharacter = get_parent()

func _ready() -> void:
	# Small, so they reach each corner of the route before turning, rather than
	# cutting across it into the wall
	path_desired_distance = 2.0
	target_desired_distance = 6.0

func stand_still() -> void:
	mode = Mode.IDLE

func walk_to(where: Vector2) -> void:
	mode = Mode.WALK
	spot = where

func hurry_to(where: Vector2) -> void:
	mode = Mode.HURRY
	spot = where

func chase(who: Node2D) -> void:
	mode = Mode.AGGRESSIVE
	target = who

func flee_from(who: Node2D) -> void:
	if mode != Mode.SPOOKED or target != who:
		flee_timer = 0.0
	mode = Mode.SPOOKED
	target = who

# Picks somewhere new to run to straight away, like after being hit again
func flee_somewhere_new() -> void:
	flee_timer = 0.0

# Steps sideways for a moment, whatever the mode, like to get a clear shot
func step_aside(facing: Vector2, duration: float = SIDESTEP_TIME) -> void:
	sidestep_dir = facing.orthogonal() * (1 if randf() < 0.5 else -1)
	var lands: Vector2 = character.global_position + sidestep_dir * character.sprint_speed * duration
	if _off_map(lands):
		sidestep_dir = -sidestep_dir
	sidestep_timer = duration

func is_stepping_aside() -> bool:
	return sidestep_timer > 0.0

# At the spot, or as close as the route goes.
func has_arrived() -> bool:
	if character.global_position.distance_to(spot) <= ARRIVE_DISTANCE:
		return true
	var routing_to_spot: bool = (mode == Mode.WALK or mode == Mode.HURRY) and target_position.distance_to(spot) < 1.0
	return routing_to_spot and is_navigation_finished()

# Run by the character every physics frame, after it's picked a mode: sets its
# move_input and wants_sprint
func update(delta: float) -> void:
	character.wants_sprint = mode != Mode.WALK
	if sidestep_timer > 0.0:
		sidestep_timer -= delta
		character.move_input = sidestep_dir
		return
	match mode:
		Mode.IDLE:
			character.move_input = Vector2.ZERO
		Mode.WALK, Mode.HURRY:
			_head_for(spot)
		Mode.AGGRESSIVE:
			if is_instance_valid(target):
				_head_for(target.global_position)
			else:
				character.move_input = Vector2.ZERO
		Mode.SPOOKED:
			flee_timer -= delta
			if flee_timer <= 0.0 or character.global_position.distance_to(flee_spot) < 8.0:
				flee_timer = randf_range(FLEE_REPICK.x, FLEE_REPICK.y)
				flee_spot = _pick_flee_spot()
			_head_for(flee_spot)

func _head_for(where: Vector2) -> void:
	if character.global_position.distance_to(where) <= ARRIVE_DISTANCE:
		character.move_input = Vector2.ZERO
		return
	repath_timer -= get_physics_process_delta_time()
	if repath_timer <= 0.0 or target_position.distance_to(where) > REPATH_DISTANCE:
		repath_timer = REPATH_INTERVAL
		target_position = where
	var next: Vector2 = get_next_path_position()
	if not _has_map():
		next = where
	elif is_navigation_finished() or next.distance_to(character.global_position) < 0.5:
		character.move_input = Vector2.ZERO
		return
	_steer(character.global_position.direction_to(next))

# Walks in direction, and steps aside if they've stopped getting anywhere
func _steer(direction: Vector2) -> void:
	var frame: int = Engine.get_physics_frames()
	if last_steer_frame != frame - 1:
		# Just set off again after standing still, so start timing afresh
		stuck_timer = 0.0
		stuck_from = character.global_position
	last_steer_frame = frame
	character.move_input = direction
	stuck_timer += get_physics_process_delta_time()
	if stuck_timer >= STUCK_TIME:
		if character.global_position.distance_to(stuck_from) < STUCK_DISTANCE:
			step_aside(direction, UNSTICK_TIME)
		stuck_timer = 0.0
		stuck_from = character.global_position

# Of a few walkable spots roughly away from the target, the one furthest from
# them, skipping any whose route runs past them
func _pick_flee_spot() -> Vector2:
	var from: Vector2 = character.global_position
	var threat: Vector2 = target.global_position if is_instance_valid(target) else from
	var away: Vector2 = threat.direction_to(from)
	if away == Vector2.ZERO:
		away = Vector2.RIGHT.rotated(randf() * TAU)
	var best: Vector2 = from + away * FLEE_DISTANCE
	var best_gap: float = -1.0
	if not _has_map():
		return best
	var map: RID = get_navigation_map()
	best = NavigationServer2D.map_get_closest_point(map, best)
	for i in FLEE_TRIES:
		var dir: Vector2 = away.rotated(randf_range(-FLEE_SWERVE, FLEE_SWERVE))
		var candidate: Vector2 = NavigationServer2D.map_get_closest_point(map, from + dir * FLEE_DISTANCE)
		if candidate.distance_to(from) < FLEE_DISTANCE / 4:
			continue
		var path: PackedVector2Array = NavigationServer2D.map_get_path(map, from, candidate, true)
		var passes_threat: bool = false
		for point in path.slice(1):
			if point.distance_to(threat) < FLEE_CLEARANCE:
				passes_threat = true
				break
		var gap: float = candidate.distance_to(threat)
		if not path.is_empty() and not passes_threat and gap > best_gap:
			best = candidate
			best_gap = gap
	return best

func _has_map() -> bool:
	return not NavigationServer2D.map_get_regions(get_navigation_map()).is_empty()

func _off_map(point: Vector2) -> bool:
	if not _has_map():
		return false
	return NavigationServer2D.map_get_closest_point(get_navigation_map(), point).distance_to(point) > LevelNavigation.AGENT_RADIUS
