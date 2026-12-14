class_name Police
extends Staff

# Sent in by PoliceDispatch once the player has 2 stars.

const SIGHT_RANGE := 250.0
# How close they get before opening fire with each gun
const SHOOT_RANGE := {"pistol": 150.0, "shotgun": 80.0, "assault_rifle": 190.0}
const AIM_TIME := 0.6  # Seconds lining up once they get a clear shot, a moment to duck
const AIM_MISS := 0.12  # Radians either side of the player a shot can stray, on top of the gun's spread
const BURST := 4
const BURST_PAUSE := 0.7
const SHOT_VOICES := 3
const RELOAD_SOUND := preload("res://assets/audio/sfx/guns/gun_reload.ogg")
const FIND_RANGE := 24.0

@export var sees_hidden: bool = false
@export var bush_find_range: float = 48.0

var gun: String = "pistol"
var ammo: int = 0
var shot_cooldown: float = 0.0
var reload_timer: float = 0.0
var aim_timer: float = AIM_TIME
var burst_count: int = 0
var shot_sound: AudioStreamPlayer2D
var reload_sound: AudioStreamPlayer2D
var search: Search

func set_gun(gun_name: String) -> void:
	gun = gun_name
	drop_scene = load("res://objects/weapons/%s.tscn" % gun)

func _ready() -> void:
	super._ready()
	add_to_group("police")
	ammo = Items.GUNS[gun]["magazine"]
	_add_held_sprite()
	held_sprite.texture = load("res://assets/weapons/%s.png" % gun)
	shot_sound = _add_sound_player(Items.GUNS[gun].get("sound"), SHOT_VOICES)
	reload_sound = _add_sound_player(RELOAD_SOUND)
	view_cone = ViewCone.new(self, SIGHT_RANGE)
	search = Search.new(self)
	AlertIcon.new(self, view_cone, search)
	LevelNavigation.join_security(self)

func _is_civilian() -> bool:
	return false

# Always after the player
func is_alerted() -> bool:
	return true

func _add_sound_player(stream: AudioStream, voices: int = 1) -> AudioStreamPlayer2D:
	var sound := AudioStreamPlayer2D.new()
	sound.stream = stream
	sound.bus = Sound.BUS
	sound.max_polyphony = voices
	add_child(sound)
	return sound

# Getting hurt or tased doesn't change anything: they're already after the player
func panic() -> void:
	pass

func _update_controls() -> void:
	var player: Player = get_tree().get_first_node_in_group("player")
	if player == null or player.is_dead:
		view_cone.spotted = false
		movement.stand_still()
		return
	var delta: float = get_physics_process_delta_time()
	shot_cooldown -= delta
	_update_reload(delta)

	var distance: float = global_position.distance_to(player.global_position)
	var sees: bool = _can_see(player)
	var spotted: bool = sees
	if player.is_hidden() and not sees_hidden:
		spotted = distance <= bush_find_range and _has_line_of_sight(player)
	view_cone.spotted = spotted and sees
	if not spotted:
		aim_timer = AIM_TIME
		search.update(player.last_known_position, delta)
		return
	search.stop()
	player.report_seen()
	aim_position = player.global_position

	var in_range: bool = distance <= SHOOT_RANGE[gun]
	if in_range and sees and _has_clear_shot(player):
		movement.stand_still()
		aim_timer -= delta
		if aim_timer <= 0.0:
			_shoot(player)
		return
	if not sees:
		aim_timer = AIM_TIME
	if in_range and sees:
		# Someone's in the way: step aside for a clear shot
		movement.stand_still()
		if not movement.is_stepping_aside():
			movement.step_aside(global_position.direction_to(player.global_position))
		return
	movement.chase(player)

# Within their view cone (or right next to them).
func _can_see(player: GameCharacter) -> bool:
	var distance: float = global_position.distance_to(player.global_position)
	if distance > SIGHT_RANGE:
		return false
	if distance > FIND_RANGE and not view_cone.covers(player.global_position):
		return false
	return _has_line_of_sight(player)

func _has_line_of_sight(player: GameCharacter) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, player.global_position, BULLET_MASK, [get_rid()])
	while true:
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or hit.collider == player:
			return true
		if not hit.collider is CharacterBody2D:
			return false
		query.exclude += [hit.rid]
	return false

# Like seeing them, but with nobody else in the way either, so they hold fire
# rather than shoot through a bystander or another officer
func _has_clear_shot(player: GameCharacter) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, player.global_position, BULLET_MASK, [get_rid()])
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.collider == player

func _shoot(player: GameCharacter) -> void:
	if reload_timer > 0.0 or shot_cooldown > 0.0:
		return
	if ammo <= 0:
		_start_reload()
		return
	var stats: Dictionary = Items.GUNS[gun]
	ammo -= 1
	shot_cooldown = stats["cooldown"]
	if stats["automatic"]:
		burst_count += 1
		if burst_count >= BURST:
			burst_count = 0
			shot_cooldown = BURST_PAUSE
	var aim_dir: Vector2 = global_position.direction_to(player.global_position).rotated(randf_range(-AIM_MISS, AIM_MISS))
	var muzzle: Vector2 = to_global(_held_point(Items.HOLD[gun]["muzzle"]))
	_fire_gun(stats, muzzle, aim_dir)
	shot_sound.play()
	if ammo == 0:
		_start_reload()

func _start_reload() -> void:
	reload_timer = Items.GUNS[gun]["reload_time"]
	reload_sound.play()

func _update_reload(delta: float) -> void:
	if reload_timer <= 0.0:
		return
	reload_timer -= delta
	if reload_timer <= 0.0:
		ammo = Items.GUNS[gun]["magazine"]

func _process(delta: float) -> void:
	if is_dead:
		return
	# Gun out and pointed at the player the whole time
	hide_hands_timer = hands_visible_duration
	_set_hands_visible(true)
	super._process(delta)
	_update_held_sprite(gun, held_sprite.texture)
