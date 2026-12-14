class_name Intro
extends CanvasLayer

# Plays over the title screen the first time it opens: the Jet Yeh's splash,
# then the logo slamming in with cash flying, before it flies up into its place
# on the menu (target).
# Space skips straight to the menu. In a browser it waits for a click first,
# since browsers keep a page quiet until the player has interacted with it.

const PIXEL := 5  # Screen pixels per art pixel, the same as the menu backdrop
const LOGO := preload("res://assets/ui/logo.png")
const CASH := preload("res://assets/items/cash.png")
const CASH_REGION := Rect2(7, 12, 16, 9)
const SLAM := preload("res://assets/audio/sfx/impacts/gun_contact.ogg")
const CHIME := preload("res://assets/audio/sfx/ui/success.ogg")
# Made for the splash, each timed to its moment (see _play)
const REVEAL_SOUND := preload("res://assets/audio/sfx/intro/reveal.wav")
const SWIPE_SOUND := preload("res://assets/audio/sfx/intro/swipe.wav")
const CHIME_SOUND := preload("res://assets/audio/sfx/intro/chime.wav")
const SPLASH_ICON := preload("res://assets/ui/splash/jet_yehs_icon.png")
const SPLASH_TITLE_FONT := preload("res://assets/fonts/inter_extrabold.ttf")
const SPLASH_SUBTITLE_FONT := preload("res://assets/fonts/inter_semibold.ttf")

const BACKDROP := Color("#0b0d10")
const GOLD := Color("#f0cc54")
# The colours of jetyehs.github.io
const SITE_BACKGROUND := Color("#212121")
const SITE_RED := Color("#a61414")
const SITE_GREY := Color("#aaaaaa")
const SPLASH_BAR_WIDTH := 320.0

const RAYS := 12
const RAY_WIDTH := 0.09  # Radians either side of each ray's middle
const RAY_SPIN := 0.25  # Radians per second
const LOGO_ZOOM := 1.6  # How big the logo sits mid-screen before flying to the menu
const SHAKE_DECAY := 40.0  # Screen pixels of shake lost per second
const FLY_TIME := 0.9
const FONT_SIZE := 24

static var played: bool = false

var target: Control  # The menu's logo, which this one lands on
var ray_turn: float = 0.0
var shake: float = 0.0
var timeline: Tween
var fly: Tween
var done: bool = false
var waiting_for_click: bool = false
var click_prompt: Label

var backdrop: ColorRect
var shaker: Control  # Everything that shakes, in front of the backdrop so the menu never shows round the edges
var stage_view: SubViewportContainer
var stage: SubViewport
var painter: Node2D
var cash_burst: CPUParticles2D
var cash_rain: CPUParticles2D
var logo: TextureRect
var flash: ColorRect
var skip_hint: Label
var splash: ColorRect
var splash_icon: TextureRect
var splash_title: Control
var splash_bar: ColorRect
var splash_subtitle: Control

func _ready() -> void:
	played = true
	layer = 10
	MusicManager.stop_music()
	if target:
		target.modulate.a = 0.0
	_build()
	get_viewport().size_changed.connect(_centre_logo)
	_centre_logo()
	if OS.has_feature("web"):
		_wait_for_click()
	else:
		_play()

func _wait_for_click() -> void:
	waiting_for_click = true
	click_prompt = _label("CLICK TO PLAY", Color.WHITE)
	click_prompt.add_theme_font_size_override("font_size", FONT_SIZE * 2)
	click_prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	click_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	click_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(click_prompt)
	var pulse: Tween = click_prompt.create_tween().set_loops()
	pulse.tween_property(click_prompt, "modulate:a", 0.35, 0.7)
	pulse.tween_property(click_prompt, "modulate:a", 1.0, 0.7)

func _start_after_click() -> void:
	waiting_for_click = false
	click_prompt.queue_free()
	_play()

