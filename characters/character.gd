class_name GameCharacter
extends CharacterBody2D

signal damaged(amount: int)
signal died

@export var speed: float = 60.0
@export var sprint_speed: float = 90.0

@export var max_health: int = 50
@export var hurt_color: Color = Color(1.0, 0.3, 0.3, 1.0)
@export var hurt_hold_duration: float = 0.4
var health: int
var is_dead: bool = false
var hurt_tween: Tween

@export var hand_center_offset: Vector2 = Vector2(0, 0)
@export var hand_spacing: float = 4.0
@export var hand_move_shift: float = 1.5
@export var hand_aim_reach: float = 3.0
@export var head_offset: Vector2 = Vector2(0, 2)

@export var cash_drop: int = 0
# With an NpcRoute added under them, they walk round it in a loop while they've
# nothing else to do (see RouteWalk).
@export var route_pause: float = 1.5  # Seconds they stop at each point
var route_stops: PackedVector2Array

@export var attack_damage: int = 5
@export var attack_reach: float = 6.0
@export var attack_duration: float = 0.12
@export var hands_visible_duration: float = 5.0
var is_attacking: bool = false
var attack_alternate_right: bool = true
var hide_hands_timer: float = 0.0
var drip_timer: float = 0.0
enum Reaction { NONE, FLEE, FIGHT }
var reaction: Reaction = Reaction.NONE
var panic_timer: float = 0.0
var movement: Movement
var punch_cooldown: float = 0.0
var stun_timer: float = 0.0
var stun_sparks: CPUParticles2D
var run_over_direction: Vector2 = Vector2.ZERO
var last_hit_by: Node
# How hard this physics frame's hits pushed them.
var knockback: Vector2 = Vector2.ZERO
var knockback_frame: int = -1
var wound_count: int = 0
var held_sprite: Sprite2D
var view_cone: ViewCone
var route_walk: RouteWalk
var exit_spot: Variant = null
var bushes_in: int = 0
var step_distance: float = 0.0
var floor_layer: TileMapLayer
var current_move_dir: Vector2 = Vector2.ZERO
var is_preview: bool = false
var current_facing_dir: Vector2 = Vector2.DOWN
var current_aim_offset: Vector2 = Vector2.ZERO

var move_input: Vector2 = Vector2.ZERO
var wants_sprint: bool = false
var aim_position: Vector2 = Vector2.ZERO

const CASH := preload("res://objects/cash.tscn")
const BULLET := preload("res://objects/weapons/bullet.tscn")
const DROP_DISTANCE := 18.0
const CASH_DROP_ANGLE := 1.2
const DROP_CLEARANCE := 8.0
const DROP_TRY_STEP := PI / 4
const SCENERY_MASK := 3
const CORPSE_HALF_LENGTH := 15.0
const PUSH_PER_DAMAGE := 0.6  # Pixels a body slides back per point of damage in the killing blow
const MAX_KNOCKBACK := 40.0
const KNOCKBACK_TIME := 0.3  # Seconds the body takes to slide to a stop
const KNOCKBACK_CLEARANCE := 8.0
const SMEAR_STEP := 4.0  # Pixels between the drops of blood it leaves as it slides
const POOL_OFFSET := Vector2(0, 4)

const HIT_RADIUS := 8.0
const BULLET_MASK := 1
const PUNCH_BLOOD := 10

const BLEED_BELOW := 0.75  # Starts dripping blood under this fraction of max health
const DRIP_INTERVAL := Vector2(0.15, 0.5)  # Seconds between drips, quicker the more hurt
const CORPSE_COLOR := Color(0.75, 0.7, 0.7, 1.0)
const WOUNDS := preload("res://assets/effects/wounds.png")
const WOUND_FRAMES := 4
const MAX_WOUNDS := 16
const WOUND_AREA := Rect2(-3, -3, 5, 14)
const WOUND_SPREAD := 0.7  # Fraction of the body, from the top, that wounds land on

