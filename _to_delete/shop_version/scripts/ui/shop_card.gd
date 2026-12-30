class_name ShopCard
extends Button
## One thing in the shop.

@onready var buy: Button = %Buy

var kind := ""
var item: Array = []


func set_up(new_kind: String, new_item: Array) -> void:
	kind = new_kind
	item = new_item
	%Picture.texture = load("res://art/shop/%s_%s.png" % [kind, item[0]])
	%Name.text = item[1]
	%Cost.text = str(item[2])


func refresh(picked: bool) -> void:
	var mine := Save.has_item(kind, item)
	var using: bool = Save.wearing[kind] == item[0]
	set_pressed_no_signal(picked)
	%Using.visible = using
	%Yours.visible = mine and not using
	%Price.visible = not mine and not picked
	buy.visible = not mine and picked
	var short: int = item[2] - Save.coins
	buy.text = "Buy for %d" % item[2] if short <= 0 else "%d more" % short
	buy.theme_type_variation = "SmallGo" if short <= 0 else "SmallDim"


func shake() -> void:
	var tween := create_tween()
	for turn: float in [-0.05, 0.05, 0.0]:
		tween.tween_property(self, "rotation", turn, 0.06)
