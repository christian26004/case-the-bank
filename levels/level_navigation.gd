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

# Security (guards and police) have their own map, the same but with keycard
# doors open, since they can go through those (see KeycardDoor). It's null
# until the level's built.
static var security_map: RID

var region: NavigationRegion2D
var security_region: RID

func _ready() -> void:
	_build.call_deferred()

func _exit_tree() -> void:
	if security_region.is_valid():
		NavigationServer2D.free_rid(security_region)
	if security_map.is_valid():
		NavigationServer2D.free_rid(security_map)
	security_map = RID()

# Bakes a navigation map of the level's floor and the out of bounds area round
# it, with walls, furniture and locked doors cut out, and security's copy
# with the keycard doors left open
func _build() -> void:
	var level: Node = get_parent().get_parent()
	var bounds: Rect2 = level_bounds(level)
	if not bounds.has_area():
		return
	bounds = bounds.grow(OUT_OF_BOUNDS)
	var doors: Array = level.find_children("*", "Node2D", true, false).filter(func(n: Node) -> bool: return n is Door)

	region = NavigationRegion2D.new()
	region.navigation_polygon = _bake(level, bounds, doors.filter(func(d: Door) -> bool: return not d is LockedDoor))
	level.add_child(region)
	region.global_transform = Transform2D.IDENTITY

	var world_map: RID = level.get_viewport().world_2d.navigation_map
	security_map = NavigationServer2D.map_create()
	NavigationServer2D.map_set_cell_size(security_map, NavigationServer2D.map_get_cell_size(world_map))
	NavigationServer2D.map_set_edge_connection_margin(security_map, NavigationServer2D.map_get_edge_connection_margin(world_map))
	NavigationServer2D.map_set_merge_rasterizer_cell_scale(security_map, NavigationServer2D.map_get_merge_rasterizer_cell_scale(world_map))
	NavigationServer2D.map_set_active(security_map, true)
	security_region = NavigationServer2D.region_create()
	NavigationServer2D.region_set_map(security_region, security_map)
	NavigationServer2D.region_set_transform(security_region, Transform2D.IDENTITY)
	NavigationServer2D.region_set_navigation_polygon(security_region,
		_bake(level, bounds, doors.filter(func(d: Door) -> bool: return not d is LockedDoor or d is KeycardDoor)))
	for member in get_tree().get_nodes_in_group("security"):
		member.movement.set_navigation_map(security_map)

# Guards and police: keycard doors open for them (see KeycardDoor), and they
# find their way through on the security map once it's built
static func join_security(character: GameCharacter) -> void:
	character.add_to_group("security")
	if security_map.is_valid():
		character.movement.set_navigation_map(security_map)

# A map of bounds with everything solid cut out, apart from open_doors
func _bake(level: Node, bounds: Rect2, open_doors: Array) -> NavigationPolygon:
	var polygon := NavigationPolygon.new()
	polygon.agent_radius = AGENT_RADIUS
	polygon.parsed_geometry_type = NavigationPolygon.PARSED_GEOMETRY_STATIC_COLLIDERS
	polygon.parsed_collision_mask = WALK_MASK
	polygon.add_outline(PackedVector2Array([
		bounds.position, Vector2(bounds.end.x, bounds.position.y),
		bounds.end, Vector2(bounds.position.x, bounds.end.y),
	]))

	var layers: Array[int] = []
	for door in open_doors:
		layers.append(door.door.collision_layer)
		door.door.collision_layer = 0
	var source := NavigationMeshSourceGeometryData2D.new()
	NavigationServer2D.parse_source_geometry_data(polygon, source, level)
	for i in open_doors.size():
		open_doors[i].door.collision_layer = layers[i]
	_stretch_obstacles(source)
	NavigationServer2D.bake_from_source_geometry_data(polygon, source)
	return polygon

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
