class_name Game
extends Node2D
## Runs the whole game: slow motion, catching lanterns, crashes, close calls,
## the camera, and starting and ending a run.

enum Mode { READY, PLAY, DEAD }

const TICK := 1.0 / 120.0   # matches Physics > Common > Physics Ticks per Second

@export_group("Slow motion")
@export var aim_slow := 0.12        ## World speed while aiming, low down
@export var aim_slow_high := 0.5    ## World speed while aiming, high up
@export var near_slow := 0.13       ## World speed during a close call
@export var near_time := 0.42       ## How long it lasts
@export var hero_slow := 0.14       ## World speed when he breaks a constellation
@export var hero_time := 0.6
@export var save_slow := 0.09       ## World speed while he can save himself
@export_group("Close calls")
@export var near_miss := 30.0       ## How close counts, in pixels
@export var dodge_rest := 2.5       ## Seconds before the next one can happen
@onready var star: Star = $Star
@onready var tower: Tower = $Tower
@onready var effects: Effects = $Effects
@onready var dark: Dark = $Dark
@onready var background: Background = $Background
@onready var walls: Node2D = $Walls
@onready var constellation: Constellation = $Constellation
@onready var best_line: Node2D = $BestLine
@onready var camera: Camera2D = $Camera
@onready var vignette: TextureRect = $Vignette/Shade
@onready var replay: Replay = $Replay
@onready var ui: UI = $UI

var mode := Mode.READY
var replaying := false
var clock := 0.0            # real time
var time := 0.0             # world time, slows down with everything else
var height := 0.0           # best height this run, in metres
var highest_y := 0.0
var camera_top := 0.0
var look_at := 0.55         # where on the screen he sits, 0 top to 1 bottom
var band := 0               # next constellation
var goal := 0               # best height to beat, 0 if there isn't one
var lanterns_caught := 0
var found_now: Array = []    # what he found this run, as [kind, item]
var streak := 0
var shake := 0.0
var zoom := 0.0
var near_left := 0.0
var near_strength := 1.0
var hero_left := 0.0
var last_dodge := -9.0
var last_blot: Blot


func _ready() -> void:
	reset()


func screen() -> Vector2:
	return get_viewport_rect().size


func reset() -> void:
	mode = Mode.READY
	replaying = false
	height = 0.0
	highest_y = 0.0
	band = 0
	goal = Save.best + 1 if Save.best >= 8 else 0
	lanterns_caught = 0
	found_now = []
	streak = 0
	shake = 0.0
	zoom = 0.0
	near_left = 0.0
	hero_left = 0.0
	look_at = 0.55
	last_blot = null
	camera_top = -screen().y * 0.68
	Sound.restart_song()
	replay.forget()
	effects.reset()
	star.reset()
	tower.reset()
	dark.position.y = 190.0
	background.tone = 0.0
	place_goal_line()
	place_world()


## Straight back in, no title screen.
func star_over() -> void:
	reset()
	ui.show_guide()


func go_home() -> void:
	Save.store()
	reset()
	ui.show_home()


# ---------- the rules, 120 times a second ----------

func _physics_process(_delta: float) -> void:
	if replaying:
		return
	clock += TICK
	var speed := world_speed()
	step(TICK * speed)
	var big := near_left > 0.0 or star.save_left > 0.0 or hero_left > 0.0
	var want := (near_strength if near_left > 0.0 else 1.0) if big else 0.0
	zoom = lerpf(zoom, want, 0.12 if big else 0.05)
	shake = maxf(0.0, shake - TICK)


func world_speed() -> float:
	var speed := 1.0
	if star.freeze_left > 0.0:
		return speed
	if star.aiming and mode == Mode.PLAY and star.can_dash():
		speed = lerpf(aim_slow, aim_slow_high, Rules.difficulty(height))
	if near_left > 0.0:  # snaps slow, eases back
		near_left -= TICK
		speed = minf(speed, lerpf(1.0, near_slow, clampf(near_left / 0.14, 0.0, 1.0)))
	if star.save_left > 0.0:
		speed = minf(speed, save_slow)
	if hero_left > 0.0:
		hero_left -= TICK
		speed = minf(speed, lerpf(1.0, hero_slow, clampf(hero_left / 0.25, 0.0, 1.0)))
	return speed


