extends Node
## Plays every sound. Autoload: Sound.play("wall") plays audio/wall.wav.

## Twinkle Twinkle Little Star, in half steps up from C. Each lantern plays the next note.
const SONG: Array[int] = [0,0,7,7,9,9,7, 5,5,4,4,2,2,0, 7,7,5,5,4,4,2, 7,7,5,5,4,4,2, 0,0,7,7,9,9,7, 5,5,4,4,2,2,0]
const BASS: Array[int] = [0,0,0,0,5,5,0, 5,5,0,0,7,7,0, 0,0,5,5,0,0,7, 0,0,5,5,0,0,7, 0,0,0,0,5,5,0, 5,5,0,0,7,7,0]

var on := true
var players: Array[AudioStreamPlayer] = []
var next_player := 0
var note := 0            # where the run is up to in the song
var menu_note := 0
var menu_wait := 0.9
var menu_music := true


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in 24:
		var player := AudioStreamPlayer.new()
		add_child(player)
		players.append(player)


func play(sound: String, pitch := 1.0, volume := 1.0, delay := 0.0) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	if not on:
		return
	var player := players[next_player]
	next_player = (next_player + 1) % players.size()
	player.stream = load("res://audio/%s.wav" % sound)
	player.pitch_scale = pitch
	player.volume_linear = volume
	player.play()


func half_steps(n: int) -> float:
	return pow(2.0, n / 12.0)


## The next note of the song. Returns true when the whole song has been played.
func lantern_note() -> bool:
	var i := note % SONG.size()
	note += 1
	play("bell", half_steps(SONG[i]))
	play("bass", half_steps(BASS[i]))
	if i % 7 == 6:  # a little run at the end of each line
		var extra := [4, 7, 12]
		for k in 3:
			play("bell", half_steps(SONG[i] + extra[k]), 0.3, 0.11 + k * 0.08)
	return i == SONG.size() - 1


func _process(delta: float) -> void:
	if not menu_music:
		menu_wait = 0.9
		return
	menu_wait -= delta
	if menu_wait > 0.0:
		return
	var i := menu_note % SONG.size()
	menu_note += 1
	play("bell", half_steps(SONG[i] - 12), 0.32)
	if i % 2 == 0:
		play("bell", half_steps(BASS[i] - 24), 0.18)
	menu_wait = 1.04 if i % 7 == 6 else 0.52
