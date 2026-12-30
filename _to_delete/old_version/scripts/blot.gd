class_name Blot
extends Node2D
## An ink monster. He sleeps, watches, gets angry when teased, and laughs when he hits you.
## Drawings: art/blot for the body, art/faces for the face (8 looking directions).

const REACH := 34.0

@export var chase_speed := 105.0
@export var mad_time := 2.8

@onready var game: Game = get_tree().get_first_node_in_group("game")
@onready var look: Node2D = $Look
@onready var body: AnimatedSprite2D = $Look/Body
@onready var face: AnimatedSprite2D = $Look/Face

var home := Vector2.ZERO
var swing := 0.0
var speed := 1.0
var offset := 0.0
var wander := Vector2.ZERO   # how far he has chased from home
var velocity := Vector2.ZERO
var mad := 0.0
var smug := 0.0
var dared := false
var dodge_rest := 0.0

var mood := ""
var old_mood := ""
var mood_start := 0.0


func move(delta: float, time: float) -> void:
	var to_star := game.star.position - position
	if mad > 0.0:
		mad -= delta
		if mad < mad_time - 0.45:  # puffs up first, then gives chase
			wander += to_star.normalized() * chase_speed * delta
		if randf() < delta * 14.0:
			game.effects.add_bit(position + Vector2(randf_range(-14.0, 14.0), -22.0), Vector2(randf_range(-30.0, 30.0), randf_range(-150.0, -80.0)), randf_range(2.0, 4.0), Color("ff5a7d"), 0.4)
	else:
		wander -= wander * 1.2 * delta
	smug = maxf(0.0, smug - delta)

	var old := position
	position.x = clampf(home.x + sin(time * speed + offset) * swing + wander.x, Rules.WALL + 24.0, Rules.WIDTH - Rules.WALL - 24.0)
	position.y = home.y + wander.y
	velocity = (position - old) / delta if delta > 0.0 else Vector2.ZERO


func get_angry() -> void:
	mad = mad_time
	Sound.play("angry")


## True if the star is about to only just miss him.
func is_close_call(star: Star, near_miss: float) -> bool:
	var gap := star.position - position
	var v := star.velocity - velocity
	if v.length() < 170.0:
		return false
	var seconds := -gap.dot(v) / v.length_squared()  # until they are closest
	var closest := (gap + v * seconds).length()
	return seconds >= 0.0 and seconds * v.length() < 34.0 and closest > REACH and closest < REACH + near_miss


func _process(_delta: float) -> void:
	if not game.replaying:
		show_face(face_now())


## Works out which face to pull. Returned as numbers so the replay can store it.
func face_now() -> Dictionary:
	var clock := game.clock
	var to_star := game.star.position - position
	var near := to_star.length() < 230.0
	var want := "smug" if smug > 0.0 else "mad" if mad > 0.0 else "watch" if near else "sleepy"
	if want != mood:
		old_mood = mood
		mood = want
		mood_start = clock
	var t := clock - mood_start
	var is_mad := want == "mad"
	var gasp := t < 0.3 and (is_mad or (want == "watch" and old_mood == "sleepy"))
	var anim := "gasp" if gasp else want
	var frame := 0
	match anim:
		"gasp": frame = 0 if t < 0.12 else 1
		"sleepy": frame = [0, 0, 1, 1, 2, 2, 2, 3][int((clock + offset) * 3.2) % 8]
		"watch": frame = [0, 0, 1, 2, 2, 2, 1][int((clock + offset) * 6.0) % 7]
		_: frame = int(clock * (13.0 if is_mad else 9.0)) % 4
	if anim == "watch" and fmod(clock + offset, 3.1) < 0.13:
		anim = "blink"
		frame = 0

	var size := 1.0
	if is_mad:
		size = 1.24 + 0.07 * (-1.0 if frame == 2 else 1.0 if frame == 0 else 0.0)
	elif gasp:
		size = 1.18
	elif want == "smug":
		size = 1.05 + 0.05 * (frame % 2)
	elif near:
		size = 1.06
	var direction := posmod(roundi(to_star.angle() / (PI / 4.0)), 8) if anim != "smug" and anim != "blink" else 0
	return {"anim": "%s_%d" % [anim, direction], "frame": frame, "size": size, "mad": is_mad, "toward": to_star.normalized(), "lean": 5.0 if is_mad else 4.0 if near else 1.5}


func show_face(f: Dictionary) -> void:
	var toward: Vector2 = f.toward
	var tremble := (1.2 if int(game.clock * 24.0) % 2 else -1.2) if f.mad else 0.0
	look.position = toward * f.lean + Vector2(tremble, 0.0)
	look.scale = Vector2(f.size * (1.06 if f.mad and f.frame == 2 else 1.0), f.size)
	face.animation = f.anim
	face.frame = f.frame
	face.position = Vector2(toward.x * 2.5, toward.y * 2.0)
	var wanted := "mad" if f.mad else "calm"
	if body.animation != wanted:
		body.play(wanted)
