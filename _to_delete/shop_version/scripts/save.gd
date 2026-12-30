extends Node
## Remembers lanterns, bought items and the best height. Autoload: use it anywhere as "Save".

signal changed

const FILE := "user://star_over.cfg"

## Every item in the shop: id, name, price.
const STOCK := {
	"hat": [["none", "No hat", 0], ["party", "Party", 30], ["top", "Top hat", 90], ["crown", "Crown", 250]],
	"trail": [["crayon", "Crayon", 0], ["rainbow", "Rainbow", 40], ["ink", "Ink", 70], ["fire", "Fire", 130]],
	"boom": [["stars", "Stars", 0], ["confetti", "Confetti", 50], ["hearts", "Hearts", 80], ["fireworks", "Fireworks", 160]],
	"lamp": [["paper", "Paper", 0], ["jar", "Jar", 60], ["star", "Paper star", 100], ["pumpkin", "Pumpkin", 150]],
}

var coins := 0
var best := 0
var owned: Array = []
var settings := {"sound": true, "music": 0.7, "effects": 0.9, "vibration": true, "shake": true}
var wearing := {"hat": "none", "trail": "crayon", "boom": "stars", "lamp": "paper"}


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(FILE) != OK:
		return
	coins = file.get_value("save", "coins", 0)
	best = file.get_value("save", "best", 0)
	owned = file.get_value("save", "owned", [])
	wearing.merge(file.get_value("save", "wearing", {}), true)
	settings.merge(file.get_value("save", "settings", {}), true)


func store() -> void:
	var file := ConfigFile.new()
	file.set_value("save", "coins", coins)
	file.set_value("save", "best", best)
	file.set_value("save", "owned", owned)
	file.set_value("save", "wearing", wearing)
	file.set_value("save", "settings", settings)
	file.save(FILE)
	changed.emit()


func has_item(kind: String, item: Array) -> bool:
	return item[2] == 0 or owned.has(kind + ":" + item[0])


func can_buy_something(kind: String) -> bool:
	return STOCK[kind].any(func(item: Array) -> bool: return not has_item(kind, item) and item[2] <= coins)


## Forgets lanterns, items and the best height, but keeps the settings.
func start_fresh() -> void:
	coins = 0
	best = 0
	owned = []
	wearing = {"hat": "none", "trail": "crayon", "boom": "stars", "lamp": "paper"}
	store()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		store()
