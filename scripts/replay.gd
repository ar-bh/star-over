class_name Replay
extends Node2D
## Remembers the last few seconds, keeps the coolest bit, and plays it back over the whole screen.

@export var lantern_scene: PackedScene
@export var gold_lantern_scene: PackedScene
@export var blot_scene: PackedScene
@export var find_scene: PackedScene

@onready var game: Game = owner

var film: Array[Dictionary] = []
var film_time := 0.0
var waiting := {}        # a cool moment that is still happening
var clip := {}           # the best one so far
var playhead := 0.0
var held := 0.0
var actors := {}         # copies of lanterns and monsters, by their number
var camera_was := {}


func forget() -> void:
	stop()
	film.clear()
	film_time = 0.0
	waiting = {}
	clip = {}


func has_clip() -> bool:
	return not clip.is_empty()


## Something cool happened. The highest score of the run becomes the replay.
func moment(score: float, title: String) -> void:
	if game.mode != Game.Mode.PLAY:
		return
	if waiting and film_time - waiting.time < 1.0:  # moments close together add up
		waiting.score += score
		if score >= waiting.top:
			waiting.top = score
			waiting.title = title
			waiting.time = film_time
		return
	if waiting:
		finish()
	if clip.is_empty() or score >= clip.score:
		waiting = {"score": score, "top": score, "title": title, "time": film_time}


func record(delta: float) -> void:
	film_time += delta
	if film.is_empty() or film_time - film[-1].time >= 1.0 / 30.0:
		film.append(take_picture())
		if film.size() > 90:
			film.pop_front()
	if waiting and film_time > waiting.time + 0.8:
		finish()


func take_picture() -> Dictionary:
	var things := {}
	for l: Lantern in game.tower.lanterns.get_children():
		if not l.is_queued_for_deletion():
			things[l.get_instance_id()] = {"at": l.position, "bob": l.look.position.y, "gold": l.gold, "colour": l.colour}
	for f: Find in game.tower.finds.get_children():
		if not f.is_queued_for_deletion():
			things[f.get_instance_id()] = {"at": f.position, "kind": f.kind, "item": f.item}
	for b: Blot in game.tower.blots.get_children():
		things[b.get_instance_id()] = {"at": b.position, "face": b.face_now()}
	return {"time": film_time, "at": game.star.position, "pose": game.star.pose(), "trail": game.star.boost > 1.2 or game.star.act in ["dash", "flip"],
		"heat": (game.star.boost - 1.0) / (game.star.speed_max - 1.0), "dark": game.dark.position.y, "band": game.band, "goal": game.goal,
		"things": things, "bits": game.effects.bits.slice(-45).map(func(b: Dictionary) -> Dictionary: return b.duplicate())}


## Cuts the clip out of the film.
func finish() -> void:
	if waiting.is_empty():
		return
	var best := waiting
	waiting = {}
	if clip and best.score < clip.score:
		return
	best.film = film.filter(func(f: Dictionary) -> bool: return f.time > best.time - 1.15 and f.time < best.time + 0.8)
	if best.film.size() > 8:
		clip = best


func play() -> void:
	if not has_clip():
		return
	if not game.replaying:
		camera_was = {"at": game.camera.position, "zoom": game.camera.zoom, "dark": game.dark.position.y}
	game.replaying = true
	playhead = clip.film[0].time
	held = 0.0
	game.tower.lanterns.hide()
	game.tower.blots.hide()
	game.tower.finds.hide()
	game.vignette.hide()
	game.star.z_index = 0
	game.star.modulate.a = 1.0
	game.star.dead = false
	game.camera.offset = Vector2.ZERO
	game.effects.ghosts.list.clear()
	game.ui.show_replay(clip.title)


func stop() -> void:
	for actor: Node in actors.values():
		actor.queue_free()
	actors.clear()
	game.tower.lanterns.show()
	game.tower.blots.show()
	game.tower.finds.show()
	if game.replaying:  # put the end of the run back, behind the results
		game.replaying = false
		game.star.dead = true
		game.star.z_index = 1
		game.effects.bits.clear()
		game.effects.clear_trail()
		game.dark.position.y = camera_was.dark
		game.place_goal_line()
		game.place_world()


func _process(delta: float) -> void:
	if not game.replaying:
		return
	game.clock += delta
	var frames: Array = clip.film
	var end: float = frames[-1].time
	if playhead >= end:
		held += delta
		if held > 0.55:
			stop()
			game.ui.show_results()
			return
	else:  # slowest right at the good part
		var slow := clampf((absf(playhead - clip.time) - 0.06) / 0.3, 0.0, 1.0)
		playhead = minf(end, playhead + delta * lerpf(0.16, 0.75, slow))
	game.ui.replay_progress((playhead - frames[0].time) / (end - frames[0].time), playhead >= clip.time - 0.03)

	var i := 0
	while i < frames.size() - 2 and frames[i + 1].time <= playhead:
		i += 1
	show_between(frames, i, clampf(inverse_lerp(frames[i].time, frames[i + 1].time, playhead), 0.0, 1.0))


## Shows a point between picture i and the next one, so slow motion stays smooth.
func show_between(frames: Array, i: int, u: float) -> void:
	var a: Dictionary = frames[i]
	var b: Dictionary = frames[i + 1]
	game.star.position = a.at.lerp(b.at, u)
	game.star.show_pose(a.pose)
	game.dark.position.y = lerpf(a.dark, b.dark, u)
	game.effects.bits.assign(a.bits)
	game.effects.trail.visible = a.trail
	game.effects.trail.heat = a.heat
	game.effects.trail.points.clear()
	var from := maxi(0, i - 10)
	for n in range(from, i + 1):
		game.effects.trail.points.append({"at": frames[n].at, "life": (n - from + 1.0) / (i - from + 1.0)})
	game.effects.trail.points.append({"at": game.star.position, "life": 1.0})
	game.best_line.visible = a.goal > 0
	game.best_line.position.y = Rules.height_to_y(a.goal)

	for id: int in actors:
		actors[id].visible = a.things.has(id)
	for id: int in a.things:
		var thing: Dictionary = a.things[id]
		var actor := get_actor(id, thing)
		actor.position = thing.at.lerp(b.things[id].at, u) if b.things.has(id) else thing.at
		if actor is Blot:
			actor.show_face(thing.face)
		elif actor is Lantern:
			actor.look.position.y = thing.bob

	# zoom right in on him at the best bit
	var close := clampf(1.0 - absf(playhead - clip.time) / 0.5, 0.0, 1.0)
	var zoom := lerpf(1.15, 1.6, smoothstep(0.0, 1.0, close))
	var view := game.screen() / zoom
	var x := Rules.WIDTH / 2.0
	if view.x < Rules.WIDTH:
		x = clampf(game.star.position.x, view.x / 2.0, Rules.WIDTH - view.x / 2.0)
	game.camera.zoom = Vector2.ONE * zoom
	game.camera.position = Vector2(x, game.star.position.y)
	var top := game.star.position.y - view.y / 2.0
	game.background.follow(top, view.y, a.band, true)
	game.place_walls(top)
	game.constellation.show_number(a.band)


func get_actor(id: int, thing: Dictionary) -> Node2D:
	if actors.has(id):
		return actors[id]
	var actor: Node2D
	if thing.has("face"):
		actor = blot_scene.instantiate()
	elif thing.has("item"):
		actor = find_scene.instantiate()
		actor.kind = thing.kind
		actor.item = thing.item
	else:
		actor = (gold_lantern_scene if thing.gold else lantern_scene).instantiate()
		actor.colour = thing.colour
	add_child(actor)
	actors[id] = actor
	return actor
