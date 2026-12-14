class_name Blood

# All the blood and gore. None of it appears with gore turned off (see Settings).

const BURST := preload("res://objects/effects/blood_burst.tscn")
const SPLAT := preload("res://objects/effects/blood_splat.tscn")
const DROP := preload("res://objects/effects/blood_drop.tscn")
const POOL := preload("res://objects/effects/blood_pool.tscn")
const GIB := preload("res://objects/effects/gib.tscn")
const POOL_GROW_TIME := 2.0
const HIT_SPATTER := Vector2i(2, 4)
const HIT_SPATTER_REACH := Vector2(6.0, 22.0)
const HIT_SPATTER_SPREAD := 0.5  # Radians either side of the shot's direction
const DEATH_SPLATS := Vector2i(4, 6)
const DEATH_SPLAT_REACH := 14.0
const EXPLOSION_SPLATS := Vector2i(14, 20)
const EXPLOSION_DROPS := 20
const EXPLOSION_REACH := 60.0
const EXPLOSION_GIBS := Vector2i(6, 9)
const GIB_FLIGHT_TIME := 0.35
const FLOOR_DETAIL_Z := -1

# Sprays blood out of a hit in the direction it was travelling, and leaves a
# splat with spatter behind it on the floor.
static func spawn(level: Node, hit_position: Vector2, direction: Vector2, amount: int = 22) -> void:
	if not Settings.gore:
		return
	spray(level, hit_position, direction, amount)
	var splat: Sprite2D = SPLAT.instantiate()
	_add_decal(level, splat, hit_position + direction * randf_range(2.0, 6.0))
	for i in randi_range(HIT_SPATTER.x, HIT_SPATTER.y):
		var fling: Vector2 = direction.rotated(randf_range(-HIT_SPATTER_SPREAD, HIT_SPATTER_SPREAD))
		drip(level, hit_position + fling * randf_range(HIT_SPATTER_REACH.x, HIT_SPATTER_REACH.y))

static func spray(level: Node, at: Vector2, direction: Vector2, amount: int = 22, spread: float = 40.0) -> void:
	if not Settings.gore:
		return
	var burst: CPUParticles2D = BURST.instantiate()
	burst.direction = direction
	burst.amount = amount
	burst.spread = spread
	level.add_child(burst)
	burst.global_position = at
	burst.emitting = true
	burst.finished.connect(burst.queue_free)

# A few drops on the floor, left by someone who's bleeding
static func drip(level: Node, at: Vector2) -> void:
	if not Settings.gore:
		return
	_add_decal(level, DROP.instantiate(), at)

# A big spray all round, and a pool that spreads out under the body
static func death(level: Node, at: Vector2) -> void:
	if not Settings.gore:
		return
	spray(level, at, Vector2.RIGHT, 60, 180.0)
	var pool: Sprite2D = POOL.instantiate()
	_add_decal(level, pool, at)
	pool.frame = 0
	var tween: Tween = pool.create_tween()
	tween.tween_property(pool, "frame", pool.hframes - 1, POOL_GROW_TIME)
	for i in randi_range(DEATH_SPLATS.x, DEATH_SPLATS.y):
		var offset: Vector2 = Vector2.RIGHT.rotated(randf() * TAU) * randf_range(6.0, DEATH_SPLAT_REACH)
		_add_decal(level, SPLAT.instantiate(), at + offset)

# Someone run over: on top of the usual death pool, blood sprayed everywhere
# (mostly the way they were thrown), splats and drops all round, and gibs flung
# out across the floor
static func explosion(level: Node, at: Vector2, direction: Vector2) -> void:
	if not Settings.gore:
		return
	for i in 4:
		spray(level, at, Vector2.RIGHT.rotated(i * PI / 2), 60, 90.0)
	spray(level, at, direction, 80, 30.0)
	for i in randi_range(EXPLOSION_SPLATS.x, EXPLOSION_SPLATS.y):
		_add_decal(level, SPLAT.instantiate(), at + _scatter(direction))
	for i in EXPLOSION_DROPS:
		drip(level, at + _scatter(direction))
	for i in randi_range(EXPLOSION_GIBS.x, EXPLOSION_GIBS.y):
		_fling_gib(level, at, at + _scatter(direction))

# A random spot round an explosion, smeared out the way it was thrown
static func _scatter(direction: Vector2) -> Vector2:
	var offset: Vector2 = Vector2.RIGHT.rotated(randf() * TAU) * randf_range(4.0, EXPLOSION_REACH)
	return offset + direction * randf_range(0.0, EXPLOSION_REACH * 0.6)

# Flies spinning through the air, then lands and stays on the floor like a splat
static func _fling_gib(level: Node, from: Vector2, to: Vector2) -> void:
	var gib: Sprite2D = GIB.instantiate()
	gib.frame = randi() % gib.hframes
	gib.flip_h = randf() < 0.5
	level.add_child(gib)
	gib.global_position = from
	var tween: Tween = gib.create_tween().set_parallel()
	tween.tween_property(gib, "global_position", to, GIB_FLIGHT_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(gib, "rotation", randf_range(-2.0, 2.0) * TAU, GIB_FLIGHT_TIME)
	tween.chain().tween_callback(func() -> void:
		gib.z_index = FLOOR_DETAIL_Z)

# Places a random variant on the floor detail layer, just above the floor tiles,
# so walls, furniture and people draw over it.
static func _add_decal(level: Node, decal: Sprite2D, at: Vector2) -> void:
	decal.frame = randi() % decal.hframes
	decal.rotation = (randi() % 4) * PI / 2
	decal.flip_h = randf() < 0.5
	decal.z_index = FLOOR_DETAIL_Z
	level.add_child(decal)
	decal.global_position = at
