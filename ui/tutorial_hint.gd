class_name TutorialHint
extends CanvasLayer

@onready var message: Label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Message

# Pauses the game until Space is pressed
func show_hint(text: String) -> void:
	message.text = text
	visible = true
	get_tree().paused = true

# _input rather than _unhandled_input, so the hint gets Space first and Escape
# can't open the pause menu over it (its Resume would unpause behind the hint)
func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey:
		return
	if event.pressed and not event.echo and event.physical_keycode == KEY_SPACE:
		visible = false
		get_tree().paused = false
	get_viewport().set_input_as_handled()
