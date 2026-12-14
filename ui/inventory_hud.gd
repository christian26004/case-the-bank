class_name InventoryHud
extends CanvasLayer

const SLOT_COLOR := Color(0, 0, 0, 0.5)
const SELECTED_COLOR := Color(0.25, 0.25, 0.25, 0.5)

@onready var slots: Array[Node] = $Slots.get_children()
@onready var ammo_label: Label = $Ammo

func _ready() -> void:
	# Each slot gets its own style so one can be highlighted on its own
	for slot in slots:
		slot.add_theme_stylebox_override("panel", slot.get_theme_stylebox("panel").duplicate())
	_show_keys()
	Settings.changed.connect(_show_keys)

# Each slot's key from the keybinds, which can be changed in the options
func _show_keys() -> void:
	for i in slots.size():
		slots[i].get_node("Number").text = Settings.action_name(Player.SLOT_ACTIONS[i])

func show_items(items: Array[Dictionary]) -> void:
	for i in slots.size():
		var icon: TextureRect = slots[i].get_node("Icon")
		icon.texture = items[i].get("icon")

# Hidden when text is empty
func show_ammo(text: String) -> void:
	ammo_label.text = text
	ammo_label.visible = text != ""

func show_selected(selected: int) -> void:
	for i in slots.size():
		var style: StyleBoxFlat = slots[i].get_theme_stylebox("panel")
		style.bg_color = SELECTED_COLOR if i == selected else SLOT_COLOR
