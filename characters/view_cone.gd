class_name ViewCone
extends Node2D

# What a guard, officer, civilian or security camera can see: a wedge in front
# of them, the way they're facing, out to their sight range.

const ANGLE := 90.0  # Degrees across the wedge
const COLOR := Color(1.0, 0.95, 0.7, 0.07)
const SPOTTED_COLOR := Color(1.0, 0.15, 0.1, 0.12)
const RAYS := 28
const WALL_MASK := 1
const FLOOR_Z := -1

var character: Node2D
var sight_range: float
var half_angle: float
var spotted: bool = false
var outline: PackedVector2Array

func _init(owner_character: Node2D, range_: float, angle_degrees: float = ANGLE) -> void:
	character = owner_character
	sight_range = range_
	half_angle = deg_to_rad(angle_degrees) / 2.0
	z_index = FLOOR_Z
	# Added once the level has finished setting up, and gone with the character
	owner_character.get_parent().add_child.call_deferred(self)
	owner_character.tree_exiting.connect(queue_free)

func facing() -> Vector2:
	return character.current_facing_dir.normalized()

# Whether point is in the wedge.
func covers(point: Vector2) -> bool:
	var to_point: Vector2 = point - character.global_position
	if to_point.length() > sight_range:
		return false
	return absf(facing().angle_to(to_point)) <= half_angle

# The wedge's outline is traced with rays, which are only safe to cast here
func _physics_process(_delta: float) -> void:
	global_position = character.global_position
	# Hidden unless turned on in the options; covers() works the same either way
	visible = Settings.show_view_cones and not character.is_dead
	if not visible:
		return
	outline = PackedVector2Array([Vector2.ZERO])
	var start: float = facing().angle() - half_angle
	for i in RAYS + 1:
		var direction := Vector2.from_angle(start + half_angle * 2.0 * i / RAYS)
		outline.append(to_local(_ray_end(global_position + direction * sight_range)))
	queue_redraw()

# Where a ray towards end stops on a wall, passing through people
func _ray_end(end: Vector2) -> Vector2:
	var query := PhysicsRayQueryParameters2D.create(global_position, end, WALL_MASK, [character.get_rid()])
	while true:
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return end
		if not hit.collider is CharacterBody2D:
			return hit.position
		query.exclude += [hit.rid]
	return end

func _draw() -> void:
	if outline.size() >= 3:
		draw_colored_polygon(outline, SPOTTED_COLOR if spotted else COLOR)
