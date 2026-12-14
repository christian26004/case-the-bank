class_name RedDot
extends CanvasLayer

@onready var dot: Sprite2D = $Dot

func _process(_delta: float) -> void:
	dot.position = get_viewport().get_mouse_position()
