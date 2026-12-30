class_name Constellation
extends Node2D
## Stars on a dotted line across the tower, for him to smash through.

var number := -1
var clock := 0.0


func show_number(n: int) -> void:
	if n == number:
		return
	number = n
	position.y = Rules.height_to_y(Rules.constellation_height(n))
	var points := star_points()
	$Line.points = points
	for i in 6:
		$Stars.get_child(i).position = points[i + 1]


## Eight points from wall to wall. The first and last are on the walls.
func star_points() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 8:
		var y := (Rules.fixed_random(number * 9 + i) - 0.5) * 64.0 if i % 7 else 0.0
		points.append(Vector2(Rules.WALL + (Rules.WIDTH - 2.0 * Rules.WALL) * i / 7.0, y))
	return points


func _process(delta: float) -> void:
	clock += delta
	for i in 6:
		var star: Node2D = $Stars.get_child(i)
		star.scale = Vector2.ONE * (13.0 + 2.0 * sin(clock * 4.0 + i + 1)) / 14.0
		star.rotation = sin(clock * 2.0 + i + 1) * 0.15
