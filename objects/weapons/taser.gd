class_name Taser

const RANGE := 110.0
const STUN_TIME := 4.0
const WIRE_COLOR := Color(0.85, 0.85, 0.9, 1.0)
const WIRE_GAP := 1.5
const WIRE_FADE := 0.6
const SPARKS := preload("res://objects/effects/stun_sparks.tscn")

# Fires the two darts.
static func fire(shooter: GameCharacter, muzzle: Vector2, direction: Vector2) -> void:
	var from: Vector2 = shooter.global_position + shooter.hand_center_offset
	var query := PhysicsRayQueryParameters2D.create(from, from + direction * RANGE, GameCharacter.BULLET_MASK, [shooter.get_rid()])
	query.hit_from_inside = true
	var hit: Dictionary = shooter.get_world_2d().direct_space_state.intersect_ray(query)
	var end: Vector2 = query.to if hit.is_empty() else hit.position
	var hit_someone: bool = not hit.is_empty() and hit.collider is GameCharacter
	if hit_someone:
		hit.collider.stun(STUN_TIME)

	var level: Node = shooter.get_parent()
	var across: Vector2 = direction.orthogonal() * WIRE_GAP
	for side in [-1, 1]:
		var wire := Line2D.new()
		wire.width = 1.0
		wire.default_color = WIRE_COLOR
		wire.z_index = 2
		wire.points = [muzzle, end + across * side]
		level.add_child(wire)
		var tween: Tween = wire.create_tween()
		tween.tween_property(wire, "modulate:a", 0.0, WIRE_FADE)
		tween.tween_callback(wire.queue_free)
	if hit_someone:
		var burst: CPUParticles2D = SPARKS.instantiate()
		burst.one_shot = true
		burst.explosiveness = 1.0
		burst.amount = 16
		level.add_child(burst)
		burst.global_position = end
		burst.finished.connect(burst.queue_free)
