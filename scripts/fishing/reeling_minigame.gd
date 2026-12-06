class_name ReelingMinigame
extends Control
## Draws a ReelingSimulation: the water column, the green catch zone, the fish
## and the catch meter. Purely visual; FishingController steps the simulation.

const WATER_TOP: Color = Color("3fb3c0")
const WATER_BOTTOM: Color = Color("0d3f57")
const ZONE_FILL: Color = Color(0.435, 0.749, 0.333, 0.55)
const ZONE_EDGE: Color = Color("6fbf55")
const ZONE_EDGE_HOT: Color = Color("f2c14e")
const METER_BACK: Color = Color("1a1420")
const METER_LOW: Color = Color("d8433a")
const METER_MID: Color = Color("f2c14e")
const METER_HIGH: Color = Color("6fbf55")

var _simulation: ReelingSimulation = null
var _icon: Texture2D = null

@onready var track: Control = %Track
@onready var fish_label: Label = %FishLabel


func _ready() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.draw.connect(_draw_track)


func open(simulation: ReelingSimulation, species: FishData) -> void:
	_simulation = simulation
	_icon = species.icon
	fish_label.text = species.name_fil if FishingManager.is_discovered(species.id) else "???"
	show()


func close() -> void:
	_simulation = null
	hide()


func _process(_delta: float) -> void:
	if visible:
		track.queue_redraw()


func _draw_track() -> void:
	if _simulation == null:
		return
	var bar := Rect2(Vector2(2, 2), Vector2(26, track.size.y - 4))
	var bands: int = 8
	for i: int in bands:
		var band_h: float = bar.size.y / bands
		track.draw_rect(Rect2(bar.position + Vector2(0, i * band_h), Vector2(bar.size.x, ceilf(band_h))),
				WATER_TOP.lerp(WATER_BOTTOM, float(i) / (bands - 1)))
	var zone_top: float = _to_y(bar, _simulation.zone_position + _simulation.zone_size)
	var zone_bottom: float = _to_y(bar, _simulation.zone_position)
	var zone := Rect2(Vector2(bar.position.x, roundf(zone_top)), Vector2(bar.size.x, roundf(zone_bottom - zone_top)))
	track.draw_rect(zone, ZONE_FILL)
	track.draw_rect(zone, ZONE_EDGE_HOT if _simulation.is_fish_in_zone() else ZONE_EDGE, false, 1.0)
	if _icon != null:
		var fish_y: float = roundf(_to_y(bar, _simulation.fish_position) - 8.0)
		var wiggle: float = roundf(sin(Time.get_ticks_msec() / 70.0) * 1.0)
		track.draw_texture(_icon, Vector2(bar.position.x + 5 + wiggle, fish_y))
	var meter := Rect2(Vector2(bar.end.x + 4, bar.position.y), Vector2(6, bar.size.y))
	track.draw_rect(meter, METER_BACK)
	var fill_h: float = roundf((meter.size.y - 2) * _simulation.progress)
	var color: Color = METER_LOW if _simulation.progress < 0.3 else METER_MID if _simulation.progress < 0.7 else METER_HIGH
	track.draw_rect(Rect2(Vector2(meter.position.x + 1, meter.end.y - 1 - fill_h), Vector2(4, fill_h)), color)


func _to_y(bar: Rect2, value: float) -> float:
	return bar.end.y - clampf(value, 0.0, 1.0) * bar.size.y
