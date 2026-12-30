class_name CollectionCard
extends Button
## One thing in the collection.

var kind := ""
var item: Array = []


func set_up(new_kind: String, new_item: Array) -> void:
	kind = new_kind
	item = new_item
	%Picture.texture = load("res://art/items/%s_%s.png" % [kind, item[0]])
	%Where.text = "Above %d m" % item[2]


func refresh() -> void:
	var mine := Save.has_item(kind, item)
	var using: bool = Save.wearing[kind] == item[0]
	set_pressed_no_signal(using)
	%Name.text = item[1] if mine else "???"
	%Picture.modulate = Color.WHITE if mine else Color(0.07, 0.03, 0.15, 0.75)  # just a shadow
	%Using.visible = using
	%Yours.visible = mine and not using
	%Where.visible = not mine


func shake() -> void:
	var tween := create_tween()
	for turn: float in [-0.05, 0.05, 0.0]:
		tween.tween_property(self, "rotation", turn, 0.06)
