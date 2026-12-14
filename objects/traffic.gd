class_name Traffic
extends Node2D

# Sends cars down each TrafficLane under this node, one every min_delay to
# max_delay seconds per lane.

const CAR := preload("res://objects/traffic_car.tscn")

@export var min_delay: float = 1.0
@export var max_delay: float = 3.0

func _ready() -> void:
	for child in get_children():
		if child is TrafficLane:
			_run_lane(child)

func _run_lane(lane: TrafficLane) -> void:
	while is_instance_valid(lane):
		await get_tree().create_timer(randf_range(min_delay, max_delay), false).timeout
		if not is_instance_valid(lane):
			return
		var car: Area2D = CAR.instantiate()
		car.heading = lane.heading()
		car.distance = lane.start_point().distance_to(lane.end_point())
		add_child(car)
		car.global_position = lane.start_point()
