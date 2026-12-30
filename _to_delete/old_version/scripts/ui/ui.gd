class_name UI
extends CanvasLayer
## Switches between the screens and fills in their numbers.
## How the screens look is all in scenes/ui, and the shared button styles are in art/ui/theme.tres.

@onready var game: Game = owner
@onready var home: Control = $Home
@onready var hud: Control = $Hud
@onready var results: Control = $Results
@onready var replay_screen: Control = $ReplayScreen
@onready var pause_menu: Control = $PauseMenu
@onready var shop: Shop = $Shop

var metres := 0
var got := 0
var counted := false


func _ready() -> void:
	home.get_node("%Shop").pressed.connect(shop.open)
	home.get_node("%Sound").pressed.connect(switch_sound)
	hud.get_node("%Pause").pressed.connect(pause.bind(true))
	pause_menu.get_node("%Resume").pressed.connect(pause.bind(false))
	pause_menu.get_node("%Sound").pressed.connect(switch_sound)
	pause_menu.get_node("%Home").pressed.connect(func() -> void:
		pause(false)
		game.go_home())
	results.get_node("%StarOver").pressed.connect(game.star_over)
	results.get_node("%Home").pressed.connect(game.go_home)
	results.get_node("%Replay").pressed.connect(func() -> void: game.replay.play())
	results.get_node("%Shop").pressed.connect(shop.open)
	replay_screen.get_node("%Skip").pressed.connect(skip_replay)
	replay_screen.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			skip_replay())
	Save.changed.connect(refresh_shop_buttons)
	shop.closed.connect(show_next_item)
	refresh_shop_buttons()
	show_home()


func show_only(screen: Control) -> void:
	for s: Control in [home, hud, results, replay_screen, pause_menu, shop]:
		s.visible = s == screen


func show_home() -> void:
	show_only(home)
	home.get_node("%Title").show()
	home.get_node("%Dock").show()
	home.get_node("%Coins").show()
	home.get_node("%Best").text = "Best %d m" % Save.best
	home.get_node("%Best").get_parent().visible = Save.best > 0


## Only the "drag back" hint, for going straight into another run.
func show_guide() -> void:
	show_home()
	home.get_node("%Title").hide()
	home.get_node("%Dock").hide()
	home.get_node("%Coins").hide()


func show_play() -> void:
	show_only(hud)
	set_height(0)


func set_height(value: int) -> void:
	hud.get_node("%Height").text = "%d m" % value


func pop_height() -> void:
	hud.get_node("%Pop").stop()
	hud.get_node("%Pop").play("pop")


func pause(on: bool) -> void:
	if on and game.mode != Game.Mode.PLAY:
		return
	get_tree().paused = on
	pause_menu.visible = on


func switch_sound() -> void:
	Sound.on = not Sound.on
	Sound.play("tap")
	var icon: Texture2D = load("res://art/ui/sound_%s.svg" % ("on" if Sound.on else "off"))
	home.get_node("%Sound").icon = icon
	var button: ChunkyButton = pause_menu.get_node("%Sound")
	button.set_picture(icon)
	button.set_words("Sound on" if Sound.on else "Sound off")


# ---------- after a run ----------

func run_over(height: int, new_best: bool, coins: int) -> void:
	metres = height
	got = coins
	counted = false
	show_only(null)
	results.get_node("%Best").text = "Best %d m" % Save.best
	results.get_node("%Best").visible = not new_best
	results.get_node("%NewBest").visible = new_best
	results.get_node("%Got").text = "+%d" % coins
	results.get_node("%Replay").visible = game.replay.has_clip()
	results.get_node("%Portrait").act = "tease" if new_best else "idle"


func show_results() -> void:
	show_only(results)
	results.get_node("%Portrait").visible = game.screen().y > 700.0  # no room for him on short screens
	show_next_item()
	var label: Label = results.get_node("%Height")
	if counted:
		return
	counted = true
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(n: float) -> void: label.text = "%d m" % roundi(n), 0.0, float(metres), 0.5)
	results.get_node("%Appear").play("appear")


## The bar that shows how close the next thing in the shop is.
func show_next_item() -> void:
	var item := Save.next_item()
	results.get_node("%Next").visible = not item.is_empty()
	if item.is_empty():
		return
	var ending: String = {"hat": " hat" if item[0] == "party" else "", "trail": " trail", "boom": " burst", "lamp": " lanterns"}[item[3]]
	results.get_node("%NextText").text = "Next: %s%s, %d of %d" % [item[1], ending, Save.coins, item[2]]
	var bar: ProgressBar = results.get_node("%NextBar")
	bar.max_value = item[2]
	bar.value = maxi(0, Save.coins - got)
	create_tween().tween_property(bar, "value", Save.coins, 0.8).set_delay(0.3)


func refresh_shop_buttons() -> void:
	var something := Save.STOCK.keys().any(func(kind: String) -> bool: return Save.can_buy_something(kind))
	home.get_node("%Alert").visible = something
	results.get_node("%Alert").visible = something


# ---------- replay ----------

func show_replay(title: String) -> void:
	show_only(replay_screen)
	replay_screen.get_node("%Title").text = title.replace(" ", "\n") if title.length() > 11 else title
	replay_screen.get_node("%Title").hide()


func replay_progress(done: float, good_part: bool) -> void:
	replay_screen.get_node("%Bar").value = done
	if good_part and not replay_screen.get_node("%Title").visible:
		replay_screen.get_node("%Title").show()
		replay_screen.get_node("%Pop").play("pop")


func skip_replay() -> void:
	if game.replaying:
		game.replay.stop()
		show_results()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if shop.visible:
			shop.close()
		elif game.replaying:
			skip_replay()
		else:
			pause(not get_tree().paused)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready():
		pause(true)
