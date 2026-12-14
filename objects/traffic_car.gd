extends Area2D

const MODELS := [
	{"texture": preload("res://assets/vehicles/sedan.png"), "size": Vector2(38, 96)},
	{"texture": preload("res://assets/vehicles/hatchback.png"), "size": Vector2(36, 82)},
	{"texture": preload("res://assets/vehicles/pickup.png"), "size": Vector2(42, 112)},
	{"texture": preload("res://assets/vehicles/suv.png"), "size": Vector2(40, 100)},
]

const ENGINE := preload("res://assets/audio/sfx/vehicles/car_driving.ogg")
const ENGINE_VOLUME := -12.0  # In dB, kept low so passing traffic doesn't drown everything out

@export var speed: float = 500.0

var heading: Vector2 = Vector2.RIGHT
var distance: float = 0.0
var travelled: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	var model: Dictionary = MODELS.pick_random()
	sprite.texture = model["texture"]
	var rectangle := RectangleShape2D.new()
	rectangle.size = model["size"]
	shape.shape = rectangle
	rotation = heading.angle() + PI / 2
	body_entered.connect(_on_body_entered)
	Sound.looping(self, ENGINE, ENGINE_VOLUME, 450.0)

func _physics_process(delta: float) -> void:
	position += heading * speed * delta
	travelled += speed * delta
	if travelled >= distance:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body is GameCharacter:
		body.run_over(heading)
