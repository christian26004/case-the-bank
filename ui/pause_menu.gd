extends CanvasLayer

const ESCAPED_SOUND := preload("res://assets/audio/sfx/ui/success.ogg")

@onready var dim: ColorRect = $Dim
@onready var center: CenterContainer = $CenterContainer
@onready var title: Label = $CenterContainer/VBoxContainer/Title
@onready var resume_button: Button = $CenterContainer/VBoxContainer/ResumeButton
@onready var options_button: Button = $CenterContainer/VBoxContainer/OptionsButton
@onready var main_menu_button: Button = $CenterContainer/VBoxContainer/MainMenuButton
@onready var quit_button: Button = $CenterContainer/VBoxContainer/QuitButton

var has_escaped: bool = false

func _ready() -> void:
	resume_button.pressed.connect(_set_paused.bind(false))
	options_button.pressed.connect(_on_options_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	quit_button.visible = not OS.has_feature("web")  # A web page can't close itself

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not has_escaped:
		_set_paused(not visible)
		get_viewport().set_input_as_handled()

func _set_paused(paused: bool) -> void:
	visible = paused
	get_tree().paused = paused

func show_escaped(money: int) -> void:
	has_escaped = true
	title.text = "You Escaped with %s!" % MoneyHud.format_money(money)
	resume_button.hide()
	_set_paused(true)
	Sound.play(self, ESCAPED_SOUND, -2.0)

# The options screen covers everything (the level stays paused underneath),
# and the pause menu comes back when it closes
func _on_options_pressed() -> void:
	_show_contents(false)
	OptionsMenu.open(self).closed.connect(func() -> void:
		_show_contents(true)
		options_button.grab_focus())

func _show_contents(shown: bool) -> void:
	dim.visible = shown
	center.visible = shown

func _on_main_menu_pressed() -> void:
	_set_paused(false)
	get_tree().change_scene_to_file("res://ui/title_screen.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()
