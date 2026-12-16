class_name DishData
extends ItemData
## A home-cooked Filipino dish. Cooked at the kalan from ingredients and fish,
## carried in the bag, and eaten for a buff that lasts some in-game hours.
## Only one meal's buff is active at a time: eating again replaces it.

enum Buff {
	REEL,      ## Reel the fish in faster (+reel power).
	ZONE,      ## A wider catch zone.
	PATIENCE,  ## The catch meter drains slower.
	HOOK,      ## More time to hook after a bite.
	LUCK,      ## Rarer fish bite more often.
	SPEED,     ## Walk faster.
}

const BUFF_NAMES: PackedStringArray = ["Malakas", "Steady hands", "Patience", "Quick hands", "Suwerte",
	"Busog at mabilis"]

## item id -> quantity
@export var ingredients: Dictionary = {}
## How many fish (any kind, the least valuable first) go into the pot.
@export var fish_needed: int = 0
@export var buff: Buff = Buff.REEL
@export var strength: float = 0.2
## In-game hours the buff lasts.
@export var hours: float = 6.0


## "Reel power +0.25 for 6 h" style text.
func buff_text() -> String:
	var effect: String
	match buff:
		Buff.REEL:
			effect = "Reel power +%.2f" % strength
		Buff.ZONE:
			effect = "Catch zone +%d%%" % roundi(strength * 100.0)
		Buff.PATIENCE:
			effect = "The fish slips away %d%% slower" % roundi(strength * 100.0)
		Buff.HOOK:
			effect = "+%.2f s to hook a bite" % strength
		Buff.LUCK:
			effect = "Rare fish x%.1f" % (1.0 + strength)
		_:
			effect = "Walk %d%% faster" % roundi(strength * 100.0)
	return "%s: %s for %d h" % [BUFF_NAMES[buff], effect, roundi(hours)]


## Applies this dish's buff to the fishing stats.
func apply_to(stats: FishingStats) -> void:
	match buff:
		Buff.REEL:
			stats.reel_power += strength
		Buff.ZONE:
			stats.catch_zone += strength
		Buff.PATIENCE:
			stats.loss_multiplier *= 1.0 - strength
		Buff.HOOK:
			stats.hook_window_bonus += strength
		Buff.LUCK:
			stats.rare_multiplier *= 1.0 + strength
