class_name Ghosts
extends Node2D
## Orange copies of the star left behind when he dashes.

@export var frames: SpriteFrames

var list: Array[Dictionary] = []


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	for g in list:
		var picture := frames.get_frame_texture(g.pose.anim, g.pose.frame)
		draw_set_transform_matrix(Transform2D(0.0, Vector2(g.pose.face, 1.0), 0.0, g.at) * Transform2D(g.pose.turn, Vector2.ONE * 0.4, 0.0, Vector2.ZERO))
		draw_texture(picture, -picture.get_size() / 2.0, Color(1.0, 1.0, 1.0, g.life * 0.45))
