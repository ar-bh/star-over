class_name Effects
extends Node2D
## Everything that only exists for a moment: sparks, rings, the aiming dots,
## the ring that shows how long he has to save himself. Drawn in code because it all moves.

const CREAM := Color("fff6cf")

@onready var game: Game = owner
@onready var trail: Trail = $"../Trail"
@onready var ghosts: Ghosts = $"../Ghosts"

var bits: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var later: Array[Dictionary] = []   # fireworks that haven't gone off yet


func reset() -> void:
	bits.clear()
	rings.clear()
	later.clear()
	ghosts.list.clear()
	clear_trail()


func clear_trail() -> void:
	trail.points.clear()


func add_ghost(at: Vector2, pose: Dictionary) -> void:
	ghosts.list.append({"at": at, "pose": pose, "life": 1.0})


func add_bit(at: Vector2, v: Vector2, size: float, colour: Color, life: float, shape := "star", weight := 500.0) -> void:
	bits.append({"at": at, "v": v, "size": size, "colour": colour, "life": life, "turn": randf_range(0.0, TAU), "shape": shape, "weight": weight})


func ring(at: Vector2, life := 1.0) -> void:
	rings.append({"at": at, "life": life})


## A small puff of sparks.
func burst(at: Vector2, colour: Color, count: int, speed := 220.0) -> void:
	for i in count:
		add_bit(at, Vector2.from_angle(randf_range(0.0, TAU)) * randf_range(0.3, 1.0) * speed, randf_range(2.5, 6.0), colour, randf_range(0.35, 0.8))


## A bigger spray. Leave colour out for party colours.
func spray(at: Vector2, count: int, speed: float, shape: String, colour := Color.TRANSPARENT, small := 3.0, big := 7.0, weight := 500.0, life := 1.1) -> void:
	for i in count:
		var v := Vector2.from_angle(randf_range(0.0, TAU)) * randf_range(0.25, 1.0) * speed + Vector2(0.0, -60.0)
		add_bit(at, v, randf_range(small, big), colour if colour.a > 0.0 else Rules.PARTY[i % 6], randf_range(0.5, 1.0) * life, shape, weight)


## The explosion he is using. More of them hide in the tower.
func boom(at: Vector2, kind: String) -> void:
	match kind:
		"stars":
			spray(at, 34, 420.0, "star", Color("ffdf6e"), 4.0, 10.0)
			spray(at, 16, 250.0, "star", CREAM)
		"confetti":
			spray(at, 70, 520.0, "square", Color.TRANSPARENT, 4.0, 8.0, 330.0, 1.7)
		"hearts":
			spray(at, 30, 380.0, "heart", Color("ff6fae"), 6.0, 12.0, 120.0, 1.5)
			spray(at, 12, 260.0, "heart", Color("ffb3cf"), 5.0, 9.0, 120.0, 1.4)
		"fireworks":
			for k in 6:
				later.append({"wait": k * 0.13, "number": k, "at": at})


func firework(k: int, at: Vector2) -> void:
	if k > 0:
		at = Vector2(clampf(game.star.position.x + randf_range(-130.0, 130.0), 50.0, Rules.WIDTH - 50.0), game.star.position.y + randf_range(-230.0, 60.0))
	for i in 20:
		var v := Vector2.from_angle(i / 20.0 * TAU) * (300.0 if i % 2 else 200.0)
		add_bit(at, v, randf_range(4.0, 7.0), Rules.PARTY[k % 6] if i % 2 else CREAM, randf_range(0.7, 1.0), "star", 160.0)
	Sound.play("firework", 1.0 + k * 0.3)


func move(delta: float, real: float) -> void:
	for f in later.duplicate():
		f.wait -= real
		if f.wait <= 0.0:
			later.erase(f)
			firework(f.number, f.at)
	for b in bits:
		b.v.y += b.weight * delta
		b.at += b.v * delta
		b.life -= delta
	bits = bits.filter(func(b: Dictionary) -> bool: return b.life > 0.0)
	for g in ghosts.list:
		g.life -= delta * 3.6
	ghosts.list = ghosts.list.filter(func(g: Dictionary) -> bool: return g.life > 0.0)
	for p in trail.points:
		p.life -= delta * 3.0
	trail.points = trail.points.filter(func(p: Dictionary) -> bool: return p.life > 0.0)