const PANIC_DURATION := 5.0  # Seconds a hurt character spends running, restarted by each hit
const CIVILIAN_SIGHT := 140.0
# Civilians who run head off the map; getting away costs the player this much
const ESCAPE_PENALTY := 100
const EXIT_MARGIN := 40.0
const ESCAPED_MARGIN := 12.0
const EXIT_CLEARANCE := 40.0
const FIGHT_CHANCE := 0.5
const FIGHT_DURATION := 10.0  # Seconds a hurt character keeps fighting, restarted by each hit
const FIGHT_COOLDOWN := 0.6  # Seconds between a fighter's punches
const FIGHT_REACH := 12.0
const FIGHT_RANGE := Vector2(20.0, 34.0)

const STUN_COLOR := Color(0.6, 0.85, 1.0, 1.0)
const STUN_JITTER := 0.08  # Radians a stunned character shakes either way
const STUN_SPARKS := preload("res://objects/effects/stun_sparks.tscn")
const HOLD_REACH := 5.0
const STRIDE := 16.0  # Pixels walked per footstep
const SPRINT_STRIDE := 22.0
const FEET := Vector2(0, 12)
const STEP_VOLUME := -16.0
# Floor tiles (atlas coordinates on FloorLayer) and what they sound like
# underfoot. Grass has several looks, so it's checked separately.
const FLOOR_SOUNDS := {Vector2i(0, 2): "wood"}
const BODY_FALL := preload("res://assets/audio/sfx/ui/death.ogg")

const DEFAULT_TEXTURES := {
	"Head": {
		"front": preload("res://assets/characters/head/front.png"),
		"back": preload("res://assets/characters/head/back.png"),
		"left": preload("res://assets/characters/head/left.png"),
		"right": preload("res://assets/characters/head/right.png"),
	},
	"Body": {
		"front": preload("res://assets/characters/shirts/plain/front.png"),
		"back": preload("res://assets/characters/shirts/plain/back.png"),
		"left": preload("res://assets/characters/shirts/plain/left.png"),
		"right": preload("res://assets/characters/shirts/plain/right.png"),
	},
}

# Swapped onto the head when a character dies
const CLOSED_EYES := {
	"front": preload("res://assets/characters/head/closed_eyes/front.png"),
	"back": preload("res://assets/characters/head/closed_eyes/back.png"),
	"left": preload("res://assets/characters/head/closed_eyes/left.png"),
	"right": preload("res://assets/characters/head/closed_eyes/right.png"),
}

var layer_textures: Dictionary = DEFAULT_TEXTURES.duplicate()

@onready var left_hand: Sprite2D = $LeftHand
@onready var right_hand: Sprite2D = $RightHand
@onready var head: Sprite2D = $Head
@onready var body: Sprite2D = $Body

func _ready() -> void:
	health = max_health
	body.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_walk_through_people()
	if _uses_pathfinding():
		movement = Movement.new()
		add_child(movement)
		route_walk = RouteWalk.new(self)
		for child in get_children():
			if child is NpcRoute:
				route_stops = child.stops()
	if _is_civilian() and not is_preview:
		view_cone = ViewCone.new(self, CIVILIAN_SIGHT)
	floor_layer = get_parent().get_node_or_null("FloorLayer") as TileMapLayer

func _uses_pathfinding() -> bool:
	return true

# Customers and staff: they walk their route, run if they see a gun, and run or
# fight back if they're hurt.
func _is_civilian() -> bool:
	return true

# People walk straight through each other rather than shoving and getting stuck.
func _walk_through_people() -> void:
	for other in get_tree().get_nodes_in_group("character"):
		add_collision_exception_with(other)
		other.add_collision_exception_with(self)
	add_to_group("character")

# Each physics frame, decides what the character wants to do.
func _update_controls() -> void:
	var player: GameCharacter = get_tree().get_first_node_in_group("player")
	if reaction == Reaction.FLEE and player != null:
		if view_cone:
			view_cone.spotted = false
		_run_for_exit(player)
		return
	if panic_timer <= 0.0 or player == null:
		var sees_gun: bool = player != null and _sees_gun(player)
		var sees_trespasser: bool = not sees_gun and player != null and _sees_trespasser(player)
		if view_cone:
			view_cone.spotted = sees_gun or sees_trespasser
		if sees_gun:
			_scared_by_gun(player)
		elif sees_trespasser:
			_spooked_by_trespasser(player)
		else:
			_walk_route()
		return
	if view_cone:
		view_cone.spotted = false
	var delta: float = get_physics_process_delta_time()
	panic_timer -= delta
	_fight(player, delta)

