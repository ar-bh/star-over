extends Node
## Remembers what he has found, what he is wearing, and the best height. Autoload: use it anywhere as "Save".

signal changed

const FILE := "user://star_over.cfg"

## Everything he can wear: id, name, and how high up it hides (in metres).
## 0 means he has it from the start. The game puts one in the tower now and then,
## and only picks things he hasn't found yet.
const ITEMS := {
	"hat": [["none", "No hat", 0], ["party", "Party hat", 12], ["top", "Top hat", 70], ["crown", "Crown", 250]],
	"trail": [["crayon", "Crayon trail", 0], ["rainbow", "Rainbow trail", 18], ["ink", "Ink trail", 55], ["fire", "Fire trail", 140]],
	"boom": [["stars", "Star burst", 0], ["confetti", "Confetti", 40], ["hearts", "Hearts", 110], ["fireworks", "Fireworks", 200]],
	"lamp": [["paper", "Paper lanterns", 0], ["jar", "Jar lanterns", 28], ["star", "Star lanterns", 90], ["pumpkin", "Pumpkin lanterns", 170]],
}

var best := 0
var found: Array = []      # like "hat:party"
var unseen: Array = []     # found, but not looked at in the collection yet
var settings := {"sound": true, "music": 0.7, "effects": 0.9, "vibration": true, "shake": true}
var wearing := {"hat": "none", "trail": "crayon", "boom": "stars", "lamp": "paper"}


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(FILE) != OK:
		return
	best = file.get_value("save", "best", 0)
	found = file.get_value("save", "owned", [])
	unseen = file.get_value("save", "unseen", [])
	wearing.merge(file.get_value("save", "wearing", {}), true)
	settings.merge(file.get_value("save", "settings", {}), true)


func store() -> void:
	var file := ConfigFile.new()
	file.set_value("save", "best", best)
	file.set_value("save", "owned", found)
	file.set_value("save", "unseen", unseen)
	file.set_value("save", "wearing", wearing)
	file.set_value("save", "settings", settings)
	file.save(FILE)
	changed.emit()


func has_item(kind: String, item: Array) -> bool:
	return item[2] == 0 or found.has(kind + ":" + item[0])


## He grabbed it in the tower. He puts it on straight away.
func find(kind: String, item: Array) -> void:
	found.append(kind + ":" + item[0])
	unseen.append(kind + ":" + item[0])
	wearing[kind] = item[0]
	store()


## Something he hasn't found yet that could hide at this height, or an empty array.
## Returns [kind, item]. Easier finds come up more often.
func something_to_find(metres: float) -> Array:
	var hiding: Array = []
	for kind: String in ITEMS:
		for item: Array in ITEMS[kind]:
			if not has_item(kind, item) and item[2] <= metres:
				hiding.append([kind, item])
	if hiding.is_empty():
		return []
	hiding.sort_custom(func(a: Array, b: Array) -> bool: return a[1][2] < b[1][2])
	return hiding[mini(randi() % hiding.size(), randi() % hiding.size())]


func total() -> int:
	return ITEMS.values().reduce(func(sum: int, list: Array) -> int: return sum + list.size(), 0)


func how_many_found() -> int:
	return ITEMS.size() + found.size()  # one of each kind is his from the start


## Forgets his items and the best height, but keeps the settings.
func start_fresh() -> void:
	best = 0
	found = []
	unseen = []
	wearing = {"hat": "none", "trail": "crayon", "boom": "stars", "lamp": "paper"}
	store()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		store()
