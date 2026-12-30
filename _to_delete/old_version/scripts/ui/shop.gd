class_name Shop
extends Control
## Tap something to try it on. A separate button buys it.

signal closed

const TITLES := {"hat": "Hats", "trail": "Dash trails", "boom": "Breakthroughs", "lamp": "Lanterns"}

@export var card_scene: PackedScene

@onready var stage: ShopStage = %Stage
@onready var buy: Button = %Buy

var kind := "hat"
var pick := ""


func _ready() -> void:
	%Close.pressed.connect(close)
	buy.pressed.connect(buy_pick)
	for tab: Button in %Tabs.get_children():
		tab.pressed.connect(open_tab.bind(tab.name.to_lower()))


func open() -> void:
	show()
	open_tab(kind)


func close() -> void:
	hide()
	Save.store()
	closed.emit()


func open_tab(new_kind: String) -> void:
	kind = new_kind
	pick = Save.wearing[kind]
	stage.restart_burst()
	Sound.play("tap", 0.85)
	refresh()


func picked_item() -> Array:
	return Save.STOCK[kind].filter(func(item: Array) -> bool: return item[0] == pick)[0]


func refresh() -> void:
	stage.kind = kind
	stage.pick = pick
	%Heading.text = TITLES[kind]
	for card in %Cards.get_children():
		card.queue_free()
	for item: Array in Save.STOCK[kind]:
		var card: Button = card_scene.instantiate()
		var mine: bool = Save.has_item(kind, item)
		var using: bool = Save.wearing[kind] == item[0]
		card.get_node("%Picture").texture = load("res://art/shop/%s_%s.png" % [kind, item[0]])
		card.get_node("%Name").text = item[1]
		card.get_node("%Price").text = "Using" if using else "Yours" if mine else str(item[2])
		card.get_node("%Price").modulate = Color("ffdf6e") if using else Color("c9b9f5") if mine else Color("ffc24d")
		card.button_pressed = item[0] == pick
		card.pressed.connect(try_on.bind(item))
		%Cards.add_child(card)
	for tab: Button in %Tabs.get_children():
		tab.button_pressed = tab.name.to_lower() == kind
		tab.get_node("Alert").visible = Save.can_buy_something(tab.name.to_lower())
	var item := picked_item()
	var short: int = item[2] - Save.coins
	var mine := Save.has_item(kind, item)
	buy.text = "Using" if mine else "Buy for %d" % item[2] if short <= 0 else "%d more to go" % short
	buy.theme_type_variation = "GoButton" if not mine and short <= 0 else "DimButton"


func try_on(item: Array) -> void:
	pick = item[0]
	stage.restart_burst()
	Sound.play("tap")
	if Save.has_item(kind, item):
		Save.wearing[kind] = pick
		Save.store()
	refresh()


func buy_pick() -> void:
	var item := picked_item()
	if Save.has_item(kind, item):
		return
	if Save.coins < item[2]:
		Sound.play("nope")
		var tween := create_tween()
		for x: float in [-6.0, 6.0, 0.0]:
			tween.tween_property(buy, "position:x", buy.position.x + x, 0.07)
		return
	Save.coins -= item[2]
	Save.owned.append(kind + ":" + pick)
	Save.wearing[kind] = pick
	Sound.play("buy")
	stage.restart_burst()
	Save.store()
	refresh()
