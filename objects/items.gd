class_name Items

# Points on each item's 30x30 sprite, measured from its centre with the item
# pointing right: "grip" is where the main hand holds it, "support" is the other
# hand and "muzzle" is where shots come out
const HOLD := {
	"pistol": {"grip": Vector2(-3, 0), "support": Vector2(-3, 0), "muzzle": Vector2(4, -2)},
	"assault_rifle": {"grip": Vector2(-4, 0), "support": Vector2(3, -1), "muzzle": Vector2(8, -2)},
	"shotgun": {"grip": Vector2(-5, 0), "support": Vector2(1, 1), "muzzle": Vector2(9, -2)},
	"taser": {"grip": Vector2(-4, 2), "support": Vector2(-4, 2), "muzzle": Vector2(6, -1)},
	"keycard": {"grip": Vector2(-3, 0), "support": Vector2(-3, 0)},
	"vault_key": {"grip": Vector2(-4, -1), "support": Vector2(-4, -1)},
	"handcuffs": {"grip": Vector2(-3, 0), "support": Vector2(-3, 0)},
}

# spread is the most a shot can stray from the aim, in radians.
const GUNS := {
	"pistol": {"damage": 25, "cooldown": 0.3, "pellets": 1, "spread": 0.03, "automatic": false,
		"magazine": 12, "reload_time": 1.2, "shake": 1.25,
		"sound": preload("res://assets/audio/sfx/guns/gun_shot.ogg")},
	"assault_rifle": {"damage": 15, "cooldown": 0.1, "pellets": 1, "spread": 0.06, "automatic": true,
		"magazine": 30, "reload_time": 2.0, "shake": 2.0},
	"shotgun": {"damage": 10, "cooldown": 0.8, "pellets": 6, "spread": 0.2, "automatic": false,
		"magazine": 6, "reload_time": 2.5, "shake": 5.5},
	# Stuns instead of shooting bullets, so damage, pellets and spread go unused
	"taser": {"damage": 0, "cooldown": 0.5, "pellets": 1, "spread": 0.0, "automatic": false,
		"magazine": 1, "reload_time": 1.5, "shake": 0.75, "taser": true},
}
