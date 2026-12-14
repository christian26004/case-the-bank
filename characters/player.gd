class_name Player
extends GameCharacter

const MONEY_TARGET := 10000
const PLAYER_HEALTH := 100
const INVENTORY_SIZE := 3
const SLOT_ACTIONS := ["slot_1", "slot_2", "slot_3"]
const DROP_OFFSET := Vector2(0, 6)
const RELOAD_SOUND := preload("res://assets/audio/sfx/guns/gun_reload.ogg")
const EMPTY_CLICK_SOUND := preload("res://assets/audio/sfx/guns/gun_click.ogg")
const EQUIP_GUN_SOUND := preload("res://assets/audio/sfx/items/gun_draw.ogg")
const DROP_SOUND := preload("res://assets/audio/sfx/items/item_drop.ogg")
const AMBIENCE := preload("res://assets/audio/sfx/ambience/ambience.ogg")
const AMBIENCE_VOLUME := -14.0
const BUSTED_SOUND := preload("res://assets/audio/sfx/ui/fail.ogg")
const OWN_STEP_VOLUME := -12.0
const SHOT_PITCH_VARIATION := 0.06
const SHOT_VOICES := 4
const HANDCUFFS := preload("res://assets/characters/handcuffs.png")
const CUFFED_HAND_GAP := 3.0
const CRIME_MEMORY := 3.0  # Seconds a guard who sees the player can still tell they just shot, punched or smashed something
const WANTED_HUD := preload("res://ui/wanted_hud.tscn")
const BUSTED_COLOR := Color(0.25, 0.45, 0.95, 1)
const BUSTED_EDGE_COLOR := Color(0.0, 0.2, 0.8, 1)
const PISTOL_SCENE := "res://objects/weapons/pistol.tscn"
const PISTOL_ICON := preload("res://assets/weapons/pistol.png")

# One entry per slot, {} when empty, else {"item": String, "icon": Texture2D,
# "scene": String}.
var inventory: Array[Dictionary] = [{}, {}, {}]
var selected_slot: int = -1  # -1 when nothing is selected
var money: int = 0
var shot_cooldown: float = 0.0
var reloading_slot: int = -1  # -1 when not reloading
var reload_timer: float = 0.0
var shot_sound: AudioStreamPlayer
var reload_sound: AudioStreamPlayer
var click_sound: AudioStreamPlayer
var showing_red_dot: bool = false
var crime_timer: float = 0.0
var wanted_level: int = 0
var kills: int = 0
var wanted_hud: WantedHud
var zones_in: Array[RestrictedZone] = []
var reached_target: bool = false
# Where guards and police all think the player is: the last place any of them
# saw them, as if radioed in.
var last_known_position: Vector2

# Doors check these. Keys only count while they're held.
var has_keycard: bool:
	get: return get_held_item() == "keycard"
var has_vault_key: bool:
	get: return get_held_item() == "vault_key"

@onready var pause_menu: CanvasLayer = $PauseMenu
@onready var money_hud: MoneyHud = $MoneyHud
@onready var inventory_hud: InventoryHud = $InventoryHud
@onready var red_dot: RedDot = $RedDot
@onready var damage_vignette: DamageVignette = $DamageVignette

func _ready() -> void:
	max_health = PLAYER_HEALTH
	super._ready()
	add_to_group("player")
	last_known_position = global_position
	apply_look(Appearance.get_player_look())
	money_hud.show_money(money, MONEY_TARGET)
	add_item("pistol", PISTOL_ICON, PISTOL_SCENE)
	damaged.connect(func(_amount: int) -> void:
		damage_vignette.show_health(float(health) / max_health))

	_add_held_sprite()
	wanted_hud = WANTED_HUD.instantiate()
	add_child(wanted_hud)
	add_child(LevelNavigation.new())
	add_child(PlayerBoundary.new())
	# Things on the same layer draw in order of how far down the screen they are,
	# so whoever's lower down stands in front.
	get_parent().y_sort_enabled = true
	set_collision_mask_value(PlayerBoundary.LAYER, true)
	add_child(PoliceDispatch.new())

	shot_sound = _add_sound_player(null, SHOT_VOICES)
	reload_sound = _add_sound_player(RELOAD_SOUND)
	click_sound = _add_sound_player(EMPTY_CLICK_SOUND)
	Sound.looping(self, AMBIENCE, AMBIENCE_VOLUME)

