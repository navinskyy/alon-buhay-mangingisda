class_name CatchResult
extends Control
## "You caught a fish!" card with Keep / Release.
## Protected species can only be released; a full bag can only release.

signal decided(keep: bool)

@onready var header_label: Label = %HeaderLabel
@onready var new_label: Label = %NewLabel
@onready var icon_rect: TextureRect = %IconRect
@onready var name_label: Label = %NameLabel
@onready var stats_label: Label = %StatsLabel
@onready var quality_label: Label = %QualityLabel
@onready var value_label: Label = %ValueLabel
@onready var notice_label: Label = %NoticeLabel
@onready var keep_button: Button = %KeepButton
@onready var release_button: Button = %ReleaseButton


func _ready() -> void:
	hide()
	keep_button.pressed.connect(_choose.bind(true))
	release_button.pressed.connect(_choose.bind(false))
	UISounds.wire(self)


func is_open() -> bool:
	return visible


func open(species: FishData, fish: FishInstance, info: Dictionary) -> void:
	header_label.text = "You caught a fish!"
	new_label.visible = bool(info.get("new_species", false))
	icon_rect.texture = species.icon
	name_label.text = species.get_display_name()
	stats_label.text = "%.2f kg  ·  %.1f cm" % [fish.weight_kg, fish.length_cm]
	quality_label.text = "%s quality  ·  %s" % [fish.get_quality_name(), species.get_rarity_name()]
	value_label.text = "Worth about %s" % Wallet.format_pesos(int(info.get("value", 0))) if not species.protected else ""
	var notices: PackedStringArray = []
	if species.protected:
		notices.append("Protected species. It must go back to the sea.")
	elif bool(info.get("undersized", false)):
		notices.append("Undersized (under %d cm). Releasing it helps the fish grow back." % int(species.min_legal_length_cm))
	if not bool(info.get("has_room", true)) and not species.protected:
		notices.append("No room in your bag or boat.")
	notice_label.text = "\n".join(notices)
	notice_label.visible = not notices.is_empty()
	keep_button.disabled = species.protected or not bool(info.get("has_room", true))
	show()
	UIAnim.pop_in(get_node(^"Panel") as Control)
	(release_button if keep_button.disabled else keep_button).grab_focus()


func _choose(keep: bool) -> void:
	if not visible:
		return
	hide()
	decided.emit(keep)
