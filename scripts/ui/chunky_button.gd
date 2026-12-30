class_name ChunkyButton
extends Button
## A button with a picture next to its words. Edit them in its Content node.

@onready var content: Control = $Content


func _ready() -> void:
	button_down.connect(func() -> void: content.position.y += 5.0)  # sinks with the button
	button_up.connect(func() -> void: content.position.y -= 5.0)


func set_words(words: String) -> void:
	$Content/Row/Words.text = words


func set_picture(picture: Texture2D) -> void:
	$Content/Row/Picture.texture = picture
