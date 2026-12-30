class_name Star
extends Node2D
## The star: dragging, dashing, walls, and which drawing to show.
## game.gd calls tick() and move() so slow motion affects everything the same way.

@export_group("Dash")
@export var power := 6.2            ## How hard a pull launches him
@export var max_pull := 140.0       ## Longest drag that counts
@export var dash_time := 0.13       ## Gravity is weak for this long after a launch
@export var dash_gravity := 0.25    ## How weak
@export var freeze_time := 0.05     ## Tiny hold before he goes
@export var max_dashes := 3
@export_group("Speed")
@export var speed_up := 0.05        ## Each lantern makes him this much faster
@export var speed_max := 1.3        ## Only touching a wall resets it
@export_group("World")
@export var gravity := 1100.0
@export var wall_slide := 60.0
@export var lantern_bounce := 400.0
@export_group("Saving himself")
@export var save_time := 1.3        ## Seconds to dash away after a crash
@export var save_less := 0.12       ## How much shorter it gets each time
@export var save_min := 0.5
@export_group("Close dodges")
@export var on_purpose_time := 0.7  ## A dodge only counts this soon after a dash

@onready var game: Game = owner
@onready var look: StarLook = $Look
@onready var glow: Sprite2D = $Glow
@onready var aura: Sprite2D = $Aura

var velocity := Vector2.ZERO
var grounded := true
var wall := 0                # -1 left, 1 right, 0 none
var dashes := 1
var boost := 1.0
var facing := 1.0
var dead := false

var act := "idle"            # what he is doing
var act_time := 0.0          # and for how long
var dash_left := 0.0
var freeze_left := 0.0
var on_purpose := 0.0
var going_up := false
var dizzy := 0.0
var safe := 0.0              # can't be hit
var teasing := 0.0
var save_left := 0.0
var save_full := 1.0
var saves := 0
var ghost_wait := 0.0
var aura_size := 0.0

var aiming := false
var drag_start := Vector2.ZERO
var drag_now := Vector2.ZERO


func reset() -> void:
	position = Vector2(Rules.WIDTH / 2.0, -26.0)
	velocity = Vector2.ZERO
	grounded = true
	wall = 0
	dashes = 1
	boost = 1.0
	facing = 1.0
	dead = false
	dash_left = 0.0
	freeze_left = 0.0
	on_purpose = 0.0
	dizzy = 0.0
	safe = 0.0
	teasing = 0.0
	save_left = 0.0
	saves = 0
	aiming = false
	modulate.a = 1.0
	z_index = 0
	start("idle")


func start(new_act: String) -> void:
	act = new_act
	act_time = 0.0


# ---------- dragging (touches count as the mouse) ----------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not dead:
		aiming = true
		drag_start = event.position
		drag_now = event.position


func _input(event: InputEvent) -> void:
	if not aiming:
		return
	if event is InputEventMouseMotion:
		drag_now = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		drag_now = event.position
		launch()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_PAUSED:
		aiming = false


func pull() -> Vector2:
	return (drag_start - drag_now).limit_length(max_pull)


func can_dash() -> bool:
	return save_left > 0.0 or grounded or wall != 0 or dashes > 0


## Where a dash would send him. Never slower than he is already moving.
func dash_velocity() -> Vector2:
	var speed := pull().length() * power * boost
	if not grounded and wall == 0:
		speed = maxf(speed, velocity.length())
	return pull().normalized() * minf(speed, max_pull * power * speed_max)


func launch() -> void:
	aiming = false
	var strength := pull().length()
	if strength < 14.0 or not can_dash() or (dizzy > 0.0 and save_left <= 0.0):
		return
	game.star_is_dashing()  # before anything changes, so it can spot a last-moment escape
	if save_left > 0.0:     # saved: this dash is free
		velocity = dash_velocity()
		save_left = 0.0
		saves += 1
		dizzy = 0.0
		safe = 0.6
		game.star_saved_himself()
	else:
		velocity = dash_velocity()
		if not grounded and wall == 0:
			dashes -= 1
	if grounded:
		velocity.y = minf(velocity.y, -60.0)
	if absf(velocity.x) > 25.0:
		facing = signf(velocity.x)
	grounded = false
	wall = 0
	dash_left = dash_time
	teasing = 0.0
	on_purpose = on_purpose_time
	going_up = velocity.y < 0.0
	freeze_left = freeze_time
	start("dash")
	game.effects.clear_trail()
	game.effects.burst(position, Color("fff6cf"), 9, 150.0)
	Sound.play("launch", 0.9 + strength / max_pull * 0.2)
	game.buzz(6)
	game.shake = 0.1


