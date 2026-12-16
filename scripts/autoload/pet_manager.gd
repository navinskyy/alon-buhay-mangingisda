extends Node
## Bantay, the stray aspin puppy who hangs around Aling Rosa's fish stall.
## Feed him a fish on three different days and he comes home with you. From
## then on he follows you everywhere, barks when a fish bites (more time to
## hook), and if you pet him, he digs up a little something each morning.

signal changed
signal barked

const PET_NAME: String = "Bantay"
const FEEDINGS_TO_ADOPT: int = 3
const HOOK_BONUS: float = 0.12
## What he might dig up overnight: [item, quantity].
const FINDS: Array[Array] = [[&"kabibe", 1], [&"bait_bulate", 3], [&"lubid", 1], [&"kabibe", 2], [&"alambre", 1]]

var adopted: bool = false
var feedings: int = 0
var last_fed_day: int = 0
var last_pet_day: int = 0


func _ready() -> void:
	TimeManager.day_changed.connect(_on_day_changed)


## Feeds the stray your least valuable fish (once a day). Returns what happens.
func feed() -> PackedStringArray:
	if adopted:
		return PackedStringArray()
	if last_fed_day == TimeManager.get_day():
		return PackedStringArray(["The puppy is curled up asleep, belly full. Come back tomorrow."])
	var fish: Array[FishInstance] = Cooking.pot_fish(InventoryManager.bag)
	if fish.is_empty():
		return PackedStringArray(["A thin little aspin puppy. He sniffs your bag hopefully...",
			"If only you had a fish to give him."])
	InventoryManager.bag.take_slot(InventoryManager.bag.find_fish(fish[0]))
	InventoryManager.bag_changed.emit()
	feedings += 1
	last_fed_day = TimeManager.get_day()
	changed.emit()
	if feedings >= FEEDINGS_TO_ADOPT:
		adopted = true
		changed.emit()
		ProgressionManager.check_achievements()
		return PackedStringArray(["He gobbles up the %s and wags his whole body." % _fish_name(fish[0]),
			"Then he trots right after you, as if he's always been yours.",
			"Aling Rosa laughs: \"He's chosen you! Call him Bantay. A good guard dog's name.\"",
			"Bantay will follow you everywhere, even into the bangka."])
	return PackedStringArray(["You give him a %s. He wolfs it down and wags his tail." % _fish_name(fish[0]),
		["He lets you scratch behind his ears.", "He follows you a few steps before going back to the stall."][
			mini(feedings - 1, 1)]])


## Pets Bantay (once a day counts).
func pet() -> PackedStringArray:
	if not adopted:
		return feed()
	if last_pet_day == TimeManager.get_day():
		return PackedStringArray(["Bantay rolls over for more belly rubs."])
	last_pet_day = TimeManager.get_day()
	changed.emit()
	AudioManager.play_sfx(&"bark")
	return PackedStringArray(["You scratch Bantay behind the ears. His tail goes like a propeller.",
		"He'll go digging for treasure tonight."])


## Called when a fish bites: Bantay barks to warn you.
func on_bite() -> void:
	if adopted:
		AudioManager.play_sfx(&"bark")
		barked.emit()


func apply_to(stats: FishingStats) -> void:
	if adopted:
		stats.hook_window_bonus += HOOK_BONUS


func _on_day_changed(day: int) -> void:
	if adopted and last_pet_day >= day - 1 and last_pet_day > 0:
		var find: Array = FINDS[(day * 7 + feedings) % FINDS.size()]
		InventoryManager.bag.add_item(find[0], int(find[1]))
		InventoryManager.bag_changed.emit()
		GameManager.notify("%s dug up %d %s for you!" % [PET_NAME, int(find[1]),
			ContentRegistry.display_name(find[0]).get_slice(" (", 0)])


static func _fish_name(fish: FishInstance) -> String:
	var species: FishData = ContentRegistry.get_fish(fish.species_id)
	return species.name_fil if species != null else "fish"


func reset() -> void:
	adopted = false
	feedings = 0
	last_fed_day = 0
	last_pet_day = 0
	changed.emit()


func to_save_data() -> Dictionary:
	return {"adopted": adopted, "feedings": feedings, "fed": last_fed_day, "pet": last_pet_day}


func load_save_data(data: Dictionary) -> void:
	adopted = bool(data.get("adopted", false))
	feedings = int(data.get("feedings", 0))
	last_fed_day = int(data.get("fed", 0))
	last_pet_day = int(data.get("pet", 0))
	changed.emit()
