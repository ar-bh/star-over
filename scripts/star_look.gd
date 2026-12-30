class_name StarLook
extends Node2D
## Shows one drawing of the star, with his hat on. The game, the collection and the results screen all use it.

@onready var body: AnimatedSprite2D = $Body
@onready var hat: Sprite2D = $Hat

var hat_id := ""


func show_pose(anim: String, frame: int, turn := 0.0, facing := 1.0, wriggle := false, dim := false) -> void:
	scale.x = facing * absf(scale.y)
	body.animation = anim + ("_wriggle" if wriggle else "")
	body.frame = frame
	body.rotation = turn
	(body.material as ShaderMaterial).set_shader_parameter("amount", 0.66 if dim else 0.0)

	var h: Array = StarPoses.HEADS[anim][frame]
	hat.visible = hat_id != "none" and h[5] == 1
	hat.position = Vector2(h[0], h[1]).rotated(turn + h[4])
	hat.rotation = turn + h[4] + atan2(h[1] - h[3], h[0] - h[2]) + PI / 2.0


func wear(id: String) -> void:
	if id == hat_id:
		return
	hat_id = id
	if id != "none":
		hat.texture = load("res://art/hats/%s.png" % id)
