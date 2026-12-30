class_name Tower
extends Node2D
## Builds the endless tower: spawns things just above the screen and removes them below it.

@export var lantern_scene: PackedScene
@export var gold_lantern_scene: PackedScene
@export var blot_scene: PackedScene
@export var thorns_scene: PackedScene
@export var ink_patch_scene: PackedScene
@export var find_scene: PackedScene

@export_group("Monsters")
@export var monsters_from := 12.0      ## First height they show up at, in metres
@export var monster_chance := 0.28
@export var pairs_from := 30.0         ## Two side by side, to dash between
@export_group("Things to find")
@export var first_find := 14.0         ## Lowest height the first one can be at
@export var find_gap := 50.0           ## Least metres between one and the next
@export_group("Thorns")
@export var thorns_from := 18.0
@export var thorns_chance := 0.22
@export var gap_wide := 112.0          ## Gap size low down
@export var gap_tight := 78.0          ## Gap size high up

@onready var lanterns: Node2D = $Lanterns
@onready var blots: Node2D = $Blots
@onready var thorns: Node2D = $Thorns
@onready var patches: Node2D = $InkPatches
@onready var finds: Node2D = $Finds

var next_y := -60.0
var last_x := 200.0
var gold_y := 0.0
var thorns_y := 9999.0
var next_patch := 0
var next_find := 0.0


func reset() -> void:
	next_y = -60.0
	last_x = Rules.WIDTH / 2.0
	gold_y = 0.0
	thorns_y = 9999.0
	next_patch = 0
	next_find = first_find + randf_range(0.0, 10.0)
	for group in get_children():
		for thing in group.get_children():
			thing.free()


## camera_top: the top of the screen. band: the next constellation, which thorns stay clear of.
func build(camera_top: float, screen: float, band: int) -> void:
	while next_y > camera_top - 300.0:
		add_row(band)
	while next_patch * Rules.PATCH > camera_top - 500.0:
		next_patch -= 1
		for side in 2:
			if Rules.is_inky(side, next_patch * Rules.PATCH + 5.0):
				var patch: Sprite2D = ink_patch_scene.instantiate()
				patch.texture = load("res://art/world/ink_%s_%d.png" % ["right" if side else "left", posmod(next_patch, 3)])
				patch.position = Vector2(Rules.WIDTH - Rules.WALL - 12.0 if side else Rules.WALL - 360.0, next_patch * Rules.PATCH)
				patches.add_child(patch)

	var cut := maxf(camera_top, -screen * 0.68) + screen + 260.0
	for group in get_children():
		for thing: Node2D in group.get_children():
			if thing.position.y > cut:
				thing.queue_free()


func add_row(band: int) -> void:
	var metres := -next_y / Rules.METRE
	var hard := Rules.difficulty(metres)
	next_y -= randf_range(115.0 + 60.0 * hard, 150.0 + 140.0 * hard)
	var was_x := last_x
	var sideways := 110.0 + 80.0 * hard
	last_x = clampf(last_x + randf_range(-sideways, sideways), Rules.WALL + 42.0, Rules.WIDTH - Rules.WALL - 42.0)
	add_lantern(Vector2(last_x, next_y), randf_range(20.0, 55.0) if metres > 70.0 and randf() < hard else 0.0)

	if metres > next_find:
		next_find = metres + find_gap + randf_range(0.0, 35.0)
		add_find(metres)

	var gap_y := next_y + randf_range(56.0, 66.0)
	var clear := absf(gap_y - Rules.height_to_y(Rules.constellation_height(band))) > 80.0
	if metres > thorns_from and randf() < thorns_chance + 0.16 * hard and thorns_y - gap_y >= 420.0 and clear:
		thorns_y = gap_y
		var t: Thorns = thorns_scene.instantiate()
		t.gap_x = clampf((was_x + last_x) / 2.0 + randf_range(-25.0, 25.0), Rules.WALL + 78.0, Rules.WIDTH - Rules.WALL - 78.0)
		t.gap_width = lerpf(gap_wide, gap_tight, hard)
		t.position.y = gap_y
		thorns.add_child(t)
	elif metres > monsters_from and randf() < monster_chance + 0.4 * hard:
		var y := next_y + randf_range(50.0, 80.0)
		if metres > pairs_from and randf() < 0.24:
			var x := randf_range(120.0, Rules.WIDTH - 120.0)
			add_blot(Vector2(x - 62.0, y), 0.0, 1.0)
			add_blot(Vector2(x + 62.0, y), 0.0, 1.0)
		else:
			add_blot(Vector2(Rules.WIDTH / 2.0, y), randf_range(60.0, 125.0), randf_range(0.7, 1.4 + hard))
			if gold_y - y > 900.0 and randf() < 0.4:
				gold_y = y
				var x := Rules.WALL + 30.0 if last_x > Rules.WIDTH / 2.0 else Rules.WIDTH - Rules.WALL - 30.0
				add_lantern(Vector2(x, y - randf_range(0.0, 30.0)), 0.0, true)


func add_lantern(at: Vector2, sway := 0.0, gold := false) -> Lantern:
	var l: Lantern = (gold_lantern_scene if gold else lantern_scene).instantiate()
	l.home = at
	l.position = at
	l.sway = sway
	l.colour = 2 if gold else randi() % 3
	lanterns.add_child(l)
	return l


## Something he hasn't found yet, on the far side from the lantern so he has to go and get it.
func add_find(metres: float) -> void:
	var hiding := Save.something_to_find(metres)
	var already := finds.get_children().map(func(f: Find) -> String: return f.item[0])
	if hiding.is_empty() or already.has(hiding[1][0]):
		return
	var f: Find = find_scene.instantiate()
	f.kind = hiding[0]
	f.item = hiding[1]
	f.home = Vector2(Rules.WALL + 38.0 if last_x > Rules.WIDTH / 2.0 else Rules.WIDTH - Rules.WALL - 38.0, next_y)
	f.position = f.home
	finds.add_child(f)


func add_blot(at: Vector2, swing: float, speed: float) -> Blot:
	var b: Blot = blot_scene.instantiate()
	b.home = at
	b.position = at
	b.swing = swing
	b.speed = speed
	b.offset = randf_range(0.0, 6.0)
	blots.add_child(b)
	return b