func step(delta: float) -> void:
	time += delta
	effects.move(delta, TICK)
	star.tick(TICK)
	star.safe = maxf(0.0, star.safe - delta)
	if star.freeze_left > 0.0:
		star.freeze_left -= TICK
		return
	star.move(delta)
	if mode == Mode.DEAD:
		return
	effects.trail.points.append({"at": star.position, "life": 1.0})

	for lantern: Lantern in tower.lanterns.get_children():
		lantern.move(time)
		if not lantern.is_queued_for_deletion() and star.position.distance_to(lantern.position) < Lantern.REACH:
			catch_lantern(lantern)
	for find: Find in tower.finds.get_children():
		find.move(time)
		if not find.is_queued_for_deletion() and star.position.distance_to(find.position) < Find.REACH:
			catch_find(find)
	for blot: Blot in tower.blots.get_children():
		blot.move(delta, time)
		check_blot(blot)
	for thorns: Thorns in tower.thorns.get_children():
		check_thorns(thorns)

	if star.dizzy > 0.0:
		star.dizzy -= delta
		if star.dizzy <= 0.0 and star.act == "hurt":
			star.start("fall")
	if mode == Mode.PLAY:
		replay.record(delta)
		climb()
		raise_dark(delta)


func catch_lantern(lantern: Lantern) -> void:
	star.touch_lantern()
	lanterns_caught += 1
	streak += 1
	var colour: Color = Color("ffe14a") if lantern.gold else [Color("ff8f7a"), Color("ff6fae"), Color("ffc24d")][lantern.colour]
	effects.burst(lantern.position, colour, 12 + mini(streak, 10) * 2, 220.0 + mini(streak, 10) * 14.0)
	if streak % 5 == 0:
		effects.ring(lantern.position)
	if lantern.gold:  # fills him right up with dashes
		star.dashes = star.max_dashes
		effects.ring(lantern.position, 1.2)
		effects.spray(lantern.position, 16, 330.0, "star", Color("fff6cf"), 4.0, 8.0)
		Sound.play("gold")
	buzz(30 if lantern.gold else 8)
	star.freeze_left = 0.07 if lantern.gold else 0.03
	if Sound.lantern_note():  # the whole song in one run
		hero_left = maxf(hero_left, 0.5)
		ui.pop_height()
		effects.boom(star.position, Save.wearing.boom)
		effects.boom(star.position, "confetti")
		effects.ring(star.position, 1.3)
	lantern.queue_free()


## He found something new. It goes in the collection and he puts it on.
func catch_find(find: Find) -> void:
	replay.moment(8.0, "Found it!")
	star.touch_lantern()
	Save.find(find.kind, find.item)
	found_now.append([find.kind, find.item])
	hero_left = maxf(hero_left, 0.55)
	star.safe = maxf(star.safe, 0.6)
	star.freeze_left = 0.09
	shake = maxf(shake, 0.2)
	effects.boom(find.position, Save.wearing.boom)
	effects.ring(find.position)
	effects.ring(find.position, 1.35)
	Sound.play("found")
	buzz(50)
	ui.show_found(find.kind, find.item)
	find.queue_free()


func check_blot(blot: Blot) -> void:
	var gap := star.position - blot.position
	# on a wall he can't resist pulling faces at them
	if star.wall != 0 and not star.aiming and star.act_time > 0.45 and gap.length() < 200.0 and mode == Mode.PLAY:
		star.teasing = 0.12
		star.facing = -1.0 if gap.x > 0.0 else 1.0
		if not blot.dared and star.act_time > 0.8:
			blot.dared = true
			blot.get_angry()

	var since := clock - last_dodge
	var second := since < 0.9 and blot != last_blot and near_strength == 1.0
	if star.on_purpose > 0.0 and (since > dodge_rest or second) and star.safe <= 0.0 and star.dizzy <= 0.0 \
			and gap.length() >= Blot.REACH and time > blot.dodge_rest and blot.is_close_call(star, near_miss):
		blot.dodge_rest = time + 0.6
		last_blot = blot
		if since < 0.9:
			close_call((star.position + blot.position) / 2.0, 9.0, "Double dodge!", true)
		else:
			close_call((star.position + blot.position) / 2.0, 3.0, "So close!")
		star.facing = -1.0 if gap.x > 0.0 else 1.0
		blot.get_angry()

	if gap.length() < Blot.REACH and star.dizzy <= 0.0 and star.safe <= 0.0:
		blot.mad = 0.0
		blot.smug = 1.4
		crash(gap.normalized())


