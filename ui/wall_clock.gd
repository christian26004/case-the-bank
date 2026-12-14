class_name WallClock
extends Node2D

# A wall clock showing the real time, drawn pixel by pixel. Goes on something
# already scaled up to the pixel art's size (like the customizer's wall), so
# one unit here is one art pixel. Its position is the middle of the face.

const RADIUS := 8
const MINUTE_LENGTH := 6
const HOUR_LENGTH := 4
const SECOND_LENGTH := 6
const FACE := Color8(240, 238, 228)
const RIM := Color8(30, 30, 36)
const MARK := Color8(150, 150, 156)
const QUARTER_MARK := Color8(90, 90, 96)
const HAND := Color8(30, 30, 36)
const SECOND := Color8(200, 30, 30)

var shown_second: int = -1

# Redrawn when the second changes, so the second hand ticks
func _process(_delta: float) -> void:
	var second: int = Time.get_time_dict_from_system()["second"]
	if second != shown_second:
		shown_second = second
		queue_redraw()

func _draw() -> void:
	for y in range(-RADIUS - 1, RADIUS + 2):
		for x in range(-RADIUS - 1, RADIUS + 2):
			var d: float = Vector2(x, y).length()
			if d <= RADIUS - 0.5:
				_pixel(Vector2i(x, y), FACE)
			elif d <= RADIUS + 0.5:
				_pixel(Vector2i(x, y), RIM)
	# A dot for every hour, darker at 12, 3, 6 and 9
	for hour in 12:
		var angle: float = hour / 12.0 * TAU
		var at := Vector2i((Vector2(sin(angle), -cos(angle)) * (RADIUS - 2)).round())
		_pixel(at, QUARTER_MARK if hour % 3 == 0 else MARK)

	var now := Time.get_time_dict_from_system()
	var minutes: float = now["minute"] + now["second"] / 60.0
	var hours: float = now["hour"] % 12 + minutes / 60.0
	_hand(minutes / 60.0, MINUTE_LENGTH, HAND)
	_hand(hours / 12.0, HOUR_LENGTH, HAND)
	_hand(now["second"] / 60.0, SECOND_LENGTH, SECOND)
	_pixel(Vector2i.ZERO, SECOND)

# A one-pixel line out from the middle, turns of the way round from 12
func _hand(turns: float, length: int, color: Color) -> void:
	var angle: float = turns * TAU
	var tip := Vector2i((Vector2(sin(angle), -cos(angle)) * length).round())
	# Bresenham's line, so each step is one pixel and it never doubles up
	var delta := tip.abs()
	var step := Vector2i(signi(tip.x), signi(tip.y))
	var error: int = delta.x - delta.y
	var at := Vector2i.ZERO
	while true:
		_pixel(at, color)
		if at == tip:
			break
		var twice: int = error * 2
		if twice > -delta.y:
			error -= delta.y
			at.x += step.x
		if twice < delta.x:
			error += delta.x
			at.y += step.y

func _pixel(at: Vector2i, color: Color) -> void:
	draw_rect(Rect2(at, Vector2.ONE), color)
