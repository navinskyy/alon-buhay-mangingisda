extends RefCounted
## The soundtrack: every track loads and loops, every island has music, crossfades switch tracks.


func test_every_track_loads_and_is_long_enough() -> String:
	for id: StringName in AudioManager.MUSIC_PATHS.keys():
		var stream: AudioStream = load(AudioManager.MUSIC_PATHS[id])
		if stream == null:
			return "%s doesn't load" % id
		if stream.get_length() < 20.0:
			return "%s is only %.1f s" % [id, stream.get_length()]
	return ""


func test_every_island_has_day_and_night_music() -> String:
	for region_id: StringName in GameManager.REGION_SCENES.keys():
		var tracks: Array = Game.REGION_MUSIC.get(region_id, [])
		if tracks.size() != 2:
			return "%s has no music" % region_id
		for id: StringName in tracks:
			if not AudioManager.MUSIC_PATHS.has(id):
				return "%s: unknown track %s" % [region_id, id]
	return ""


func test_play_music_switches_and_loops() -> String:
	AudioManager.play_music(&"baybay_day", 0.01)
	var first: StringName = AudioManager.current_music()
	AudioManager.play_music(&"baybay_night", 0.01)
	var second: StringName = AudioManager.current_music()
	var player: AudioStreamPlayer = AudioManager._music_players[AudioManager._music_active]
	var loops: bool = player.stream is AudioStreamOggVorbis and (player.stream as AudioStreamOggVorbis).loop
	AudioManager.stop_music(0.01)
	if first != &"baybay_day" or second != &"baybay_night":
		return "tracks %s then %s" % [first, second]
	return "" if loops else "music doesn't loop"
