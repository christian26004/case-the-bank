class_name MoneyHud
extends CanvasLayer

# The money counter in the corner, and a "+$200" or "-$100" that fades in and
# out at the top of the screen whenever the amount changes (see show_change):
# green for money picked up, red for money lost.

const GAIN_COLOR := Color(0.35, 0.95, 0.35)
const LOSS_COLOR := Color(1.0, 0.25, 0.2)
const CHANGE_FONT_SIZE := 36
const CHANGE_TOP := 24.0
const FADE_IN := 0.2
const HOLD := 1.0
const FADE_OUT := 0.6

@onready var label: Label = $Label

var change_label: Label
var change_tween: Tween

static func format_money(amount: int) -> String:
	var digits := str(absi(amount))
	var grouped := ""
	while digits.length() > 3:
		grouped = "," + digits.right(3) + grouped
		digits = digits.left(-3)
	return ("-$" if amount < 0 else "$") + digits + grouped

func _ready() -> void:
	change_label = Label.new()
	change_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	change_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	change_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	change_label.position.y = CHANGE_TOP
	change_label.add_theme_font_size_override("font_size", CHANGE_FONT_SIZE)
	change_label.add_theme_color_override("font_outline_color", Color.BLACK)
	change_label.add_theme_constant_override("outline_size", 8)
	change_label.modulate.a = 0.0
	add_child(change_label)

func show_money(money: int, target: int) -> void:
	label.text = "%s / %s" % [format_money(money), format_money(target)]

# Fades the change in and back out; a new one replaces any still showing
func show_change(amount: int) -> void:
	if amount == 0:
		return
	change_label.text = ("+" if amount > 0 else "") + format_money(amount)
	change_label.add_theme_color_override("font_color", GAIN_COLOR if amount > 0 else LOSS_COLOR)
	if change_tween:
		change_tween.kill()
	change_tween = create_tween()
	change_tween.tween_property(change_label, "modulate:a", 1.0, FADE_IN)
	change_tween.tween_interval(HOLD)
	change_tween.tween_property(change_label, "modulate:a", 0.0, FADE_OUT)
