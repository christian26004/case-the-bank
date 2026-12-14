class_name Guard
extends Staff

# Stands at their post until they see the player up to something (a gun out, or
# shooting or punching just now) or already wanted, or get hurt.

const TASER_ICON := preload("res://assets/weapons/taser.png")
const HANDCUFFS_ICON := preload("res://assets/weapons/handcuffs.png")
const SIGHT_RANGE := 170.0
const FIND_RANGE := 24.0
const TASE_RANGE := 80.0
const AIM_TIME := 0.5  # Seconds lining up a shot before firing, a moment to dodge
const TASE_MISS := 0.08  # Radians either side of the player a shot can stray
const CUFF_RANGE := Vector2(16.0, 30.0)
const CUFF_TIME := 0.6

var hostile: bool = false
var post: Vector2
@export var post_facing: Vector2 = Vector2.DOWN
var search: Search
var aim_timer: float = AIM_TIME
var taser_cooldown: float = 0.0
var cuff_timer: float = 0.0
var held_item: String = ""  # "taser", "handcuffs" or "" for empty hands

func _ready() -> void:
	super._ready()
	add_to_group("guard")
	post = global_position
	face_direction(post_facing)
	view_cone = ViewCone.new(self, SIGHT_RANGE)
	search = Search.new(self)
	AlertIcon.new(self, view_cone, search)
	LevelNavigation.join_security(self)
	_add_held_sprite()

func _is_civilian() -> bool:
	return false

func is_alerted() -> bool:
	return hostile

# Hurt, or coming round from a taser: never flees or fights, just goes after the player
func panic() -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player")
	if player:
		_alert()

func _alert() -> void:
	var player: Player = get_tree().get_first_node_in_group("player")
	if player:
		player.raise_wanted(Wanted.CAUGHT)
	hostile = true
	route_walk.interrupt()
	if player:
		player.report_seen()

func _update_controls() -> void:
	var player: Player = get_tree().get_first_node_in_group("player")
	if player == null or player.is_dead:
		view_cone.spotted = false
		movement.stand_still()
		return
	var delta: float = get_physics_process_delta_time()
	taser_cooldown -= delta
	var sees: bool = _can_see(player)
	view_cone.spotted = sees and hostile

	if cuff_timer > 0.0:
		movement.stand_still()
		aim_position = player.global_position
		cuff_timer -= delta
		if cuff_timer <= 0.0:
			player.arrest()
			held_item = ""
		return

	if not hostile:
		if sees and (player.is_acting_suspicious() or player.is_trespassing() or player.wanted_level > 0):
			_alert()
		elif player.wanted_level > 0:
			search.update(player.last_known_position, delta)
			return
		else:
			_back_to_post()
			return

	if sees:
		player.report_seen()
		search.stop()
	aim_position = player.last_known_position
	held_item = "taser"
	var gap: Vector2 = player.global_position - global_position

	# Down and twitching: run up and cuff them before they come round
	if sees and player.is_stunned():
		aim_timer = AIM_TIME
		held_item = "handcuffs"
		if absf(gap.x) <= CUFF_RANGE.x and absf(gap.y) <= CUFF_RANGE.y:
			movement.stand_still()
			_start_cuffing(player)
		else:
			movement.chase(player)
		return

	# In range: stand still, line up the shot, then fire
	if sees and gap.length() <= TASE_RANGE:
		movement.stand_still()
		aim_timer -= delta
		if aim_timer <= 0.0 and taser_cooldown <= 0.0:
			_tase(gap.normalized())
		return

	aim_timer = AIM_TIME
	if sees:
		movement.chase(player)
	else:
		search.update(player.last_known_position, delta)

# Walks their route if they have one, otherwise stands at their post facing post_facing
func _back_to_post() -> void:
	if not route_stops.is_empty():
		route_walk.update(route_stops, get_physics_process_delta_time())
		return
	movement.walk_to(post)
	if movement.has_arrived():
		movement.stand_still()
		if not hostile:
			face_direction(post_facing)

# A clear line to the player within their view cone.
func _can_see(player: GameCharacter) -> bool:
	var distance: float = global_position.distance_to(player.global_position)
	if distance > SIGHT_RANGE:
		return false
	if distance > FIND_RANGE and not view_cone.covers(player.global_position):
		return false
	if player is Player and player.is_hidden() and distance > FIND_RANGE:
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position, player.global_position, BULLET_MASK, [get_rid()])
	while true:
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or hit.collider == player:
			return true
		if not hit.collider is CharacterBody2D:
			return false
		query.exclude += [hit.rid]
	return false

func _tase(direction: Vector2) -> void:
	var taser: Dictionary = Items.GUNS["taser"]
	taser_cooldown = taser["cooldown"] + taser["reload_time"]
	var aim_dir: Vector2 = direction.rotated(randf_range(-TASE_MISS, TASE_MISS))
	var muzzle: Vector2 = to_global(_held_point(Items.HOLD["taser"]["muzzle"]))
	Taser.fire(self, muzzle, aim_dir)

# Keeps the player stunned while the cuffs go on, so they can't slip away
func _start_cuffing(player: GameCharacter) -> void:
	cuff_timer = CUFF_TIME
	player.stun(CUFF_TIME + 0.2)

func _process(delta: float) -> void:
	if is_dead:
		return
	if held_item != "":
		# Taser or cuffs out and pointed at the player while they're after them
		hide_hands_timer = hands_visible_duration
		_set_hands_visible(true)
	super._process(delta)
	_update_held_sprite(held_item, HANDCUFFS_ICON if held_item == "handcuffs" else TASER_ICON)