func check_thorns(thorns: Thorns) -> void:
	var y := thorns.position.y
	if star.dizzy <= 0.0 and star.safe <= 0.0:
		var away := thorns.hit(star.position)
		if away != Vector2.ZERO:
			crash(away)
	if not thorns.passed and star.position.y < y - 4.0 and thorns.star_was >= y - 4.0 and star.dizzy <= 0.0:
		thorns.passed = true
		if star.on_purpose > 0.0:
			var room := maxf(0.0, thorns.gap_width / 2.0 - Rules.RADIUS - absf(star.position.x - thorns.gap_x))
			close_call(Vector2(star.position.x, y), 5.0 + 3.0 * (1.0 - clampf(room / 40.0, 0.0, 1.0)), "Squeezed through!")
			for dir: float in [-1.0, 1.0]:
				effects.burst(Vector2(thorns.gap_x + dir * thorns.gap_width / 2.0, y), Color("ff5a7d"), 7, 200.0)
	thorns.star_was = star.position.y


func crash(away: Vector2) -> void:
	near_left = 0.0
	streak = 0
	shake = 0.25
	star.crash(away)
	Sound.restart_song()
	effects.burst(star.position, Color("ff5a7d"), 12)
	Sound.play("crash")
	buzz(60)


## The world slows down. score decides which moment becomes the replay.
func close_call(at: Vector2, score: float, title: String, double := false) -> void:
	replay.moment(score, title)
	last_dodge = clock
	near_strength = 1.9 if double else 1.0
	near_left = near_time * near_strength
	star.teasing = near_left + 0.12
	effects.ring(at)
	effects.burst(at, Color.WHITE, 7, 260.0)
	Sound.play("close_call")
	if double:
		effects.ring(star.position, 1.35)
		effects.spray(star.position, 18, 360.0, "star", Color("ffdf6e"), 4.0, 8.0)
		shake = 0.18
		Sound.play("double")


func star_is_dashing() -> void:
	if mode == Mode.READY:
		mode = Mode.PLAY
		ui.show_play()
	elif clock - last_dodge > dodge_rest and star.position.y + Rules.RADIUS > dark.position.y - 26.0 and star.pull().y < 0.0:
		close_call(star.position + Vector2(0.0, Rules.RADIUS), 4.0, "Out of the dark!")


func star_saved_himself() -> void:
	replay.moment(6.0, "Saved it!")
	effects.ring(star.position)
	effects.burst(star.position, Color("fff6cf"), 16, 340.0)
	Sound.play("saved")


func climb() -> void:
	var metres := maxf(0.0, -(star.position.y + 26.0) / Rules.METRE)
	if metres <= height:
		return
	height = metres
	ui.set_height(int(height))
	if height >= Rules.constellation_height(band):
		smash_constellation()
	if goal > 0 and height >= goal:
		beat_best()


func smash_constellation() -> void:
	replay.moment(4.0, "Breakthrough!")
	var y := constellation.position.y
	for point in constellation.star_points().slice(1, 7):
		var at := point + Vector2(0.0, y)
		for k in 5:
			effects.add_bit(at, Vector2((at.x - star.position.x) * 1.5 + randf_range(-150.0, 150.0), randf_range(-330.0, 90.0)), randf_range(6.0, 12.0), Color("ffdf6e") if k % 2 else Color("fff6cf"), randf_range(0.8, 1.5), "star", 260.0)
	band += 1
	hero_left = hero_time
	star.safe = maxf(star.safe, 0.5)
	star.freeze_left = 0.09
	shake = 0.45
	effects.ring(Vector2(star.position.x, y))
	effects.ring(Vector2(star.position.x, y), 1.35)
	effects.boom(Vector2(star.position.x, y), Save.wearing.boom)
	Sound.play("breakthrough")
	ui.pop_height()
	buzz(50)