# Runs for the nearest way off the map, and once past the edge they're gone and
# the player loses ESCAPE_PENALTY (they'll be telling the police)
func _run_for_exit(player: Variant) -> void:
	var level: Rect2 = LevelNavigation.level_bounds(get_parent())
	if not level.grow(ESCAPED_MARGIN).has_point(global_position):
		player.add_money(-ESCAPE_PENALTY)
		queue_free()
		return
	if exit_spot == null:
		exit_spot = _pick_exit(level, player.global_position)
	movement.hurry_to(exit_spot)

# Just past whichever edge of the level they can reach soonest, preferring a way
# that doesn't run past the player
func _pick_exit(level: Rect2, player_at: Vector2) -> Vector2:
	var map: RID = get_world_2d().navigation_map
	var outside: Rect2 = level.grow(EXIT_MARGIN)
	var here: Vector2 = global_position
	var candidates: Array[Vector2] = [
		Vector2(here.x, outside.position.y), Vector2(here.x, outside.end.y),
		Vector2(outside.position.x, here.y), Vector2(outside.end.x, here.y),
	]
	var best: Vector2 = candidates[0]
	var best_cost: float = INF
	for candidate in candidates:
		var spot: Vector2 = NavigationServer2D.map_get_closest_point(map, candidate)
		if level.grow(ESCAPED_MARGIN).has_point(spot):
			continue
		var path: PackedVector2Array = NavigationServer2D.map_get_path(map, here, spot, true)
		if path.is_empty() or path[path.size() - 1].distance_to(spot) > LevelNavigation.AGENT_RADIUS:
			continue
		var cost: float = 0.0
		for i in range(1, path.size()):
			cost += path[i - 1].distance_to(path[i])
			if path[i].distance_to(player_at) < EXIT_CLEARANCE:
				cost += 10000.0
		if cost < best_cost:
			best = spot
			best_cost = cost
	return best

# Round their route if they have one, otherwise standing where they are
func _walk_route() -> void:
	if route_walk and not route_stops.is_empty():
		route_walk.update(route_stops, get_physics_process_delta_time())
	else:
		movement.stand_still()

# The player in view with a gun in their hand, and not hidden in a bush.
func _sees_gun(player: Variant) -> bool:
	return Items.GUNS.has(player.get_held_item()) and _sees_player(player)

# The player in view somewhere they shouldn't be
func _sees_trespasser(player: Variant) -> bool:
	return player.is_trespassing() and _sees_player(player)

# Only inside their view cone, even right up close, so sneaking up behind someone
# to take them down (see is_unaware_of) doesn't get the player reported first
func _sees_player(player: Variant) -> bool:
	if player.is_dead or not player.is_in_group("player") or player.is_hidden():
		return false
	if not view_cone.covers(player.global_position):
		return false
	return _has_line_of_sight_to(player)

# Runs, and reports it: the player gets a star (if they've none yet), and the
# law knows where they were
func _scared_by_gun(player: Variant) -> void:
	reaction = Reaction.FLEE
	panic()
	player.raise_wanted(Wanted.SAW_GUN)
	player.report_seen()

# Fights or flees like they'd been hurt, and reports it: the law knows where the
# player was, and gets the zone's stars
func _spooked_by_trespasser(player: Variant) -> void:
	panic()
	player.report_seen()

# Walls, shut doors and tall furniture block it; other people and low furniture don't
func _has_line_of_sight_to(target: Node2D) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, target.global_position, BULLET_MASK, [get_rid()])
	while true:
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or hit.collider == target:
			return true
		if not hit.collider is CharacterBody2D:
			return false
		query.exclude += [hit.rid]
	return false

# Chases the player and punches them once close enough
func _fight(player: GameCharacter, delta: float) -> void:
	if player.is_dead:
		panic_timer = 0.0
		movement.stand_still()
		return
	aim_position = player.global_position
	punch_cooldown -= delta
	var gap: Vector2 = player.global_position - global_position
	if absf(gap.x) > FIGHT_RANGE.x or absf(gap.y) > FIGHT_RANGE.y:
		movement.chase(player)
		return
	movement.stand_still()
	if punch_cooldown <= 0.0:
		punch_cooldown = FIGHT_COOLDOWN
		attack()