func _build() -> void:
	backdrop = ColorRect.new()
	_fill_screen(backdrop)
	backdrop.color = BACKDROP
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP  # Keeps clicks off the menu underneath
	add_child(backdrop)
	shaker = Control.new()
	_fill_screen(shaker)
	shaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shaker)

	# The rays behind the logo are drawn small and blown up, so they're as
	# pixelly as the rest of the art, even turning
	stage_view = SubViewportContainer.new()
	_fill_screen(stage_view)
	stage_view.stretch = true
	stage_view.stretch_shrink = PIXEL
	stage_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_view.modulate.a = 0.0
	stage = SubViewport.new()
	painter = Node2D.new()
	painter.draw.connect(_draw_stage)
	stage.add_child(painter)
	stage_view.add_child(stage)
	shaker.add_child(stage_view)

	var cash_texture := AtlasTexture.new()
	cash_texture.atlas = CASH
	cash_texture.region = CASH_REGION
	cash_burst = _cash_particles(cash_texture)
	cash_burst.one_shot = true
	cash_burst.explosiveness = 1.0
	cash_burst.amount = 40
	cash_burst.lifetime = 2.2
	cash_burst.direction = Vector2.UP
	cash_burst.spread = 180.0
	cash_burst.initial_velocity_min = 450.0
	cash_burst.initial_velocity_max = 1000.0
	cash_burst.gravity = Vector2(0, 1400)
	shaker.add_child(cash_burst)
	cash_rain = _cash_particles(cash_texture)
	cash_rain.amount = 36
	cash_rain.lifetime = 4.0
	cash_rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	cash_rain.direction = Vector2.DOWN
	cash_rain.spread = 20.0
	cash_rain.initial_velocity_min = 80.0
	cash_rain.initial_velocity_max = 180.0
	cash_rain.gravity = Vector2(0, 200)
	shaker.add_child(cash_rain)

	logo = TextureRect.new()
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.size = LOGO.get_size() * PIXEL
	logo.pivot_offset = logo.size / 2
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.material = _material(_shine_shader())
	logo.material.set_shader_parameter("shine", -1.0)
	logo.visible = false
	shaker.add_child(logo)

	flash = ColorRect.new()
	_fill_screen(flash)
	flash.color = Color(1, 1, 1, 0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)

	_build_splash()

	skip_hint = _label("SPACE TO SKIP", Color(1, 1, 1, 0.6))
	skip_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip_hint.offset_left = -400
	skip_hint.offset_right = -48
	skip_hint.offset_top = -78
	skip_hint.offset_bottom = -42
	skip_hint.modulate.a = 0.0
	add_child(skip_hint)

# Jet Yeh's mascot over the name, styled after the website
func _build_splash() -> void:
	splash = ColorRect.new()
	_fill_screen(splash)
	splash.color = SITE_BACKGROUND
	splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(splash)
	var centre := CenterContainer.new()
	_fill_screen(centre)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	splash.add_child(centre)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(column)

	splash_icon = TextureRect.new()
	splash_icon.texture = SPLASH_ICON
	splash_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # A drawing, not pixel art
	splash_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	splash_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	splash_icon.custom_minimum_size = Vector2(220, 220)
	# The column stretches it to the title's width, so it grows from the middle
	# of wherever that leaves it
	splash_icon.resized.connect(func() -> void: splash_icon.pivot_offset = splash_icon.size / 2)
	splash_icon.modulate.a = 0.0
	column.add_child(splash_icon)

	splash_title = _splash_label("JET YEH'S", SPLASH_TITLE_FONT, 72, Color.WHITE, 2)
	column.add_child(splash_title)

	splash_bar = ColorRect.new()
	splash_bar.color = SITE_RED
	splash_bar.custom_minimum_size = Vector2(0, 6)
	splash_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(splash_bar)

	splash_subtitle = _splash_label("ORIGINAL", SPLASH_SUBTITLE_FONT, 28, SITE_GREY, 14)
	column.add_child(splash_subtitle)

# Spacing is added after every letter, the last one too, so the same again on
# the left keeps the text centred
func _splash_label(text: String, font: Font, font_size: int, colour: Color, spacing: int) -> Control:
	var spaced := FontVariation.new()
	spaced.base_font = font
	spaced.spacing_glyph = spacing
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", spaced)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", spacing)
	margin.modulate.a = 0.0
	margin.add_child(label)
	return margin