func beat_best() -> void:
	replay.moment(5.0, "New best!")
	goal = 0
	hero_left = maxf(hero_left, 0.4)
	shake = maxf(shake, 0.2)
	effects.spray(star.position, 40, 460.0, "square", Color.TRANSPARENT, 4.0, 8.0, 330.0, 1.6)
	effects.ring(star.position, 1.2)
	Sound.play("new_best")
	ui.pop_height()
	place_goal_line()


func raise_dark(delta: float) -> void:
	# it ignores most of the slow motion while he aims, so he can't wait forever
	var passed := TICK * 0.45 if star.aiming else delta
	dark.position.y -= dark.speed(height) * star.boost * passed
	highest_y = minf(highest_y, star.position.y)
	dark.position.y = minf(dark.position.y, highest_y + screen().y * 0.45 + 70.0)
	if star.wall == 0 and star.velocity.y > 0.0 and star.position.y > 2.0:
		star.position.y = minf(star.position.y, dark.position.y)
	if star.position.y + Rules.RADIUS * 0.3 > dark.position.y:
		die()


func die() -> void:
	mode = Mode.DEAD
	replay.finish()
	near_left = 0.0
	hero_left = 0.0
	shake = 0.2
	star.die()
	effects.burst(star.position, Color("ffdf6e"), 16, 260.0)
	Sound.play("die")
	Sound.restart_song()
	var metres := int(height)
	var new_best := metres > Save.best
	if new_best:
		Save.best = metres
	Save.store()
	ui.run_over(metres, new_best)
	await get_tree().create_timer(0.65).timeout
	if mode != Mode.DEAD:
		return
	if replay.has_clip():
		replay.play()
	else:
		ui.show_results()


func buzz(milliseconds: int) -> void:
	if Save.settings.vibration:
		Input.vibrate_handheld(milliseconds)


# ---------- camera and scenery ----------

func _process(delta: float) -> void:
	if replaying:
		return
	if mode != Mode.DEAD:
		# going up shows more above him, falling shows more below
		var want := 0.6
		if star.wall == 0 and not star.grounded:
			var v := star.velocity.y
			want = 0.6 + 0.18 * clampf(-v / 800.0, 0.0, 1.0) if v < 0.0 else 0.6 - 0.12 * clampf(v / 900.0, 0.0, 1.0)
		look_at = lerpf(look_at, want, minf(1.0, delta * (9.0 if want > look_at else 3.0)))
		var target := minf(-screen().y * 0.68, star.position.y - screen().y * look_at)
		camera_top = lerpf(camera_top, target, minf(1.0, delta * 13.0))
	tower.build(camera_top, screen().y, band)
	place_world()


func place_world() -> void:
	# scrolling down to the collection slides the whole world up
	var middle := Vector2(Rules.WIDTH / 2.0, camera_top + screen().y * (0.5 + ui.page))
	var close := 1.0 + zoom * 0.16
	camera.zoom = Vector2.ONE * close
	camera.position = star.position + (middle - star.position) / close  # zooms in on him
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * (shake * 22.0 if Save.settings.shake else 0.0)
	camera.reset_smoothing()
	background.follow(camera_top, screen().y, band)
	place_walls(camera_top)
	constellation.show_number(band)
	vignette.visible = mode == Mode.PLAY and ((star.aiming and not star.grounded) or zoom > 0.3)


## The wall picture repeats every 1200 pixels, so it can jump up without you noticing.
func place_walls(top: float) -> void:
	walls.position.y = floorf(top / 1200.0) * 1200.0


func place_goal_line() -> void:
	best_line.visible = goal > 0
	best_line.position.y = Rules.height_to_y(goal)