func panic() -> void:
	if reaction == Reaction.NONE:
		reaction = Reaction.FIGHT if randf() < FIGHT_CHANCE else Reaction.FLEE
		if reaction == Reaction.FIGHT:
			attack_reach = FIGHT_REACH
	panic_timer = FIGHT_DURATION if reaction == Reaction.FIGHT else PANIC_DURATION
	if route_walk:
		route_walk.interrupt()
	if reaction == Reaction.FLEE:
		_start_fleeing()

# Runs once, the moment they decide to run for it
func _start_fleeing() -> void:
	pass

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if is_stunned():
		_update_stun(delta)
		return

	_update_controls()
	if movement:
		movement.update(delta)

	var direction: Vector2 = move_input
	current_move_dir = direction

	if direction.length_squared() > 0:
		direction = direction.normalized()
		var current_speed: float = sprint_speed if wants_sprint else speed
		velocity = direction * current_speed

		if hide_hands_timer <= 0.0:
			face_direction(direction)
	else:
		velocity = Vector2.ZERO

	var was_at: Vector2 = global_position
	move_and_slide()
	_update_footsteps(global_position.distance_to(was_at))

	head.position = head_offset + Vector2(current_facing_dir.x, 0)

# A footstep every stride, sounding like whatever's underfoot
func _update_footsteps(moved: float) -> void:
	if moved <= 0.0:
		step_distance = 0.0
		return
	step_distance += moved
	var stride: float = SPRINT_STRIDE if wants_sprint else STRIDE
	if step_distance < stride:
		return
	step_distance = 0.0
	var sounds: Variant = Sound.FOOTSTEPS.get(_ground())
	if sounds == null:
		return
	var volume: float = _step_volume() + (2.0 if wants_sprint else 0.0)
	Sound.play_at(self, global_position + FEET, sounds, volume, Sound.NEAR)

func _step_volume() -> float:
	return STEP_VOLUME

# "wood", "concrete", "grass" or "bush" (silent), from the FOOTSTEPS sounds
func _ground() -> String:
	if bushes_in > 0:
		return "bush"
	if floor_layer == null:
		return "concrete"
	var cell: Vector2i = floor_layer.local_to_map(floor_layer.to_local(global_position + FEET))
	var coords: Vector2i = floor_layer.get_cell_atlas_coords(cell)
	if FloorLayer.is_grass(coords):
		return "grass"
	return FLOOR_SOUNDS.get(coords, "concrete")

func face_direction(dir: Vector2) -> void:
	if dir == Vector2.ZERO:
		return
	current_facing_dir = dir
	var key := _direction_key(dir)
	_set_hands_behind(key == "back")
	_apply_direction_textures(key)

func _direction_key(dir: Vector2) -> String:
	if abs(dir.x) > abs(dir.y):
		return "right" if dir.x > 0 else "left"
	return "back" if dir.y < 0 else "front"

func _apply_direction_textures(key: String) -> void:
	for layer in layer_textures:
		var sprite := get_node_or_null(layer) as Sprite2D
		if sprite:
			sprite.texture = layer_textures[layer].get(key)

func apply_look(look: Dictionary) -> void:
	layer_textures = DEFAULT_TEXTURES.duplicate()
	var textures: Dictionary = look.get("textures", {})
	for layer in textures:
		layer_textures[layer] = textures[layer]
	var tints: Dictionary = look.get("tints", {})
	for layer in tints:
		var node := get_node_or_null(layer) as CanvasItem
		if node:
			node.self_modulate = tints[layer]
	_apply_direction_textures(_direction_key(current_facing_dir))

# A character draws as one layer (so the level can sort people by height on
# screen), and its parts stack in tree order: hands and anything held go in
# front of the body, or behind it when facing away.
func _set_hands_behind(behind: bool) -> void:
	var body_after_hands: bool = body.get_index() > right_hand.get_index()
	if behind == body_after_hands:
		return
	if behind:
		move_child(body, right_hand.get_index())
	else:
		move_child(body, held_sprite.get_index() if held_sprite else left_hand.get_index())

