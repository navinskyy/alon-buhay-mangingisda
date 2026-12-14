extends RefCounted
## Weather rules, day/night light, sleeping and the HUD weather icon.


func test_transitions_are_probabilities() -> String:
	for row: Array in Weather.TRANSITIONS:
		var total: float = 0.0
		for p: float in row:
			total += p
		if not is_equal_approx(total, 1.0):
			return "a transition row sums to %.3f" % total
	return ""


func test_weather_changes_and_is_seeded() -> String:
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 9
	b.seed = 9
	var seen: Dictionary = {}
	var kind: Weather.Kind = Weather.Kind.CLEAR
	var other: Weather.Kind = Weather.Kind.CLEAR
	for i: int in 400:
		kind = Weather.next(kind, a)
		other = Weather.next(other, b)
		if kind != other:
			return "same seed gave different weather"
		seen[kind] = true
	return "" if seen.size() == 4 else "only saw %d kinds of weather" % seen.size()


func test_daylight_curve() -> String:
	if Weather.daylight(2.0) != 0.0 or Weather.daylight(12.0) != 1.0 or Weather.daylight(22.0) != 0.0:
		return "night/noon daylight wrong"
	if not (Weather.daylight(5.5) > 0.0 and Weather.daylight(5.5) < 1.0):
		return "no dawn"
	if not (Weather.daylight(18.5) > 0.0 and Weather.daylight(18.5) < 1.0):
		return "no dusk"
	return ""


func test_night_is_dark_and_rain_is_gloomy() -> String:
	var noon: Color = Weather.world_tint(12.0, Weather.Kind.CLEAR)
	var night: Color = Weather.world_tint(23.0, Weather.Kind.CLEAR)
	var rainy: Color = Weather.world_tint(12.0, Weather.Kind.RAIN)
	if not (night.v < noon.v * 0.7 and rainy.v < noon.v and rainy.v > night.v):
		return "noon %.2f, rain %.2f, night %.2f" % [noon.v, rainy.v, night.v]
	return ""


func test_lights_on_at_night_and_in_storms() -> String:
	if Weather.lights_on(12.0, Weather.Kind.CLEAR) or not Weather.lights_on(22.0, Weather.Kind.CLEAR):
		return "clear-day lights wrong"
	if not Weather.lights_on(12.0, Weather.Kind.STORM):
		return "no lights in a daytime storm"
	return ""


func test_ids_round_trip() -> String:
	for kind: int in Weather.IDS.size():
		if Weather.from_id(Weather.id(kind as Weather.Kind)) != kind:
			return "id round trip failed for %d" % kind
	return "" if Weather.from_id(&"nonsense") == Weather.Kind.CLEAR else "unknown id should be clear"


func test_sleep_hours() -> String:
	for hour: float in [18.0, 21.5, 0.5, 4.9]:
		if not Home.can_sleep_at(hour):
			return "can't sleep at %.1f" % hour
	for hour: float in [5.0, 9.0, 17.9]:
		if Home.can_sleep_at(hour):
			return "can sleep at %.1f" % hour
	return ""


func test_minutes_until_morning() -> String:
	var game_script: Script = load("res://scripts/main/game.gd")
	var from_10pm: float = game_script.call(&"minutes_until_morning", 22.0 * 60.0)
	var from_2am: float = game_script.call(&"minutes_until_morning", 1440.0 + 2.0 * 60.0)
	if not is_equal_approx(from_10pm, 8.0 * 60.0) or not is_equal_approx(from_2am, 4.0 * 60.0):
		return "got %.0f and %.0f" % [from_10pm, from_2am]
	return ""


func test_hud_weather_icon() -> String:
	if HUD.weather_icon_key(Weather.Kind.CLEAR, 12.0) != "sun" or HUD.weather_icon_key(Weather.Kind.CLEAR, 23.0) != "moon":
		return "sun/moon wrong"
	if HUD.weather_icon_key(Weather.Kind.STORM, 23.0) != "storm":
		return "storm icon wrong"
	return ""
