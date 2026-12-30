extends Node
## Plays every sound. Autoload: Sound.play("wall") plays audio/wall.ogg,
## or picks one of wall_1, wall_2 and wall_3 so it never sounds copied and pasted.
## Volumes and mute are done on the audio buses, so they change straight away.

const SONG_LENGTH := 42

var note := 0                                # where he is up to in the song
var players: Array[AudioStreamPlayer] = []
var next_player := 0
var song_player: AudioStreamPlayer
var air: AudioStreamPlayer                   # quiet night air. No tune
var choices := {}                            # sound name -> the files it can use


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in 16:
		players.append(make_player("Effects"))
	air = make_player("Music")
	air.stream = load("res://audio/night_air.ogg")
	air.stream.loop = true
	air.volume_linear = 0.32
	air.play()
	apply_settings()


func make_player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


## Muting the main bus cuts everything off at once, even sounds already playing.
func apply_settings() -> void:
	AudioServer.set_bus_mute(0, not Save.settings.sound)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Music"), Save.settings.music)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Effects"), Save.settings.effects)


func play(sound: String, pitch := 1.0, volume := 1.0) -> void:
	if not choices.has(sound):
		var files: Array = []
		for file: String in [sound, sound + "_1", sound + "_2", sound + "_3"]:
			if ResourceLoader.exists("res://audio/%s.ogg" % file):
				files.append(load("res://audio/%s.ogg" % file))
		choices[sound] = files
	var player := players[next_player]
	next_player = (next_player + 1) % players.size()
	player.stream = choices[sound].pick_random()
	player.pitch_scale = pitch * randf_range(0.96, 1.04)
	player.volume_linear = volume
	player.play()


## Plays the next bar of Twinkle Twinkle. It starts as a kalimba and a harp, and more
## instruments join in the longer he goes. Returns true when he finishes the whole song.
func lantern_note() -> bool:
	note += 1
	fade_song(0.5)
	song_player = make_player("Music")
	song_player.stream = load("res://audio/song/%02d.ogg" % note)
	song_player.finished.connect(song_player.queue_free)
	song_player.play()
	if note < SONG_LENGTH:
		return false
	note = 0
	return true


## Back to the first note. Happens when he touches a wall or gets hit.
func restart_song() -> void:
	if note > 0:
		fade_song(0.35)
	note = 0


## Lets the last bar die away, so chords don't pile up.
func fade_song(seconds: float) -> void:
	if is_instance_valid(song_player):
		var old := song_player
		var tween := create_tween()
		tween.tween_property(old, "volume_linear", 0.0, seconds)
		tween.tween_callback(old.queue_free)
	song_player = null