func _add_sound_player(stream: AudioStream, voices: int = 1) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.max_polyphony = voices
	player.bus = Sound.BUS
	add_child(player)
	return player

func _unhandled_input(event: InputEvent) -> void:
	if is_dead or is_stunned():
		return
	if event.is_action_pressed("attack"):
		aim_position = get_global_mouse_position()
		if Items.GUNS.has(get_held_item()):
			if reloading_slot != -1:
				click_sound.play()
			else:
				shoot()
		elif get_held_item() == "":
			attack()
	elif event.is_action_pressed("drop"):
		drop_selected_item()
	elif event.is_action_pressed("reload"):
		start_reload()
	else:
		for i in SLOT_ACTIONS.size():
			if event.is_action_pressed(SLOT_ACTIONS[i]):
				select_slot(i)

func _step_volume() -> float:
	return OWN_STEP_VOLUME

# Steered by the controls, not Movement
func _uses_pathfinding() -> bool:
	return false

func _is_civilian() -> bool:
	return false

# Getting hurt doesn't make the player fight or flee like an NPC would (which
# would also have doubled their punch reach); that's up to whoever's playing
func panic() -> void:
	pass

func _update_controls() -> void:
	move_input = Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	wants_sprint = Input.is_action_pressed("sprint")
	aim_position = get_global_mouse_position()

func _process(delta: float) -> void:
	if is_dead:
		return
	shot_cooldown -= delta
	crime_timer -= delta
	_update_reload(delta)

	var held: String = get_held_item()
	if held != "":
		# Keeps the hands up and facing the aim for as long as the item is held
		hide_hands_timer = hands_visible_duration
		_set_hands_visible(true)
		var gun: Dictionary = Items.GUNS.get(held, {})
		if gun.get("automatic", false) and Input.is_action_pressed("attack") and not is_stunned():
			shoot()

	super._process(delta)
	_update_held_sprite(held, inventory[selected_slot]["icon"] if held != "" else null)
	_show_red_dot(Items.GUNS.has(held))
	_update_ammo_hud(held)
	damage_vignette.show_hidden(_bush_cover())
	# A gun out, or fists up from punching: the view leans a little towards the aim
	var fighting: bool = Items.GUNS.has(held) or (held == "" and hide_hands_timer > 0.0)
	$Camera2D.look_toward(_get_vector_to_aim() if fighting else Vector2.ZERO)

# The menus get the normal cursor back while paused, and it's restored when the
# player is removed so the red dot can't get stuck on
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		_set_cursor(false)
	elif what == NOTIFICATION_UNPAUSED:
		_set_cursor(showing_red_dot)

func _show_red_dot(show_dot: bool) -> void:
	if show_dot != showing_red_dot:
		showing_red_dot = show_dot
		_set_cursor(show_dot)

# Drawn in-game rather than as a custom system cursor, which the editor's
# embedded game view doesn't show
func _set_cursor(show_dot: bool) -> void:
	red_dot.visible = show_dot
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if show_dot else Input.MOUSE_MODE_VISIBLE

func get_held_item() -> String:
	if selected_slot == -1:
		return ""
	return inventory[selected_slot].get("item", "")

func shoot() -> void:
	var gun: Dictionary = Items.GUNS.get(get_held_item(), {})
	if gun.is_empty() or shot_cooldown > 0.0 or reloading_slot != -1:
		return
	var entry: Dictionary = inventory[selected_slot]
	if entry["ammo"] <= 0:
		start_reload()
		return
	entry["ammo"] -= 1
	shot_cooldown = gun["cooldown"]
	$Camera2D.add_shake(gun["shake"])
	if shot_sound.stream != gun.get("sound"):
		shot_sound.stream = gun.get("sound")
	shot_sound.pitch_scale = randf_range(1.0 - SHOT_PITCH_VARIATION, 1.0 + SHOT_PITCH_VARIATION)
	shot_sound.play()
	crime_timer = CRIME_MEMORY

	var aim_dir: Vector2 = _get_vector_to_aim().normalized()
	var muzzle: Vector2 = to_global(_held_point(Items.HOLD[get_held_item()]["muzzle"]))
	if gun.get("taser", false):
		Taser.fire(self, muzzle, aim_dir)
		if entry["ammo"] == 0:
			start_reload()
		return
	_fire_gun(gun, muzzle, aim_dir)

	if entry["ammo"] == 0:
		start_reload()