func _set_hands_visible(hands_visible: bool) -> void:
	left_hand.visible = hands_visible
	right_hand.visible = hands_visible

func _get_vector_to_aim() -> Vector2:
	return aim_position - (global_position + hand_center_offset)

func _get_hand_rest_position(is_right: bool) -> Vector2:
	var side_offset: float = hand_spacing if is_right else -hand_spacing
	var movement_shift: float = current_move_dir.x * hand_move_shift
	return hand_center_offset + current_aim_offset + Vector2(side_offset + movement_shift, 0)

# Sits just before the hands in the tree, so the hands draw over the grip
func _add_held_sprite() -> void:
	held_sprite = Sprite2D.new()
	held_sprite.visible = false
	add_child(held_sprite)
	move_child(held_sprite, left_hand.get_index())

# Turns a point on the held sprite (see Items.HOLD) into a position on the
# character, following the sprite's rotation and flip
func _held_point(point: Vector2) -> Vector2:
	if held_sprite.flip_v:
		point.y = -point.y
	return held_sprite.position + point.rotated(held_sprite.rotation)

# Shows item pointing at the aim with both hands on it, or nothing if item is ""
func _update_held_sprite(item: String, icon: Texture2D) -> void:
	held_sprite.visible = item != ""
	if item == "":
		return

	var aim_dir: Vector2 = _get_vector_to_aim().normalized()
	var hold: Dictionary = Items.HOLD.get(item, {})
	held_sprite.texture = icon
	held_sprite.rotation = aim_dir.angle()
	held_sprite.flip_v = aim_dir.x < 0

	# Place the sprite so its grip lands in front of the character, then put the hands on it
	held_sprite.position = Vector2.ZERO
	var grip_offset: Vector2 = _held_point(hold.get("grip", Vector2.ZERO))
	held_sprite.position = hand_center_offset + aim_dir * HOLD_REACH - grip_offset
	right_hand.position = _held_point(hold.get("grip", Vector2.ZERO))
	left_hand.position = _held_point(hold.get("support", Vector2.ZERO))

func _process(delta: float) -> void:
	if is_dead:
		return
	_update_bleeding(delta)

	if hide_hands_timer > 0.0:
		hide_hands_timer -= delta

		var to_aim: Vector2 = _get_vector_to_aim()
		current_aim_offset = to_aim.limit_length(hand_aim_reach)
		face_direction(to_aim.normalized())

		if hide_hands_timer <= 0.0 and not is_attacking:
			_set_hands_visible(false)
			current_aim_offset = Vector2.ZERO

			if current_move_dir.length_squared() > 0:
				face_direction(current_move_dir.normalized())
			else:
				face_direction(Vector2.DOWN)
	else:
		current_aim_offset = Vector2.ZERO

	# The striking hand is driven by the attack tween.
	if not is_attacking or not attack_alternate_right:
		left_hand.position = _get_hand_rest_position(false)
	if not is_attacking or attack_alternate_right:
		right_hand.position = _get_hand_rest_position(true)

