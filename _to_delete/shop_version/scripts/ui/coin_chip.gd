extends PanelContainer
## Shows how many lanterns you have.


func _ready() -> void:
	Save.changed.connect(refresh)
	visibility_changed.connect(refresh)
	refresh()


func refresh() -> void:
	$Row/Count.text = str(Save.coins)
