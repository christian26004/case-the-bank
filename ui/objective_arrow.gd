extends Sprite2D

@export var orbit_distance: float = 60.0
@export var cash_color: Color = Color(0.98, 0.95, 0.21)
@export var van_color: Color = Color(0.42, 0.75, 0.19)

@onready var player: Node2D = get_parent()

func _process(_delta: float) -> void:
	var heading_to_van: bool = player.has_reached_target()
	var target: Node2D = get_tree().get_first_node_in_group("escape_point" if heading_to_van else "money_bag")
	visible = target != null and not _is_on_screen(target)
	if visible:
		var direction: Vector2 = player.global_position.direction_to(target.global_position)
		position = direction * orbit_distance
		rotation = direction.angle()
		self_modulate = van_color if heading_to_van else cash_color

func _is_on_screen(target: Node2D) -> bool:
	var screen_position: Vector2 = get_viewport().get_canvas_transform() * target.global_position
	return get_viewport().get_visible_rect().has_point(screen_position)
