extends Control
## Keeps everything inside it away from the phone's notch and home bar.


func _ready() -> void:
	get_viewport().size_changed.connect(fit)
	fit()


func fit() -> void:
	if not OS.has_feature("mobile"):
		return
	var window := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	var scaling := get_viewport_rect().size.y / window.y
	offset_top = maxf(0.0, safe.position.y) * scaling
	offset_bottom = -maxf(0.0, window.y - safe.end.y) * scaling
