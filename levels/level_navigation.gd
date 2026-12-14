class_name LevelNavigation
extends Node

# The map of where people can walk, which every character follows to find their
# way round walls (see GameCharacter._go_to).

const AGENT_RADIUS := 6.0
const WALK_MASK := 3
# How far the map reaches past the edge of the level, so police can walk in from
# PoliceSpawns placed out there.
const OUT_OF_BOUNDS := 300.0
# Characters are 28 tall but only 10 wide, so on top of AGENT_RADIUS paths keep
# more room above and below things.
const EXTRA_ABOVE_THINGS := 8.0
const EXTRA_BELOW_THINGS := 7.0
const STRETCH_STEP := 3.0  # Most pixels between the stacked copies that stretch each obstacle

var region: NavigationRegion2D

func _ready() -> void:
	_build.call_deferred()

# Bakes a navigation map of the level's floor and the out of bounds area round
# it, with walls, furniture and locked doors cut out.
func _build() -> void:
	var level: Node = get_parent().get_parent()
	var bounds: Rect2 = level_bounds(level)
	if not bounds.has_area():
		return
	bounds = bounds.grow(OUT_OF_BOUNDS)
	var polygon := NavigationPolygon.new()
	polygon.agent_radius = AGENT_RADIUS
	polygon.parsed_geometry_type = NavigationPolygon.PARSED_GEOMETRY_STATIC_COLLIDERS
	polygon.parsed_collision_mask = WALK_MASK
	polygon.add_outline(PackedVector2Array([
		bounds.position, Vector2(bounds.end.x, bounds.position.y),
		bounds.end, Vector2(bounds.position.x, bounds.end.y),
	]))

	var open_doors: Array[StaticBody2D] = []
	for door in level.find_children("*", "Node2D", true, false):
		if door is Door and not door is LockedDoor:
			open_doors.append(door.door)
	var layers: Array[int] = []
	for body in open_doors:
		layers.append(body.collision_layer)
		body.collision_layer = 0
	var source := NavigationMeshSourceGeometryData2D.new()
	NavigationServer2D.parse_source_geometry_data(polygon, source, level)
	for i in open_doors.size():
		open_doors[i].collision_layer = layers[i]
	_stretch_obstacles(source)

	NavigationServer2D.bake_from_source_geometry_data(polygon, source)
	region = NavigationRegion2D.new()
	region.navigation_polygon = polygon
	level.add_child(region)
	region.global_transform = Transform2D.IDENTITY

# Stretches every obstacle up by EXTRA_ABOVE_THINGS and down by
# EXTRA_BELOW_THINGS, by stacking shifted copies of it, which the bake merges
# back into one shape
func _stretch_obstacles(source: NavigationMeshSourceGeometryData2D) -> void:
	var stretched: Array[PackedVector2Array] = []
	var shifts: Array[float] = [0.0]
	for extra: float in [-EXTRA_ABOVE_THINGS, EXTRA_BELOW_THINGS]:
		var steps: int = ceili(absf(extra) / STRETCH_STEP)
		for i in range(1, steps + 1):
			shifts.append(extra * i / steps)
	for outline in source.get_obstruction_outlines():
		for shift in shifts:
			stretched.append(Transform2D(0.0, Vector2(0, shift)) * outline)
	source.set_obstruction_outlines(stretched)

# Everything the level's tile layers cover, in world space
static func level_bounds(level: Node) -> Rect2:
	var bounds := Rect2()
	for layer in level.find_children("*", "TileMapLayer", true, false):
		var used: Rect2i = layer.get_used_rect()
		if not used.has_area():
			continue
		var half_tile: Vector2 = Vector2(layer.tile_set.tile_size) / 2
		var top_left: Vector2 = layer.to_global(layer.map_to_local(used.position) - half_tile)
		var bottom_right: Vector2 = layer.to_global(layer.map_to_local(used.end) - half_tile)
		var rect := Rect2(top_left, bottom_right - top_left)
		bounds = rect if not bounds.has_area() else bounds.merge(rect)
	return bounds
