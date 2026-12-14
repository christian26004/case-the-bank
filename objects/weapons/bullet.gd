extends Node2D

@export var speed: float = 500.0
@export var max_distance: float = 250.0

var direction: Vector2 = Vector2.RIGHT
var damage: int = 0
var shooter: GameCharacter
var travelled: float = 0.0
var passes_police: bool = false

func _ready() -> void:
	rotation = direction.angle()
	passes_police = shooter.is_in_group("police")

# Casts a ray over each frame's movement, so fast bullets can't skip through thin walls
func _physics_process(delta: float) -> void:
	var step: Vector2 = direction * speed * delta
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + step)
	query.exclude = [shooter.get_rid()] if is_instance_valid(shooter) else []
	query.collision_mask = GameCharacter.BULLET_MASK
	# People overlap (they walk through each other), so a shot can start inside
	# someone, like one standing right above or below the shooter.
	query.hit_from_inside = true
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	while passes_police and not hit.is_empty() and hit.collider.is_in_group("police"):
		query.exclude += [hit.rid]
		hit = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var attacker: GameCharacter = shooter if is_instance_valid(shooter) else null
		var target: Node = GameCharacter.damage_collider(hit.collider, damage, attacker, direction)
		Sound.bullet_hit(self, hit.position, target)
		if target is GameCharacter:
			Blood.spawn(get_parent(), hit.position, direction)
			target.add_wound(hit.position)
			if attacker:
				attacker.shot_someone()
		queue_free()
		return

	global_position += step
	travelled += step.length()
	if travelled >= max_distance:
		queue_free()
