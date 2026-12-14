class_name Wanted

# How hard the law is after the player, from 0 to MAX_STARS stars.

const MAX_STARS := 6
const CAUGHT := 1
const PUNCHED_SOMEONE := 1
const SAW_GUN := 1
const ON_CAMERA := 1
const TRESPASSING := 1
const HIGH_SECURITY := 2
const SHOT_SOMEONE := 2
const KILLS_PER_STAR := 5

static func level_for_kills(kills: int) -> int:
	if kills <= 0:
		return 0
	return mini(SHOT_SOMEONE + floori(float(kills) / KILLS_PER_STAR), MAX_STARS)
