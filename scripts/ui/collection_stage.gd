class_name CollectionStage
extends Control
## The star on show at the top of the collection, wearing what you picked.

@onready var middle: Node2D = $Middle
@onready var star: StarLook = $Middle/Star
@onready var trail: Trail = $Middle/Trail

var kind := "hat"
var pick := "none"
var clock := 0.0
var burst_start := 0.0


func show_off(new_kind: String) -> void:
	kind = new_kind
	pick = Save.wearing[kind]
	burst_start = clock


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	clock += delta
	middle.position = Vector2(size.x / 2.0, size.y * 0.62)
	middle.scale = Vector2.ONE * minf(size.y / 158.0, size.x / 200.0)
	var on: Dictionary = Save.wearing.duplicate()
	on[kind] = pick
	star.wear(on.hat)

	var lamp_size := 1.15 if kind == "lamp" else 0.75
	for side in 2:
		var lamp: AnimatedSprite2D = $Middle.get_node("LeftLamp" if side == 0 else "RightLamp")
		var frames: SpriteFrames = load("res://art/lanterns/%s.tres" % on.lamp)
		if lamp.sprite_frames != frames:
			lamp.sprite_frames = frames
			lamp.play("coral" if side == 0 else "gold")
		lamp.scale = Vector2.ONE * 0.4 * lamp_size
		lamp.position.y = -8.0 + sin(clock * 1.6 + side * 2.0) * 3.0

	trail.visible = kind == "trail"
	var frame := int(clock * 4.5)
	if kind == "trail":
		trail.kind = on.trail
		trail.heat = 1.0
		trail.points.clear()
		for i in 24:
			trail.points.append({"at": Vector2(-92.0 + i * 4.6, 58.0 - i * 2.4 - sin(i * 0.24 + clock * 3.0) * 6.0), "life": 0.3 + i / 34.0})
		star.position = Vector2(28.0, -4.0)
		star.scale.y = 1.2
		star.show_pose("dash", frame % 6, -0.5)
	else:
		var act := "idle" if kind == "hat" else "tease"
		star.position = Vector2(0.0, 7.0)
		star.scale.y = 1.75
		star.show_pose(act, frame % StarPoses.HEADS[act].size())
	$Middle/Burst.queue_redraw()


func draw_burst() -> void:  # connected to the Burst node's draw signal
	if kind != "boom":
		return
	var t := fmod(clock - burst_start, 1.5) / 1.5
	var out := 1.0 - pow(1.0 - t, 3.0)
	var rockets := pick == "fireworks"
	var count := 24 if rockets else 20
	for i in count:
		var angle := i % 12 / 12.0 * TAU if rockets else i * 2.4
		var far := (0.55 if i < 12 else 1.0) if rockets else 0.45 + Rules.fixed_random(i) * 0.6
		var colour: Color = Rules.PARTY[i % 6]
		match pick:
			"stars": colour = Color("ffdf6e") if i % 3 else Color("fff6cf")
			"hearts": colour = Color("ff6fae") if i % 3 else Color("ffb3cf")
			"fireworks": colour = Color("ffdf6e") if i < 12 else Color("ff6fae")
		var at := Vector2.from_angle(angle) * far * 78.0 * out + Vector2(0.0, t * t * 16.0 - 6.0)
		Effects.draw_bit($Middle/Burst, {"at": at, "size": 6.0 if pick == "hearts" else 5.0, "colour": colour, "life": (1.0 - t) * 0.9, "turn": i + t * 3.0, "shape": {"confetti": "square", "hearts": "heart"}.get(pick, "star")})