func attack() -> void:
	if is_attacking or is_dead:
		return
	is_attacking = true

	hide_hands_timer = hands_visible_duration
	_set_hands_visible(true)

	var is_right: bool = attack_alternate_right
	var active_hand: Sprite2D = right_hand if is_right else left_hand
	attack_alternate_right = !attack_alternate_right

	var aim_dir: Vector2 = _get_vector_to_aim().normalized()
	face_direction(aim_dir)

	var rest_position: Vector2 = _get_hand_rest_position(is_right)
	var strike_position: Vector2 = rest_position + (aim_dir * attack_reach)

	var tween: Tween = create_tween()
	tween.tween_property(active_hand, "position", strike_position, attack_duration * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func():
		_on_punch()
		_check_hit(active_hand.global_position)
	)
	tween.tween_property(active_hand, "position", rest_position, attack_duration * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	await tween.finished

	is_attacking = false

# Runs as the fist lands, whether or not it hits anything
func _on_punch() -> void:
	Sound.play_at(self, global_position, Sound.SWING, -10.0, Sound.NEAR)

# Runs when a punch lands on a person
func _on_punched_someone() -> void:
	pass

# Runs when a punch lands on something that isn't a person, like a door or an ATM
func _on_punched_something() -> void:
	pass

# Whether a punch landing on collider kills it outright (see Player)
func _can_take_down(_collider: Node) -> bool:
	return false

# Runs when a punch takes someone down
func _on_took_down_someone() -> void:
	pass

# Runs when one of this character's bullets hits a person
func shot_someone() -> void:
	pass

# Fires one shot of gun (see Items.GUNS): a bullet per pellet, each strayed by its spread
func _fire_gun(gun: Dictionary, muzzle: Vector2, aim_dir: Vector2) -> void:
	for i in gun["pellets"]:
		var spread: float = randf_range(-gun["spread"], gun["spread"])
		_fire_shot(muzzle, aim_dir.rotated(spread), gun["damage"])

func _fire_shot(muzzle: Vector2, direction: Vector2, damage: int) -> void:
	# If the muzzle is poking into a wall or right up against someone, the shot
	# lands there instead of spawning a bullet on the far side
	var query := PhysicsRayQueryParameters2D.create(global_position + hand_center_offset, muzzle)
	query.exclude = [get_rid()]
	query.collision_mask = BULLET_MASK
	query.hit_from_inside = true
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var target: Node = damage_collider(hit.collider, damage, self, direction)
		Sound.bullet_hit(self, hit.position, target)
		if target is GameCharacter:
			Blood.spawn(get_parent(), hit.position, direction)
			target.add_wound(hit.position)
			shot_someone()
		return

	var bullet: Node2D = BULLET.instantiate()
	bullet.direction = direction
	bullet.damage = damage
	bullet.shooter = self
	get_parent().add_child(bullet)
	bullet.global_position = muzzle

func _check_hit(hit_position: Vector2) -> void:
	var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state

	var query := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = HIT_RADIUS
	query.shape = circle
	query.transform = Transform2D(0, hit_position)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.exclude = [get_rid()]

	var direction: Vector2 = (hit_position - global_position).normalized()
	var results: Array[Dictionary] = space_state.intersect_shape(query)
	for hit in results:
		var target: Node = hit.collider
		var took_down: bool = _can_take_down(target)
		if took_down:
			target.take_down(direction)
		else:
			target = damage_collider(hit.collider, attack_damage, self, direction)
		if target:
			if target is GameCharacter:
				Sound.play_at(self, hit_position, Sound.PUNCH_HIT, -4.0)
				Blood.spawn(get_parent(), hit_position, direction, PUNCH_BLOOD)
				if took_down:
					_on_took_down_someone()
				else:
					_on_punched_someone()
			else:
				_on_punched_something()
			break

# Damages whatever owns the collider and returns it, or null if it can't be
# damaged.
static func damage_collider(collider: Node, amount: int, attacker: Node = null, direction: Vector2 = Vector2.ZERO) -> Node:
	var target: Node = collider if collider.has_method("take_damage") else collider.get_parent()
	if target and target.has_method("take_damage"):
		if target is GameCharacter:
			target.push(direction * amount * PUSH_PER_DAMAGE)
			if not target.is_dead:
				target.last_hit_by = attacker
		target.take_damage(amount)
		return target
	return null

# A bloody bullet hole on their clothes where they were shot.
func add_wound(hit_position: Vector2) -> void:
	if wound_count >= MAX_WOUNDS or not Settings.gore:
		return
	wound_count += 1
	var wound := Sprite2D.new()
	wound.texture = WOUNDS
	wound.hframes = WOUND_FRAMES
	wound.frame = randi() % WOUND_FRAMES
	wound.flip_h = randf() < 0.5
	# Keeps the side the bullet came in from.
	var spot: Vector2 = body.to_local(hit_position)
	spot.x = clampf(spot.x + randf_range(-1, 1), WOUND_AREA.position.x, WOUND_AREA.end.x)
	spot.y = randf_range(WOUND_AREA.position.y, WOUND_AREA.position.y + WOUND_AREA.size.y * WOUND_SPREAD)
	wound.position = spot.round()
	body.add_child(wound)

func take_damage(amount: int) -> void:
	if is_dead:
		return
	health = max(health - amount, 0)
	damaged.emit(amount)

	modulate = hurt_color
	if hurt_tween:
		hurt_tween.kill()
	hurt_tween = create_tween()
	hurt_tween.tween_interval(hurt_hold_duration)
	hurt_tween.tween_property(self, "modulate", Color.WHITE, 0.2)

	if health <= 0:
		_die()
	else:
		panic()

# Adds to this frame's knockback, starting afresh on a new frame.
func push(force: Vector2) -> void:
	var frame: int = Engine.get_physics_frames()
	if frame != knockback_frame:
		knockback_frame = frame
		knockback = Vector2.ZERO
	knockback += force

func is_stunned() -> bool:
	return stun_timer > 0.0

# Locks the character up for a while: no moving or attacking, shaking and
# flickering with sparks.
func stun(duration: float) -> void:
	if is_dead:
		return
	stun_timer = maxf(stun_timer, duration)
	velocity = Vector2.ZERO
	if stun_sparks == null:
		stun_sparks = STUN_SPARKS.instantiate()
		add_child(stun_sparks)

func _update_stun(delta: float) -> void:
	stun_timer -= delta
	rotation = randf_range(-STUN_JITTER, STUN_JITTER)
	modulate = STUN_COLOR if randi() % 2 == 0 else Color.WHITE
	if not is_stunned():
		_clear_stun()
		panic()

func _clear_stun() -> void:
	stun_timer = 0.0
	rotation = 0.0
	modulate = Color.WHITE
	if stun_sparks:
		stun_sparks.queue_free()
		stun_sparks = null

func _die() -> void:
	is_dead = true
	died.emit()
	_clear_stun()
	if is_instance_valid(last_hit_by) and last_hit_by.has_method("add_kill"):
		last_hit_by.add_kill()
	if held_sprite:
		held_sprite.visible = false
	if cash_drop > 0:
		var cash: Node2D = CASH.instantiate()
		cash.amount = cash_drop
		drop_item(cash, CASH_DROP_ANGLE)
	_on_death()

func drop_item(item: Node2D, angle: float = 0.0) -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player")
	var away: Vector2 = (global_position - player.global_position).normalized()
	item.position = get_parent().to_local(_find_drop_spot(away.rotated(angle)))
	get_parent().add_child.call_deferred(item)

# The first spot DROP_DISTANCE away that has a clear path and room for an item,
# trying the given direction first and then turning further each way.
func _find_drop_spot(direction: Vector2) -> Vector2:
	var tries: int = roundi(TAU / DROP_TRY_STEP)
	for i in tries:
		var turn: float = ceili(i / 2.0) * DROP_TRY_STEP * (1 if i % 2 == 0 else -1)
		var spot: Vector2 = global_position + direction.rotated(turn) * DROP_DISTANCE
		var path_clear: bool = _distance_to_scenery(spot - global_position, DROP_DISTANCE + DROP_CLEARANCE) > DROP_DISTANCE + DROP_CLEARANCE - 0.5
		if path_clear and not _scenery_at(spot, DROP_CLEARANCE):
			return spot
	return global_position

# How far along direction the nearest wall, door or piece of furniture is, up to
# max_distance.
func _distance_to_scenery(direction: Vector2, max_distance: float) -> float:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + direction.normalized() * max_distance, SCENERY_MASK, [get_rid()])
	while true:
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			return max_distance
		if not hit.collider is CharacterBody2D:
			return global_position.distance_to(hit.position)
		query.exclude += [hit.rid]
	return max_distance

