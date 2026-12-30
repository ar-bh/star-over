class_name UI
extends CanvasLayer
## Switches between the screens, and scrolls between the home screen and the shop below it.
## How the screens look is all in scenes/ui, and the shared styles are in art/ui/theme.tres.

@onready var game: Game = owner
@onready var home: Control = $Home
@onready var hud: Control = $Hud
@onready var results: Control = $Results
@onready var replay_screen: Control = $ReplayScreen
@onready var settings: SettingsMenu = $Settings
@onready var shop: Shop = $Shop

var page := 0.0            # 0 is the home screen, 1 is the shop
var metres := 0
var counted := false

var finger_down := false
var scrolling := false     # this drag is moving between home and the shop
var finger_start := Vector2.ZERO
var page_start := 0.0
var shop_was_at_top := false
var slide: Tween


func _ready() -> void:
	home.get_node("%ShopSign").pressed.connect(go_to_page.bind(1.0))
	home.get_node("%Settings").pressed.connect(settings.open.bind(false))
	hud.get_node("%Pause").pressed.connect(pause)
	settings.resumed.connect(func() -> void: get_tree().paused = false)
	settings.quit.connect(func() -> void:
		get_tree().paused = false
		game.go_home())
	results.get_node("%StarOver").pressed.connect(game.star_over)
	results.get_node("%Home").pressed.connect(game.go_home)
	results.get_node("%Replay").pressed.connect(func() -> void: game.replay.play())
	results.get_node("%Shop").pressed.connect(func() -> void:
		game.go_home()
		go_to_page(1.0))
	shop.get_node("%Back").pressed.connect(go_to_page.bind(0.0))
	replay_screen.get_node("%Skip").pressed.connect(skip_replay)
	replay_screen.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			skip_replay())
	Save.changed.connect(refresh_alerts)
	refresh_alerts()
	show_home()


func show_only(screen: Control) -> void:
	for s: Control in [home, hud, results, replay_screen]:
		s.visible = s == screen
	set_page(0.0)


func show_home() -> void:
	show_only(home)
	for part: String in ["%Title", "%ShopSign", "%Settings"]:
		home.get_node(part).show()
	home.get_node("%Best").text = "Best %d m" % Save.best
	home.get_node("%Best").get_parent().visible = Save.best > 0


## Only the "drag back" hint, for going straight into another run.
func show_guide() -> void:
	show_home()
	for part: String in ["%Title", "%ShopSign", "%Settings"]:
		home.get_node(part).hide()


func show_play() -> void:
	show_only(hud)
	set_height(0)


func set_height(value: int) -> void:
	hud.get_node("%Height").text = "%d m" % value


func pop_height() -> void:
	hud.get_node("%Pop").stop()
	hud.get_node("%Pop").play("pop")


func pause() -> void:
	if game.mode == Game.Mode.PLAY and not get_tree().paused:
		get_tree().paused = true
		settings.open(true)


# ---------- scrolling down to the shop ----------

func can_scroll() -> bool:
	return home.visible and home.get_node("%ShopSign").visible and not settings.visible


func set_page(value: float) -> void:
	page = clampf(value, 0.0, 1.0)
	var tall := game.screen().y
	home.position.y = -page * tall
	shop.position.y = (1.0 - page) * tall
	if shop.visible != (page > 0.0):
		shop.visible = page > 0.0
		if shop.visible:
			shop.open()
		else:
			Save.store()


func go_to_page(value: float) -> void:
	if slide:
		slide.kill()
	game.star.aiming = false
	Sound.play("tap", 0.8)
	slide = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	slide.tween_method(set_page, page, value, 0.45)


func _input(event: InputEvent) -> void:
	if not can_scroll():
		finger_down = false
		scrolling = false
		return
	if event is InputEventMouseButton:
		var wheel: int = event.button_index
		if event.pressed and wheel == MOUSE_BUTTON_WHEEL_DOWN and page == 0.0:
			go_to_page(1.0)
		elif event.pressed and wheel == MOUSE_BUTTON_WHEEL_UP and page == 1.0 and shop.at_top():
			go_to_page(0.0)
		elif wheel == MOUSE_BUTTON_LEFT and event.pressed:
			finger_down = true
			finger_start = event.position
			page_start = page
			shop_was_at_top = shop.at_top() or shop.is_above_list(event.position)
		elif wheel == MOUSE_BUTTON_LEFT:
			finger_down = false
			if scrolling:
				scrolling = false
				var moved := page - page_start
				go_to_page((1.0 if moved > 0.0 else 0.0) if absf(moved) > 0.12 else page_start)
				get_viewport().set_input_as_handled()
	elif event is InputEventPanGesture:  # two fingers on a Mac trackpad
		if event.delta.y > 0.3 and page == 0.0:
			go_to_page(1.0)
		elif event.delta.y < -0.3 and page == 1.0 and shop.at_top():
			go_to_page(0.0)
	elif event is InputEventMouseMotion and finger_down:
		var moved: Vector2 = event.position - finger_start
		var up_and_down := absf(moved.y) > absf(moved.x) * 1.3
		# on the home screen only a swipe up counts, because dragging down is how he dashes
		if not scrolling and up_and_down and ((page_start == 0.0 and moved.y < -16.0) or (page_start == 1.0 and moved.y > 16.0 and shop_was_at_top)):
			scrolling = true
			game.star.aiming = false
			if slide:
				slide.kill()
		if scrolling:
			set_page(page_start - moved.y / game.screen().y)
			get_viewport().set_input_as_handled()


## The red dot: only when there is something new he can afford.
func refresh_alerts() -> void:
	var something := Save.STOCK.keys().any(func(kind: String) -> bool: return Save.can_buy_something(kind))
	home.get_node("%Alert").visible = something
	results.get_node("%Alert").visible = something


# ---------- after a run ----------

func run_over(height: int, new_best: bool, coins: int) -> void:
	metres = height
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
	results.get_node("%Portrait").visible = game.screen().y > 640.0  # no room for him on short screens
	var label: Label = results.get_node("%Height")
	if counted:
		return
	counted = true
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(n: float) -> void: label.text = "%d m" % roundi(n), 0.0, float(metres), 0.5)
	results.get_node("%Appear").play("appear")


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
		if settings.visible:
			settings.close()
		elif page > 0.0:
			go_to_page(0.0)
		elif game.replaying:
			skip_replay()
		else:
			pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready():
		pause()
