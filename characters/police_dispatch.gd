class_name PoliceDispatch
extends Node

# Sends police after the player once they have 2 stars, more and better armed
# the more stars they have, and replaces any that go down, a few seconds apart.

const POLICE := preload("res://characters/police.tscn")
const SWAT := preload("res://characters/swat.tscn")
const FIRST_STARS := 2
const SWAT_STARS := 5
const TOP_STARS := Wanted.MAX_STARS
# Most officers on the scene at once, and the guns they're handed out (an even split)
const OFFICERS := {2: 2, 3: 4, 4: 6, 5: 6, 6: 8}
const GUNS := {
	2: ["pistol"],
	3: ["pistol", "shotgun"],
	4: ["pistol", "shotgun", "assault_rifle"],
	5: ["shotgun"],
	6: ["assault_rifle"],
}
const FIRST_ARRIVAL := 4.0  # Seconds after reaching 2 stars before the first officer turns up
const ARRIVAL_INTERVAL := 2.5  # Seconds between officers arriving after that
const CHASE_MUSIC := preload("res://assets/audio/music/police_music.ogg")
const MUSIC_VOLUME := -6.0
const MUSIC_FADE_IN := 1.5  # Seconds
const MUSIC_FADE_OUT := 1.0
const SILENT := -60.0

var arrival_timer: float = -1.0
var music: AudioStreamPlayer

@onready var player: Player = get_parent()

func _process(delta: float) -> void:
	if player.is_dead and music:
		_stop_music()
	if player.is_dead or player.wanted_level < FIRST_STARS:
		return
	var stars: int = mini(player.wanted_level, TOP_STARS)
	if music == null:
		_start_music()
	if arrival_timer < 0.0:
		arrival_timer = FIRST_ARRIVAL
	arrival_timer -= delta
	if arrival_timer > 0.0:
		return
	var on_scene: int = get_tree().get_nodes_in_group("police").filter(func(p: Police) -> bool: return not p.is_dead).size()
	if on_scene < OFFICERS[stars]:
		var spot: Variant = _find_spawn_spot()
		if spot != null:
			_send_officer(spot, GUNS[stars].pick_random(), stars >= SWAT_STARS)
	arrival_timer = ARRIVAL_INTERVAL

# Fades in on the Music bus, so the music volume in the options covers it
func _start_music() -> void:
	var song: AudioStreamOggVorbis = CHASE_MUSIC
	song.loop = true
	music = AudioStreamPlayer.new()
	music.stream = song
	music.bus = &"Music"
	music.volume_db = SILENT
	add_child(music)
	music.play()
	create_tween().tween_property(music, "volume_db", MUSIC_VOLUME, MUSIC_FADE_IN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

# Fades out as the player dies or is arrested, under the wasted or busted sound
func _stop_music() -> void:
	var fading: AudioStreamPlayer = music
	music = null
	var tween: Tween = fading.create_tween().set_ignore_time_scale()
	tween.tween_property(fading, "volume_db", SILENT, MUSIC_FADE_OUT)
	tween.tween_callback(fading.queue_free)

func _send_officer(at: Vector2, gun: String, swat: bool) -> void:
	var officer: Police = (SWAT if swat else POLICE).instantiate()
	officer.set_gun(gun)
	officer.position = player.get_parent().to_local(at)
	player.get_parent().add_child(officer)

# A random spot in a random one of the level's PoliceSpawns, or null if it has none
func _find_spawn_spot() -> Variant:
	var spawns: Array[Node] = get_tree().get_nodes_in_group("police_spawn")
	if spawns.is_empty():
		return null
	var spawn: PoliceSpawn = spawns.pick_random()
	# Snapped onto the walkable map, in case part of the circle is in a wall
	return NavigationServer2D.map_get_closest_point(player.get_world_2d().navigation_map, spawn.random_point())
