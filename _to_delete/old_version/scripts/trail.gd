class_name Trail
extends Node2D
## The scribbled streak behind him. Which one depends on what he has on from the shop.

var points: Array[Dictionary] = []   # each has "at" and "life"
var heat := 0.0                      # 0 normal, 1 top speed
var kind := ""                       # empty means whatever he is wearing


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if points.size() < 3:
		return
	var style: String = kind if kind else Save.wearing.trail
	var wriggle := Time.get_ticks_msec() / 143 % 3
	var wide := 8.0 + 4.0 * heat
	var strands: Array = {"rainbow": [-1.0, -0.5, 0.0, 0.5, 1.0], "ink": [0.0, -0.9, 0.9], "fire": [-1.0, -0.6, 0.6, 1.0, -0.25, 0.25, 0.0]}.get(style, [-1.0, 0.0, 1.0])
	for k: float in strands:
		var last := Vector2.ZERO
		for i in points.size():
			var life: float = points[i].life
			var before: Vector2 = points[maxi(i - 1, 0)].at
			var along: Vector2 = points[mini(i + 1, points.size() - 1)].at - before
			var colour := Color("ffdf6e").lerp(Color("ff6fae"), heat)
			var width := 1.0 + life * (2.2 + 1.4 * heat)
			var wobble := 2.4
			match style:
				"rainbow":
					colour = Color.from_ok_hsl((k + 1.0) * 140.0 / 360.0, 0.95, 0.72)
					width = 1.0 + life * 4.0
					wobble = 1.0
				"ink":
					colour = Color("ff5a7d") if k != 0.0 else Color("0c0620")
					width = 1.0 + life * 2.0 if k != 0.0 else 2.0 + life * wide * 1.7
					wobble = 3.0 if k != 0.0 else 1.0
				"fire":
					colour = Color("ff5a3d") if absf(k) > 0.5 else Color("ff9a2e") if absf(k) > 0.1 else Color("fff0a0")
					width = 1.0 + life * (6.0 if absf(k) > 0.5 else 7.0 if absf(k) > 0.1 else 4.0)
					wobble = 4.5
			var at: Vector2 = points[i].at + along.orthogonal().normalized() * -(k * wide * life + sin(i * 0.5 + k * 2.0 + wriggle) * wobble)
			if i > 0:
				draw_line(last, at, Color(colour, life * 0.85), width, true)
			last = at