func start_reload() -> void:
	var gun: Dictionary = Items.GUNS.get(get_held_item(), {})
	if gun.is_empty() or reloading_slot != -1 or inventory[selected_slot]["ammo"] >= gun["magazine"]:
		return
	reloading_slot = selected_slot
	reload_timer = gun["reload_time"]
	reload_sound.play()

func _update_reload(delta: float) -> void:
	if reloading_slot == -1:
		return
	# Switching to another slot cancels the reload
	if reloading_slot != selected_slot:
		reloading_slot = -1
		reload_sound.stop()
		return
	reload_timer -= delta
	if reload_timer <= 0.0:
		var entry: Dictionary = inventory[reloading_slot]
		entry["ammo"] = Items.GUNS[entry["item"]]["magazine"]
		reloading_slot = -1

func _update_ammo_hud(held: String) -> void:
	var gun: Dictionary = Items.GUNS.get(held, {})
	if gun.is_empty():
		inventory_hud.show_ammo("")
	elif reloading_slot != -1:
		inventory_hud.show_ammo("Reloading...")
	else:
		inventory_hud.show_ammo("%d / %d" % [inventory[selected_slot]["ammo"], gun["magazine"]])

# Swinging at thin air is fine; hitting someone is what a guard will act on
func _on_punched_someone() -> void:
	crime_timer = CRIME_MEMORY
	raise_wanted(Wanted.PUNCHED_SOMEONE)

# Sneaking up on someone who doesn't know they're there
func _can_take_down(collider: Node) -> bool:
	return collider is GameCharacter and collider.is_unaware_of(self)

# Not reported on its own, but a guard or camera who sees it still acts on it
func _on_took_down_someone() -> void:
	crime_timer = CRIME_MEMORY

# Punching a door, ATM or the generator is just as suspicious, but only to a
# guard who sees it: unlike hitting a person, it isn't reported on its own
func _on_punched_something() -> void:
	crime_timer = CRIME_MEMORY

# Only ever goes up, and tops out at Wanted.MAX_STARS
func raise_wanted(level: int) -> void:
	level = mini(level, Wanted.MAX_STARS)
	if level > wanted_level:
		wanted_level = level
		wanted_hud.show_level(wanted_level)
		last_known_position = global_position

# Called by anyone who can see the player and is after them or reporting them (a
# guard, officer, camera or civilian): the law knows where they are, and if
# they're somewhere they shouldn't be, that's stars
func report_seen() -> void:
	last_known_position = global_position
	raise_wanted(trespass_stars())

func enter_zone(zone: RestrictedZone) -> void:
	zones_in.append(zone)
	wanted_hud.show_zone(trespass_stars())

func leave_zone(zone: RestrictedZone) -> void:
	zones_in.erase(zone)
	wanted_hud.show_zone(trespass_stars())

# Stars for being seen where they are: 0 out in the open, more in the most
# secure zone they're in
func trespass_stars() -> int:
	var stars: int = 0
	for zone in zones_in:
		stars = maxi(stars, zone.stars())
	return stars

func is_trespassing() -> bool:
	return not zones_in.is_empty()

func shot_someone() -> void:
	raise_wanted(Wanted.SHOT_SOMEONE)

# Called when someone the player hurt dies of it
func add_kill() -> void:
	kills += 1
	raise_wanted(Wanted.level_for_kills(kills))

# What gets a guard's attention: a gun out, or just now shooting, punching
# someone or punching a door or other property
func is_acting_suspicious() -> bool:
	return crime_timer > 0.0 or Items.GUNS.has(get_held_item())

# How deep in a bush the player is, 0 to 1, for darkening the screen edges.
# Nothing while they've just shot or punched, since they aren't hidden then.
func _bush_cover() -> float:
	if not is_hidden():
		return 0.0
	var deepest: float = 0.0
	for bush in get_tree().get_nodes_in_group("bush"):
		if bush.overlaps_body(self):
			deepest = maxf(deepest, bush.cover(self))
	return deepest

