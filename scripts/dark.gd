class_name Dark
extends Node2D
## The dark that climbs after him. This script moves it and makes the waves roll.
## Colours and line widths are on the nodes in dark.tscn.

@export var start_speed := 42.0
@export var max_speed := 150.0
@export var ramp := 0.8          ## Extra speed for every metre he climbs

var clock := 0.0


func speed(metres: float) -> float:
	return minf(max_speed, start_speed + metres * ramp)


func _process(delta: float) -> void:
	clock += delta
	var half := get_viewport_rect().size.x / 2.0 + 40.0
	var boil := int(clock * 7.0) % 3
	var top := PackedVector2Array()
	for i in int(half / 5.0) + 1:
		var x := 200.0 - half + i * 10.0
		top.append(Vector2(x, sin(x * 0.035 + clock * 2.0) * 8.0 + sin(x * 0.09 - clock * 3.0) * 4.0))
	$Edge.points = top
	top.append_array([Vector2(200.0 + half, 3000.0), Vector2(200.0 - half, 3000.0)])
	$Body.polygon = top
	for v in range(1, 4):
		var wave := PackedVector2Array()
		for i in int(half / 4.5) + 1:
			var x := 200.0 - half + i * 9.0
			wave.append(Vector2(x, v * 9.0 + sin(x * 0.05 + v * 2.0 + clock * (1.5 + v * 0.3)) * 6.0 + (Rules.fixed_random(x + v + boil * 3) - 0.5) * 5.0))
		get_node("Wave%d" % v).points = wave
	for i in $Eyes.get_child_count():  # blink
		$Eyes.get_child(i).scale.y = 0.25 * (0.15 if fmod(clock + i * 1.7, 4.0) < 0.15 else 1.0)