func _scenery_at(point: Vector2, radius: float) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	query.shape = circle
	query.transform = Transform2D(0, point)
	query.collision_mask = SCENERY_MASK
	query.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if not hit.collider is CharacterBody2D:
			return true
	return false

# Running from or fighting the player, rather than going about their business
func is_alerted() -> bool:
	return reaction != Reaction.NONE

# Calm, and who is outside their view cone: they don't know who's there
func is_unaware_of(who: Node2D) -> bool:
	if is_dead or is_alerted():
		return false
	return view_cone == null or not view_cone.covers(who.global_position)

# Punched from behind while unaware: killed outright, and nobody's blamed for it
func take_down(direction: Vector2) -> void:
	if is_dead:
		return
	last_hit_by = null
	push(direction * attack_damage * PUSH_PER_DAMAGE)
	health = 0
	_die()

# Hit by a car: killed outright, and blown apart instead of leaving a body
func run_over(direction: Vector2) -> void:
	if is_dead:
		return
	run_over_direction = direction
	last_hit_by = null
	push(direction * MAX_KNOCKBACK)
	health = 0
	_die()

# Run over, they burst apart, or with gore off just fall down like anyone else
func _on_death() -> void:
	if run_over_direction != Vector2.ZERO and Settings.gore:
		Blood.death(get_parent(), global_position + POOL_OFFSET)
		_explode()
	else:
		_become_corpse()

