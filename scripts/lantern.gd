class_name Lantern
extends Node2D
## A lantern to catch. The colour, glow and size are all in lantern.tscn.

const COLOURS := ["coral", "pink", "gold"]
const REACH := 39.0

@export var gold := false

@onready var look: AnimatedSprite2D = $Look

var home := Vector2.ZERO
var colour := 0
var offset := 0.0
var sway := 0.0       # how far it drifts sideways


func _ready() -> void:
	offset = randf_range(0.0, 6.0) if offset == 0.0 else offset
	look.sprite_frames = load("res://art/lanterns/%s.tres" % Save.wearing.lamp)
	look.play(COLOURS[colour])
	look.frame = int(offset) % 3


func move(time: float) -> void:
	position.x = clampf(home.x + sin(time * 1.6 + offset) * sway, Rules.WALL + 24.0, Rules.WIDTH - Rules.WALL - 24.0)
	position.y = home.y
	look.position.y = sin(time * 2.0 + offset) * 3.0


func _process(delta: float) -> void:
	if gold:
		$Sparkles.rotation += 1.6 * delta
