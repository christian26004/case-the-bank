class_name Search
extends RefCounted

# How guards and police look for a player they can't see: run to where the
# player was last seen, check spots round there for a while, then patrol,
# walking to one random spot on the map after another.

const SEARCH_RADIUS := 60.0
const SEARCH_REPICK := Vector2(1.5, 3.0)  # Seconds before trying somewhere else to look
const SEARCH_TIME := 8.0  # Seconds spent looking round there, once they've reached it
const PATROL_REPICK := 20.0  # Most seconds spent heading anywhere, in case it's out of reach
const PATROL_TRIES := 20

var character: GameCharacter
var searching: bool = false
var reached_last_seen: bool = false
var searching_from: Vector2
var spot: Vector2
var timer: float = 0.0
var time_left: float = 0.0

func _init(searcher: GameCharacter) -> void:
	character = searcher

func stop() -> void:
	searching = false

# At the last known position and looking round it, not yet given up and patrolling
func is_looking_around() -> bool:
	return searching and reached_last_seen and time_left > 0.0

# Steers the character's movement one frame of the search, round last_seen
func update(last_seen: Vector2, delta: float) -> void:
	var movement: Movement = character.movement
	var map: RID = movement.get_navigation_map()  # Security's reaches past keycard doors
	if searching and last_seen != searching_from:
		searching = false
	if not searching:
		searching = true
		searching_from = last_seen
		reached_last_seen = false
		spot = NavigationServer2D.map_get_closest_point(map, last_seen)
		time_left = SEARCH_TIME
		timer = PATROL_REPICK
	timer -= delta
	# Got there, or can't (a locked door in the way): start looking round
	if movement.has_arrived() or timer <= 0.0:
		reached_last_seen = true
	if reached_last_seen:
		time_left -= delta
		if timer <= 0.0 or movement.has_arrived():
			if time_left > 0.0:
				var offset := Vector2.from_angle(randf() * TAU) * randf_range(0.0, SEARCH_RADIUS)
				spot = NavigationServer2D.map_get_closest_point(map, last_seen + offset)
				timer = randf_range(SEARCH_REPICK.x, SEARCH_REPICK.y)
			else:
				spot = _patrol_spot(map)
				timer = PATROL_REPICK
	character.aim_position = spot
	if time_left > 0.0:
		movement.hurry_to(spot)
	else:
		movement.walk_to(spot)

# A random walkable spot inside the level, not out in the out of bounds area the
# map reaches into (see LevelNavigation.OUT_OF_BOUNDS)
func _patrol_spot(map: RID) -> Vector2:
	var level: Rect2 = LevelNavigation.level_bounds(character.get_parent())
	var spot_found: Vector2 = character.global_position
	for i in PATROL_TRIES:
		spot_found = NavigationServer2D.map_get_random_point(map, 1, true)
		if level.has_point(spot_found):
			break
	return spot_found