# ---------- moving ----------

## Timers that ignore slow motion.
func tick(real: float) -> void:
	teasing = maxf(0.0, teasing - real)
	save_left = 0.0 if wall != 0 or grounded or dead else maxf(0.0, save_left - real)


func move(delta: float) -> void:
	act_time += delta
	if wall != 0 or grounded or (going_up and velocity.y > 0.0):
		on_purpose = 0.0
	else:
		on_purpose = maxf(0.0, on_purpose - delta)

	if dead:
		velocity.y = minf(velocity.y + 260.0 * delta, 90.0)
		position.y += velocity.y * delta
		return
	if grounded:
		return

	if wall != 0:
		slide_down_wall(delta)
	else:
		velocity.y += fall_speed() * delta
		dash_left -= delta
		position += velocity * delta

	var left := Rules.WALL + Rules.RADIUS
	var right := Rules.WIDTH - left
	if wall == 0 and (position.x < left or position.x > right):
		touch_wall(-1 if position.x < left else 1)

	# move on to the next bit of animation
	if act == "dash":
		ghost_wait -= delta
		if ghost_wait <= 0.0 and act_time < 0.3:
			ghost_wait = 0.022
			game.effects.add_ghost(position, pose())
		if act_time > 0.13 and (velocity.y > -330.0 or act_time > 0.5):
			start("flip")
	if act == "flip" and act_time > 0.36:
		start("fall")
	if act == "spin" and act_time > 0.34:
		start("fall")


func fall_speed() -> float:
	return gravity * boost * (dash_gravity if dash_left > 0.0 else 1.0)


func slide_down_wall(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, wall_slide + game.height * 0.25)
	position.y += velocity.y * delta
	if randf() < delta * 22.0:
		game.effects.add_bit(position + Vector2(wall * Rules.RADIUS, -22.0), Vector2(-wall * randf_range(10.0, 70.0), randf_range(-60.0, 0.0)), randf_range(1.5, 3.0), Color("ffc24d"), 0.35)
	if Rules.is_inky(1 if wall > 0 else 0, position.y):  # slid onto wet ink: he slips off
		velocity.x = -wall * 90.0
		wall = 0
		if dashes < 2:
			dashes = 0
		start("fall")


func touch_wall(side: int) -> void:
	var edge := Rules.WALL + Rules.RADIUS
	position.x = edge if side < 0 else Rules.WIDTH - edge
	boost = 1.0
	game.streak = 0
	Sound.restart_song()
	if Rules.is_inky(1 if side > 0 else 0, position.y):
		velocity.x = -side * maxf(80.0, absf(velocity.x) * 0.5)
		game.effects.burst(position + Vector2(side * Rules.RADIUS, 0), Color("0c0620"), 6, 120.0)
		Sound.play("slip")
		return
	wall = side
	facing = side
	velocity = Vector2(0.0, velocity.y * (0.4 if velocity.y < 0.0 else 0.3))
	dashes = maxi(dashes, 1)
	dash_left = 0.0
	dizzy = 0.0
	start("wall")
	game.effects.burst(position + Vector2(side * Rules.RADIUS, -14.0), Color("fff6cf"), 5, 90.0)
	Sound.play("wall")


func touch_lantern() -> void:
	grounded = false
	wall = 0
	on_purpose = 0.0
	dashes = mini(max_dashes, dashes + 1)
	dizzy = 0.0
	save_left = 0.0
	velocity.y = minf(velocity.y * (1.0 + speed_up), -lantern_bounce * boost)
	velocity.x *= 1.0 + speed_up
	boost = minf(speed_max, boost + speed_up)
	velocity = velocity.limit_length(max_pull * power * speed_max)
	dash_left = 0.0
	start("spin")


