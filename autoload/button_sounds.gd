extends AudioStreamPlayer

const CLICKS := [
	preload("res://assets/audio/sfx/click/click_001.ogg"),
	preload("res://assets/audio/sfx/click/click_002.ogg"),
	preload("res://assets/audio/sfx/click/click_003.ogg"),
]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bus = Sound.BUS
	get_tree().node_added.connect(_on_node_added)
	_connect_existing_buttons.call_deferred(get_tree().root)

func _connect_existing_buttons(node: Node) -> void:
	_on_node_added(node)
	for child in node.get_children():
		_connect_existing_buttons(child)

func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.pressed.is_connected(_play_click):
		node.pressed.connect(_play_click)

func _play_click() -> void:
	stream = CLICKS.pick_random()
	play()
