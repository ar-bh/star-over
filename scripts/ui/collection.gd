class_name Collection
extends Control
## Everything he can find. Tap something he has to wear it.
## Things he hasn't found show as a shadow, with how high up they hide.

@export var card_scene: PackedScene

@onready var stage: CollectionStage = %Stage
@onready var list: ScrollContainer = %List

var slide: Tween


func _ready() -> void:
	for section: Control in %Sections.get_children():
		var kind := section.name.to_lower()
		for item: Array in Save.ITEMS[kind]:
			var card: CollectionCard = card_scene.instantiate()
			section.get_node("Cards").add_child(card)
			card.set_up(kind, item)
			card.pressed.connect(tap.bind(card))
	for tab: Button in %Tabs.get_children():
		tab.pressed.connect(jump_to.bind(tab.name.to_lower()))
	list.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void: light_up_tab())
	Save.changed.connect(refresh)


func open() -> void:
	stage.show_off("hat")
	list.scroll_vertical = 0
	refresh()
	for card: CollectionCard in cards():
		card.get_node("%New").visible = Save.unseen.has(card.kind + ":" + card.item[0])
	Save.unseen.clear()  # you have seen them now, but the stickers stay up until you leave


func at_top() -> bool:
	return list.scroll_vertical <= 0


## Is this spot on the top bar, above the list? Swiping down there always goes home.
func is_above_list(at: Vector2) -> bool:
	return at.y < list.global_position.y


func cards() -> Array[Node]:
	return get_tree().get_nodes_in_group("collection_cards")


func refresh() -> void:
	%Count.text = "%d/%d" % [Save.how_many_found(), Save.total()]
	for card: CollectionCard in cards():
		card.refresh()
	light_up_tab()


## How far down the list a section starts.
func section_top(kind: String) -> int:
	return int(%Sections.get_node(kind.capitalize()).global_position.y - %Content.global_position.y)


func jump_to(kind: String) -> void:
	Sound.play("tap", 0.9)
	if slide:
		slide.kill()
	slide = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	slide.tween_property(list, "scroll_vertical", section_top(kind) - 12, 0.4)


## Lights up the tab for whichever section you have scrolled to.
func light_up_tab() -> void:
	var here := "hat"
	for tab: Button in %Tabs.get_children():
		var top := section_top(tab.name.to_lower())
		if top > 0 and list.scroll_vertical + 90 >= top:
			here = tab.name.to_lower()
	if list.scroll_vertical > 0 and list.scroll_vertical + list.size.y >= %Content.size.y - 2.0:
		here = "lamp"
	for tab: Button in %Tabs.get_children():
		tab.set_pressed_no_signal(tab.name.to_lower() == here)


func tap(card: CollectionCard) -> void:
	if not Save.has_item(card.kind, card.item):
		Sound.play("nope")
		card.shake()
		return
	Save.wearing[card.kind] = card.item[0]
	stage.show_off(card.kind)
	Sound.play("tap")
	Save.store()