# In a bush, where guards can't see them, unless they've just shot or punched
# someone from it
func is_hidden() -> bool:
	return bushes_in > 0 and crime_timer <= 0.0

# Negative for money lost, like a civilian getting away (see GameCharacter._run_for_exit)
func add_money(amount: int) -> void:
	money += amount
	reached_target = reached_target or money >= MONEY_TARGET
	money_hud.show_money(money, MONEY_TARGET)
	money_hud.show_change(amount)

func has_inventory_space() -> bool:
	return inventory.has({})

# ammo is the rounds left in a gun, or -1 for a full magazine
func add_item(item: String, icon: Texture2D, scene: String, ammo: int = -1) -> bool:
	var slot: int = inventory.find({})
	if slot == -1:
		return false
	inventory[slot] = {"item": item, "icon": icon, "scene": scene}
	if Items.GUNS.has(item):
		inventory[slot]["ammo"] = ammo if ammo >= 0 else Items.GUNS[item]["magazine"]
	inventory_hud.show_items(inventory)
	return true

# Pressing the selected slot's key again deselects it
func select_slot(slot: int) -> void:
	selected_slot = -1 if slot == selected_slot else slot
	inventory_hud.show_selected(selected_slot)
	var held: String = get_held_item()
	if Items.GUNS.has(held):
		Sound.play(self, EQUIP_GUN_SOUND, -6.0)

func drop_selected_item() -> void:
	if selected_slot == -1 or inventory[selected_slot].is_empty():
		return
	var pickup: ItemPickup = load(inventory[selected_slot]["scene"]).instantiate()
	pickup.position = position + DROP_OFFSET
	pickup.wait_for_exit = true
	pickup.ammo = inventory[selected_slot].get("ammo", -1)
	get_parent().add_child(pickup)
	Sound.play_at(self, pickup.global_position, DROP_SOUND, -6.0, Sound.NEAR)
	if reloading_slot == selected_slot:
		reloading_slot = -1
		reload_sound.stop()
	inventory[selected_slot] = {}
	inventory_hud.show_items(inventory)

func has_reached_target() -> bool:
	return reached_target

func escape() -> void:
	pause_menu.show_escaped(money)

# Dies like anyone else (a body, or blown apart by a car), then the wasted
# screen plays the aftermath in slow motion and restarts the level
func _on_death() -> void:
	_hide_hud()
	# Full red edges, raised over the wasted screen's blur so they stay bright
	# against the grey.
	damage_vignette.show_health(0.0)
	damage_vignette.layer = $WastedScreen.layer + 1
	super._on_death()
	$WastedScreen.play($Camera2D)

# Cuffed by a guard.
func arrest() -> void:
	if is_dead:
		return
	is_dead = true
	_clear_stun()
	velocity = Vector2.ZERO
	_hide_hud()
	held_sprite.visible = false
	face_direction(Vector2.DOWN)
	left_hand.position = hand_center_offset + Vector2(-CUFFED_HAND_GAP, 0)
	right_hand.position = hand_center_offset + Vector2(CUFFED_HAND_GAP, 0)
	_set_hands_visible(true)
	var cuffs := Sprite2D.new()
	cuffs.texture = HANDCUFFS
	cuffs.position = hand_center_offset
	add_child(cuffs)
	# Blue edges over the blur, the way the red ones stay up on the wasted screen
	damage_vignette.show_full(BUSTED_EDGE_COLOR)
	damage_vignette.layer = $WastedScreen.layer + 1
	$WastedScreen.play($Camera2D, "BUSTED", BUSTED_COLOR, BUSTED_SOUND)

func _hide_hud() -> void:
	_set_cursor(false)
	for hud in [money_hud, inventory_hud, red_dot, wanted_hud]:
		hud.visible = false
	$ObjectiveArrow.queue_free()

# Unlike an NPC the player isn't freed, since the camera and the wasted screen
# live on it.
func _explode() -> void:
	Blood.explosion(get_parent(), global_position, run_over_direction)
	body.visible = false
	head.visible = false
	_set_hands_visible(false)
	$CollisionShape2D.set_deferred("disabled", true)
