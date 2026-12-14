class_name RouteWalk
extends RefCounted

# Walks a character round their route: the stops of the NpcRoute under them in
# the level (see GameCharacter.route_stops).

var character: GameCharacter
var index: int = -1
var wait: float = 0.0

func _init(walker: GameCharacter) -> void:
	character = walker

# Steers the character one frame along their route
func update(stops: PackedVector2Array, delta: float) -> void:
	if stops.is_empty():
		character.movement.stand_still()
		return
	if index < 0 or index >= stops.size():
		index = _nearest_stop(stops)
	if wait > 0.0:
		wait -= delta
		character.movement.stand_still()
		return
	character.movement.walk_to(stops[index])
	if character.movement.has_arrived():
		wait = character.route_pause
		index = (index + 1) % stops.size()

# Picks up from the nearest stop next time, after doing something else
func interrupt() -> void:
	index = -1
	wait = 0.0

func _nearest_stop(stops: PackedVector2Array) -> int:
	var best: int = 0
	for i in stops.size():
		if character.global_position.distance_to(stops[i]) < character.global_position.distance_to(stops[best]):
			best = i
	return best
