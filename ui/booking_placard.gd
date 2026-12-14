class_name BookingPlacard
extends Node2D

# The board a character holds up for their mugshot in the character
# customizer: the department, a random booking number and today's date, held
# by its sides. Goes on the character, and only shows while they face
# the camera. Drawn at a third of the character's scale, so its pixels match
# the height chart behind them.

const PIXEL := 1.0 / 3.0  # Of a character pixel
# Wide enough that the hands on its edges don't cover the text, and sized so
# its edges and middle land on whole character pixels, like the hands
const SIZE := Vector2(48, 24)
const AT := Vector2(-SIZE.x * PIXEL / 2, -2)  # Its top left corner, on the character: just under the chin
# Where the hands go, on the character: on its left and right edges, halfway up
const HOLD_LEFT := AT + Vector2(0, SIZE.y * PIXEL / 2)
const HOLD_RIGHT := AT + Vector2(SIZE.x * PIXEL, SIZE.y * PIXEL / 2)
const BOARD := Color(0.11, 0.11, 0.13)
const EDGE := Color(0.7, 0.7, 0.72)
const INK := Color(0.93, 0.93, 0.9)
const GLYPHS := {
	"0": ["XXX", "X.X", "X.X", "X.X", "XXX"], "1": [".X.", "XX.", ".X.", ".X.", "XXX"],
	"2": ["XXX", "..X", "XXX", "X..", "XXX"], "3": ["XXX", "..X", "XXX", "..X", "XXX"],
	"4": ["X.X", "X.X", "XXX", "..X", "..X"], "5": ["XXX", "X..", "XXX", "..X", "XXX"],
	"6": ["XXX", "X..", "XXX", "X.X", "XXX"], "7": ["XXX", "..X", "..X", "..X", "..X"],
	"8": ["XXX", "X.X", "XXX", "X.X", "XXX"], "9": ["XXX", "X.X", "XXX", "..X", "XXX"],
	"C": ["XXX", "X..", "X..", "X..", "XXX"], "A": ["XXX", "X.X", "XXX", "X.X", "X.X"],
	"S": ["XXX", "X..", "XXX", "..X", "XXX"], "E": ["XXX", "X..", "XXX", "X..", "XXX"],
	"P": ["XXX", "X.X", "XXX", "X..", "X.."], "D": ["XX.", "X.X", "X.X", "X.X", "XX."],
	"-": ["...", "...", "XXX", "...", "..."], " ": [".", ".", ".", ".", "."],
}

var lines: Array[String] = []
var character: GameCharacter

func _ready() -> void:
	character = get_parent()
	position = AT
	scale = Vector2.ONE * PIXEL
	# In front of the body, behind the hands holding it
	z_index = 1
	character.left_hand.z_index = 2
	character.right_hand.z_index = 2
	var today := Time.get_date_dict_from_system()
	lines = [
		"CASE PD",
		str(randi_range(100000, 999999)),
		"%02d-%02d-%02d" % [today["month"], today["day"], today["year"] % 100],
	]

# After the character has put its hands at rest for this frame. Hands start
# hidden (characters only show them to fight), so they're shown while holding
# the placard and hidden again when it's put away.
func _process(_delta: float) -> void:
	visible = character.current_facing_dir == Vector2.DOWN
	character.left_hand.visible = visible
	character.right_hand.visible = visible
	if visible:
		character.left_hand.position = HOLD_LEFT
		character.right_hand.position = HOLD_RIGHT

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), EDGE)
	draw_rect(Rect2(Vector2.ONE, SIZE - Vector2(2, 2)), BOARD)
	for i in lines.size():
		_draw_text(lines[i], 3 + i * 6)

func _draw_text(text: String, y: int) -> void:
	var width: int = -1
	for ch in text:
		width += GLYPHS[ch][0].length() + 1
	var x: int = int(SIZE.x - width) / 2
	for ch in text:
		var glyph: Array = GLYPHS[ch]
		for row in glyph.size():
			for col in glyph[row].length():
				if glyph[row][col] == "X":
					draw_rect(Rect2(x + col, y + row, 1, 1), INK)
		x += glyph[0].length() + 1