# The whole sequence, about seven seconds
func _play() -> void:
	timeline = create_tween()
	# The splash: mascot, name, a red line swept under it, then "original"
	timeline.tween_property(skip_hint, "modulate:a", 1.0, 0.5).set_delay(0.3)
	timeline.parallel().tween_callback(_play_sound.bind(REVEAL_SOUND, -2.0))
	timeline.parallel().tween_property(splash_icon, "modulate:a", 1.0, 0.4)
	timeline.parallel().tween_property(splash_icon, "scale", Vector2.ONE, 0.6).from(Vector2.ONE * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	timeline.parallel().tween_property(splash_title, "modulate:a", 1.0, 0.4).set_delay(0.35)
	timeline.tween_callback(_play_sound.bind(SWIPE_SOUND, -8.0))
	timeline.tween_property(splash_bar, "custom_minimum_size:x", SPLASH_BAR_WIDTH, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	timeline.parallel().tween_property(splash_subtitle, "modulate:a", 1.0, 0.4).set_delay(0.2)
	timeline.parallel().tween_callback(_play_sound.bind(CHIME_SOUND, -6.0)).set_delay(0.2)
	timeline.tween_interval(1.2)
	timeline.tween_property(splash, "modulate:a", 0.0, 0.45)
	timeline.tween_interval(0.3)
	# The logo comes crashing in
	timeline.tween_callback(logo.show)
	timeline.tween_property(logo, "scale", Vector2.ONE * LOGO_ZOOM, 0.3).from(Vector2.ONE * 8.0).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	timeline.parallel().tween_property(logo, "modulate:a", 1.0, 0.15).from(0.0)
	timeline.tween_callback(_impact)
	timeline.tween_method(_set_shine, -0.4, 1.4, 0.7).set_delay(0.35)
	timeline.tween_interval(0.8)
	timeline.tween_callback(_fly_to_menu)

func _process(delta: float) -> void:
	ray_turn += RAY_SPIN * delta
	shake = move_toward(shake, 0.0, SHAKE_DECAY * delta)
	shaker.position = (Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake / PIXEL).round() * PIXEL
	painter.queue_redraw()

func _input(event: InputEvent) -> void:
	if waiting_for_click:
		if (event is InputEventMouseButton or event is InputEventKey) and event.pressed:
			get_viewport().set_input_as_handled()
			_start_after_click()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		skip()

# Straight to the menu, from anywhere in the intro
func skip() -> void:
	if done:
		return
	if timeline:
		timeline.kill()
	if fly:
		fly.kill()
	_finish()

func _play_sound(stream: AudioStream, volume_db: float) -> void:
	Sound.play(self, stream, volume_db)

func _set_shine(at: float) -> void:
	logo.material.set_shader_parameter("shine", at)

func _impact() -> void:
	Sound.play(self, SLAM, 2.0)
	Sound.play(self, CHIME, -4.0)
	MusicManager.play_music()
	shake = 30.0
	flash.color.a = 0.9
	create_tween().tween_property(flash, "color:a", 0.0, 0.5)
	create_tween().tween_property(stage_view, "modulate:a", 1.0, 0.4)
	var screen: Vector2 = get_viewport().get_visible_rect().size
	cash_burst.position = screen / 2
	cash_burst.restart()
	cash_rain.position = Vector2(screen.x / 2, -40)
	cash_rain.emission_rect_extents = Vector2(screen.x / 2, 10)
	cash_rain.emitting = true

# The backdrop fades to show the menu as the logo shrinks into its place there
func _fly_to_menu() -> void:
	cash_rain.emitting = false
	fly = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	var end_scale: float = 1.0
	if target:
		# The menu's logo keeps its shape and sits in the middle of its box
		var fit: Vector2 = target.size / logo.size
		end_scale = minf(fit.x, fit.y)
		# In the logo's own unscaled terms: its scale goes round its middle, so its
		# middle just has to end up on the middle of the menu's logo
		var target_middle: Vector2 = target.get_global_rect().get_center() - shaker.global_position
		fly.tween_property(logo, "position", target_middle - logo.size / 2, FLY_TIME)
	fly.tween_property(logo, "scale", Vector2.ONE * end_scale, FLY_TIME)
	for faded in [backdrop, stage_view, cash_burst, cash_rain, skip_hint]:
		fly.tween_property(faded, "modulate:a", 0.0, FLY_TIME * 0.8)
	fly.chain().tween_callback(_finish)

func _finish() -> void:
	done = true
	MusicManager.play_music()
	if target:
		target.modulate.a = 1.0
	queue_free()

func _centre_logo() -> void:
	if logo and (fly == null or not fly.is_running()):
		logo.position = (get_viewport().get_visible_rect().size - logo.size) / 2

# Drawn at art-pixel size: gold rays turning behind the logo
func _draw_stage() -> void:
	var size := Vector2(stage.size)
	var centre: Vector2 = (size / 2).round()
	painter.draw_rect(Rect2(Vector2.ZERO, size), BACKDROP)
	_draw_rays(centre, size.length(), Color(GOLD, 0.1))
	for ring in 4:
		painter.draw_circle(centre, size.y * (0.42 - ring * 0.08), Color(GOLD, 0.05))

func _draw_rays(from: Vector2, length: float, colour: Color) -> void:
	for i in RAYS:
		var angle: float = ray_turn + i * TAU / RAYS
		painter.draw_colored_polygon(PackedVector2Array([
			from,
			from + Vector2.from_angle(angle - RAY_WIDTH) * length,
			from + Vector2.from_angle(angle + RAY_WIDTH) * length,
		]), colour)

func _cash_particles(texture: Texture2D) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.texture = texture
	particles.emitting = false
	particles.scale_amount_min = PIXEL - 1
	particles.scale_amount_max = PIXEL
	particles.angle_min = -180.0
	particles.angle_max = 180.0
	particles.angular_velocity_min = -240.0
	particles.angular_velocity_max = 240.0
	return particles

func _label(text: String, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", PixelFont.FONT)
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	return label

func _fill_screen(control: Control) -> void:
	control.set_anchors_preset(Control.PRESET_FULL_RECT)

func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

# A band of light sweeping across the logo, snapped to its pixels
func _shine_shader() -> Shader:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;

uniform float shine = -1.0;

void fragment() {
	vec2 pixel = (floor(UV / TEXTURE_PIXEL_SIZE) + 0.5) * TEXTURE_PIXEL_SIZE;
	vec4 colour = texture(TEXTURE, UV);
	float band = step(abs(pixel.x - shine + (pixel.y - 0.5) * 0.4), 0.06);
	COLOR = vec4(mix(colour.rgb, vec3(1.0), band * 0.7), colour.a);
}
"""
	return shader
