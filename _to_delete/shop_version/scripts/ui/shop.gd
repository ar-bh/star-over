class_name Shop
extends Control
## The shop under the ground. Tap a card to try it on, then tap its yellow button to buy it.

@export var card_scene: PackedScene

@onready var stage: ShopStage = %Stage
@onready var list: ScrollContainer = %List

var kind := "hat"      # what he is trying on
var pick := "none"
var slide: Tween


func _ready() -> void:
	for section: Control in %Sections.get_children():
		var k := section.name.to_lower()
		for item: Array in Save.STOCK[k]:
			var card: ShopCard = card_scene.instantiate()
			section.get_node("Cards").add_child(card)
			card.set_up(k, item)
			card.pressed.connect(try_on.bind(card))
			card.buy.pressed.connect(buy.bind(card))
	for tab: Button in %Tabs.get_children():
		tab.pressed.connect(jump_to.bind(tab.name.to_lower()))
	list.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void: light_up_tab())
	Save.changed.connect(refresh)


func open() -> void:
	kind = "hat"
	pick = Save.wearing.hat
	list.scroll_vertical = 0
	refresh()


func at_top() -> bool:
	return list.scroll_vertical <= 0


## Is this spot on the top part, above the list? Swiping down there always goes home.
func is_above_list(at: Vector2) -> bool:
	return at.y < list.global_position.y


func cards() -> Array[Node]:
	return get_tree().get_nodes_in_group("shop_cards")


func refresh() -> void:
	stage.kind = kind
	stage.pick = pick
	for card: ShopCard in cards():
		card.refresh(card.kind == kind and card.item[0] == pick)
	for tab: Button in %Tabs.get_children():
		tab.get_node("Alert").visible = Save.can_buy_something(tab.name.to_lower())
	light_up_tab()


func section_top(k: String) -> int:
	return int(%Sections.get_node(k.capitalize()).position.y)


## Scrolls the list to one section.
func jump_to(k: String) -> void:
	Sound.play("tap", 0.9)
	if slide:
		slide.kill()
	slide = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	slide.tween_property(list, "scroll_vertical", section_top(k), 0.4)


## Lights up the tab for whichever section you have scrolled to.
func light_up_tab() -> void:
	var here := "hat"
	for tab: Button in %Tabs.get_children():
		var top := section_top(tab.name.to_lower())
		if top > 0 and list.scroll_vertical + 90 >= top:
			here = tab.name.to_lower()
	if list.scroll_vertical + list.size.y >= %Sections.size.y - 2.0 and list.scroll_vertical > 0:
		here = "lamp"
	for tab: Button in %Tabs.get_children():
		tab.set_pressed_no_signal(tab.name.to_lower() == here)


func try_on(card: ShopCard) -> void:
	kind = card.kind
	pick = card.item[0]
	stage.restart_burst()
	Sound.play("tap")
	if Save.has_item(kind, card.item):
		Save.wearing[kind] = pick
		Save.store()
	else:
		refresh()


func buy(card: ShopCard) -> void:
	if Save.coins < card.item[2]:
		Sound.play("nope")
		card.shake()
		return
	Save.coins -= card.item[2]
	Save.owned.append(card.kind + ":" + card.item[0])
	Save.wearing[card.kind] = card.item[0]
	Sound.play("buy")
	stage.restart_burst()
	Save.store()
