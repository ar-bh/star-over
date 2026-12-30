class_name Thorns
extends Node2D
## Ink thorns from both walls with a gap to squeeze through.
## The colours and line widths are on the nodes. This only works out the spiky shape,
## because every gap is a different size.

var gap_x := 200.0
var gap_width := 112.0
var seed_number := 0.0
var passed := false
var star_was := 0.0       # where the star was last time, to tell when he goes through
var shapes := [[], []]    # three wobbly versions for each side
var showing := -1


func _ready() -> void:
	seed_number = randi_range(0, 98)
	for side in 2:
		for version in 3:
			shapes[side].append(make_shape(-1 if side == 0 else 1, version))


func make_shape(dir: int, version: int) -> PackedVector2Array:
	var wall := Rules.WALL - 4.0 if dir < 0 else Rules.WIDTH - Rules.WALL + 4.0
	var tip := gap_x + dir * gap_width / 2.0 - dir * 4.0
	var count := maxi(3, roundi(absf(wall - tip) / 17.0))
	var back := (tip - wall) / count * 0.32
	var points := PackedVector2Array([Vector2(wall, -19.0)])
	for i in count:
		var u := (i + 0.5) / count
		var x := lerpf(wall, tip, u)
		var thick := lerpf(15.0, 6.0, u)
		points.append(Vector2(x - back, -thick * 0.75))
		points.append(Vector2(x + (Rules.fixed_random(seed_number + i) - 0.5) * 5.0, -thick - 7.0 - Rules.fixed_random(seed_number + i + version * 3) * 4.0))
	points.append(Vector2(tip, 0.0))
	for i in range(count - 1, -1, -1):
		var u := (i + 0.5) / count
		var x := lerpf(wall, tip, u)
		var thick := lerpf(15.0, 6.0, u)
		points.append(Vector2(x + (Rules.fixed_random(seed_number + i + 9) - 0.5) * 5.0, thick + 7.0 + Rules.fixed_random(seed_number + i + 20 + version * 3) * 4.0))
		points.append(Vector2(x - back, thick * 0.75))
	points.append(Vector2(wall, 19.0))
	return points


func _process(_delta: float) -> void:
	var version := Time.get_ticks_msec() / 143 % 3
	if version == showing:
		return
	showing = version
	$LeftInk.polygon = shapes[0][version]
	$LeftEdge.points = shapes[0][version]
	$RightInk.polygon = shapes[1][version]
	$RightEdge.points = shapes[1][version]


## Which way the star gets knocked if he touches the thorns. Zero means he didn't.
func hit(at: Vector2) -> Vector2:
	for dir: float in [-1.0, 1.0]:
		var tip := gap_x + dir * gap_width / 2.0
		var nearest := minf(at.x, tip) if dir < 0.0 else maxf(at.x, tip)
		var away := at - Vector2(nearest, position.y)
		if away.length() < Rules.RADIUS + 6.0:
			return away.normalized() if away.length() > 1.0 else Vector2(-dir, 0.0)
	return Vector2.ZERO