## Hit by something. He is knocked back and gets one chance to save himself.
func crash(away: Vector2) -> void:
	save_full = maxf(save_min, save_time - save_less * saves)
	save_left = save_full
	teasing = 0.0
	grounded = false
	wall = 0
	dash_left = 0.0
	velocity = Vector2(away.x * 320.0, maxf(away.y * 320.0, -150.0))
	dashes = maxi(0, dashes - 1)
	dizzy = 0.6
	if aiming:
		drag_start = drag_now  # a finger already down can start a new drag
	start("hurt")


func die() -> void:
	dead = true
	aiming = false
	velocity.y = -60.0
	z_index = 1  # in front of the dark
	start("die")


# ---------- which drawing to show ----------

## The drawing he should be in right now: name, frame, turn and which way he faces.
func pose() -> Dictionary:
	var t := act_time
	var anim := act
	var frame := 0
	if dead:
		anim = "die"
		frame = mini(4, int(t / 0.13))
	elif freeze_left > 0.0 and act == "dash":
		anim = "dash"
	elif aiming and can_dash() and pull().length() > 8.0:
		var d := pull().length() / max_pull
		anim = "aim"
		frame = 3 + int(game.clock * 14.0) % 2 if d > 0.93 else mini(3, int(d * 3.6))
	elif teasing > 0.0:
		anim = "tease"
		frame = int(game.clock * 11.0) % 4
	else:
		match act:
			"dash": frame = 1 if t < 0.045 else 2 if t < 0.085 else 3 + int(t * 15.0) % 3
			"flip": frame = mini(4, int(t / 0.07))
			"spin": frame = mini(5, int(t / 0.055))
			"wall": frame = 0 if t < 0.07 else [1, 2, 1, 3][int(t * 7.0) % 4]
			"hurt": frame = int(t * 11.0) % 2
			"idle": frame = [0, 1, 2, 3, 3, 3, 2, 1, 0, 4, 0, 5][int(game.clock * 6.0) % 12]
			_: frame = int(t * 10.0) % 4

	var turn := 0.0
	var face := facing
	var angle := atan2(velocity.y, absf(velocity.x))
	if anim == "dash":
		turn = angle
	elif anim == "flip":
		turn = angle * maxf(0.0, 1.0 - t / 0.2)
	elif anim == "aim":
		if absf(pull().x) > 12.0:
			face = signf(pull().x)
		turn = clampf(atan2(pull().y, absf(pull().x) + 1.0) + 0.7, -0.6, 0.6) * 0.55 * (0.4 if grounded else 1.0)
	return {"anim": anim, "frame": frame, "turn": turn, "face": face, "lit": brightness(), "extra": maxf(0.0, dashes - 1.0) / (max_dashes - 1.0) if not dead else 0.0}


func brightness() -> float:
	if dead:
		return maxf(0.0, 1.0 - act_time * 1.6)
	return 1.0 if can_dash() else 0.35


func _process(_delta: float) -> void:
	if not game.replaying:
		show_pose(pose())
		if dead:
			modulate.a = clampf(1.0 - act_time / 1.2, 0.0, 1.0)


func show_pose(p: Dictionary) -> void:
	look.wear(Save.wearing.hat)
	look.show_pose(p.anim, p.frame, p.turn, p.face, int(game.clock * 6.0) % 2 == 1, p.lit < 0.6 and not dead)
	var straining: bool = p.anim == "aim" and p.frame > 2
	look.position.x = (1.0 if int(game.clock * 28.0) % 2 else -1.0) if straining else 0.0

	# He glows more with every dash he has saved up. The glow pictures are 128 wide.
	aura_size = lerpf(aura_size, p.extra, 0.14)
	glow.scale = Vector2.ONE * 150.0 * (0.5 + 0.5 * p.lit) * (1.0 + aura_size * 0.9) / 64.0
	glow.self_modulate.a = 0.4 if p.lit > 0.6 else 0.165 if p.lit > 0.1 else 0.06
	aura.visible = aura_size > 0.02
	aura.scale = Vector2.ONE * (46.0 + 80.0 * aura_size) * (1.0 + 0.05 * sin(game.clock * 7.0)) / 64.0
	aura.self_modulate.a = (36.0 + 105.0 * aura_size) / 255.0