func _process(delta: float) -> void:
	if not get_tree().paused:
		for r in rings:
			r.life -= delta * 2.2
		rings = rings.filter(func(r: Dictionary) -> bool: return r.life > 0.0)
	var star := game.star
	if not game.replaying:
		trail.visible = star.act == "dash" or star.act == "flip" or star.boost > 1.2
		trail.heat = (star.boost - 1.0) / (star.speed_max - 1.0)
	queue_redraw()


func _draw() -> void:
	var star := game.star
	if not game.replaying:
		if star.save_left > 0.0:
			draw_save_ring(star)
		for r in rings:
			var points := PackedVector2Array()
			for i in 41:
				var a := i / 40.0 * TAU
				points.append(r.at + Vector2.from_angle(a) * (20.0 + (1.0 - r.life) * 90.0 + sin(a * 7.0 + r.at.x) * 3.0))
			draw_polyline(points, Color(CREAM, minf(1.0, r.life)), 1.0 + r.life * 2.5, true)
		if star.aiming and not star.dead and star.can_dash() and star.pull().length() >= 14.0:
			draw_aim(star)
	for b in bits:
		draw_bit(self, b)


func draw_aim(star: Star) -> void:
	var at := star.position
	var v := star.dash_velocity()
	if star.grounded:
		v.y = minf(v.y, -60.0)
	var weak := star.dash_time
	var step := 1.0 / 60.0 / star.boost
	var edge := Rules.WALL + Rules.RADIUS
	for i in range(1, 37):
		v.y += star.gravity * star.boost * (star.dash_gravity if weak > 0.0 else 1.0) * step
		weak -= step
		at += v * step
		if at.x < edge or at.x > Rules.WIDTH - edge:
			break
		if i % 4 == 0:
			draw_circle(at, 4.6 - i * 0.07, Color(CREAM, 1.0 - i / 44.0), true, -1.0, true)


## Shrinks as his chance to save himself runs out, with little stars round his head.
func draw_save_ring(star: Star) -> void:
	var left := star.save_left / star.save_full
	var boil := int(game.clock * 7.0) % 3
	for v in 2:
		var points := PackedVector2Array()
		for i in 35:
			points.append(star.position + Vector2.from_angle(i * 0.19 + v) * (24.0 + 50.0 * left + sin(i * 1.9 + boil * 2 + v * 3) * 1.8))
		draw_polyline(points, Color("ff5a7d").lerp(CREAM, left), 1.4 if v else 3.2, true)
	for i in 4:
		var a := game.clock * 5.0 + i * 1.57
		var at := star.position + Vector2(cos(a) * 24.0, -34.0 + sin(a) * 7.0)
		for k in 3:
			var arm := Vector2.from_angle(k * 1.05 + a) * 4.0
			draw_line(at - arm, at + arm, Color("ff5a7d").lerp(CREAM, left), 2.0, true)


## One spark. The collection uses this too, so it can draw on any node.
static func draw_bit(on: CanvasItem, b: Dictionary) -> void:
	var colour := Color(b.colour, clampf(b.life * 3.0, 0.0, 1.0))
	var r: float = b.size
	if b.shape == "square":  # confetti flips over as it falls
		on.draw_set_transform(b.at, b.turn + b.life * 4.0, Vector2(1.0, cos(b.life * 11.0 + b.turn)))
		on.draw_rect(Rect2(-r * 0.8, -r * 0.5, r * 1.6, r), colour)
	elif b.shape == "heart":
		on.draw_set_transform(b.at, b.life, Vector2.ONE * r)
		on.draw_colored_polygon(HEART, colour)
	else:
		on.draw_set_transform(b.at, b.turn + b.life * 4.0, Vector2.ONE * r)
		on.draw_colored_polygon(SPARK, colour)
	on.draw_set_transform(Vector2.ZERO)


const SPARK: PackedVector2Array = [Vector2(0, -1.5), Vector2(0.5, -0.4), Vector2(1.3, 0), Vector2(0.4, 0.5), Vector2(0, 1.4), Vector2(-0.5, 0.4), Vector2(-1.3, 0), Vector2(-0.4, -0.5)]
const HEART: PackedVector2Array = [Vector2(0, 0.9), Vector2(-0.68, 0.34), Vector2(-0.93, -0.12), Vector2(-0.9, -0.5), Vector2(-0.62, -0.68), Vector2(-0.28, -0.6), Vector2(0, -0.35), Vector2(0.28, -0.6), Vector2(0.62, -0.68), Vector2(0.9, -0.5), Vector2(0.93, -0.12), Vector2(0.68, 0.34)]
