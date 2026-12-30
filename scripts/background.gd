class_name Background
extends Node2D
## Slides the sky, moon and houses slower than the tower, so they look far away.

## Top and bottom colours. Every constellation he breaks moves on to the next pair.
@export var skies: Array[Gradient] = []

@onready var sky: TextureRect = $SkyLayer/Sky

var tone := 0.0
var clock := 0.0


func sky_number(n: int) -> int:
	return n if n < skies.size() else 1 + (n - 1) % (skies.size() - 1)


## top: the top of the screen in the world. screen: how tall the screen is.
func follow(top: float, screen: float, band: int, snap := false) -> void:
	tone = float(band) if snap else lerpf(tone, band, 0.05)
	var a := skies[sky_number(int(tone))]
	var b := skies[sky_number(int(tone) + 1)]
	var gradient: Gradient = (sky.texture as GradientTexture2D).gradient
	for i in 2:
		gradient.set_color(i, a.get_color(i).lerp(b.get_color(i), fmod(tone, 1.0)))

	var climbed := top + screen * 0.68   # 0 at the bottom, negative higher up
	var metres := maxf(0.0, -(top + screen / 2.0) / Rules.METRE)
	$Grain.position.y = top + fposmod(-top * 0.12, 400.0) - 400.0
	$Stars.position.y = top + fposmod(-top * 0.12, 1200.0) - 1200.0
	$Stars.modulate.a = 0.35 + 0.45 * clampf(metres / 80.0, 0.0, 1.0)
	$Moon.position.y = top + screen * 0.4 - climbed * 0.1
	$HousesBack.position.y = top + screen * 0.72 - climbed * 0.35 * 0.8
	$HousesFront.position.y = top + screen * 0.72 - climbed * 0.35 + 90.0
	$HousesBack.visible = metres < 50.0
	$HousesFront.visible = metres < 50.0


func _process(delta: float) -> void:
	clock += delta
	for i in 4:  # one group of stars dims at a time, so they twinkle
		$Stars.get_child(i).modulate.a = 0.7 if (int(clock * 2.0) + i) % 4 == 0 else 1.0