func _explode() -> void:
	Blood.explosion(get_parent(), global_position, run_over_direction)
	queue_free()

# Falls over and stays where it died, out of the way of bullets, doors and people
func _become_corpse() -> void:
	$CollisionShape2D.set_deferred("disabled", true)
	Sound.play_at(self, global_position, BODY_FALL, -4.0)
	if hurt_tween:
		hurt_tween.kill()
	lie_dead(PI / 2 if randf() < 0.5 else -PI / 2)
	_slide_back.call_deferred()
	remove_from_group("npc")

# On its side (turned by turn) with its eyes shut and no hands showing, like a
# body. Also how the title screen shows the player.
func lie_dead(turn: float) -> void:
	is_dead = true
	_set_hands_visible(false)
	modulate = CORPSE_COLOR
	head.texture = CLOSED_EYES[_direction_key(current_facing_dir)]
	rotation = turn
	# Flattened to floor level, so every living character (z 1 and up) draws over
	# it.
	z_index = 0
	for part in find_children("*", "CanvasItem", true, false):
		part.z_index = 0

# Knocked back along the killing blow, smearing blood behind it and stopping
# short of anything solid, then the pool spreads out under where it lands
func _slide_back() -> void:
	var distance: float = minf(knockback.length(), MAX_KNOCKBACK)
	var direction: Vector2 = knockback.normalized()
	if distance > 0.0:
		# Lying down, the body is long side to side and thin top to bottom
		var room: float = KNOCKBACK_CLEARANCE + CORPSE_HALF_LENGTH * absf(direction.x)
		distance = clampf(_distance_to_scenery(direction, distance + room) - room, 0.0, distance)
	var from: Vector2 = global_position
	var to: Vector2 = from + direction * distance
	var smeared: Array[float] = [0.0]
	var tween: Tween = create_tween()
	tween.tween_method(func(t: float) -> void:
		global_position = from.lerp(to, t)
		var travelled: float = distance * t
		if travelled - smeared[0] >= SMEAR_STEP:
			smeared[0] = travelled
			Blood.drip(get_parent(), global_position + POOL_OFFSET),
		0.0, 1.0, KNOCKBACK_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		_shuffle_clear_of_walls()
		Blood.death(get_parent(), global_position + POOL_OFFSET))

# Lying down makes the body much wider than standing, so it shifts sideways just
# enough to keep from poking into a wall or furniture
func _shuffle_clear_of_walls() -> void:
	var reach: float = CORPSE_HALF_LENGTH * 2
	var left: float = _distance_to_scenery(Vector2.LEFT, reach)
	var right: float = _distance_to_scenery(Vector2.RIGHT, reach)
	if left < CORPSE_HALF_LENGTH:
		global_position.x += maxf(minf(CORPSE_HALF_LENGTH - left, right - CORPSE_HALF_LENGTH), 0.0)
	elif right < CORPSE_HALF_LENGTH:
		global_position.x -= maxf(minf(CORPSE_HALF_LENGTH - right, left - CORPSE_HALF_LENGTH), 0.0)

func _update_bleeding(delta: float) -> void:
	var bleed_line: float = max_health * BLEED_BELOW
	if health >= bleed_line:
		return
	drip_timer -= delta
	if drip_timer <= 0.0:
		drip_timer = lerpf(DRIP_INTERVAL.x, DRIP_INTERVAL.y, health / bleed_line)
		Blood.drip(get_parent(), global_position + Vector2(randf_range(-3.0, 3.0), 8.0))
