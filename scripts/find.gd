class_name Find
extends Node2D
## Something to collect, floating in a bubble. The bubble and glow are in find.tscn.

const REACH := 44.0

@onready var look: Node2D = $Look

var kind := "hat"
var item: Array = ["party", "Party hat", 12]
var home := Vector2.ZERO


func _ready() -> void:
	$Look/Picture.texture = load("res://art/items/%s_%s.png" % [kind, item[0]])


func move(time: float) -> void:
	position = home + Vector2(0.0, sin(time * 1.7) * 7.0)
	look.rotation = sin(time * 1.3) * 0.1


func _process(delta: float) -> void:
	$Twinkles.rotation += 1.2 * delta
