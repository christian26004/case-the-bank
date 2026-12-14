class_name Level
extends Node2D

# The game's one map.

const TUTORIAL_HINT := preload("res://ui/tutorial_hint.tscn")

static var show_hints: bool = false

var hint: TutorialHint
var shown_van_hint: bool = false

@onready var player: Player = $Player

func _ready() -> void:
	MusicManager.stop_music()
	if not show_hints:
		set_process(false)
		return
	hint = TUTORIAL_HINT.instantiate()
	add_child(hint)
	hint.show_hint("Get to the vault to get the money")

# Polled since the player has no signal for picking up money
func _process(_delta: float) -> void:
	if not shown_van_hint and player.has_reached_target():
		shown_van_hint = true
		hint.show_hint("Go to the van to escape")
