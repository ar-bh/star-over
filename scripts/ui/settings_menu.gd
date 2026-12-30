class_name SettingsMenu
extends Control
## One menu for settings and pause. Paused adds "Keep going" and "Home".

signal resumed
signal quit

var is_pause := false
var sure := false   # tapped "Start fresh" once already


func _ready() -> void:
	%Sound.toggled.connect(func(on: bool) -> void: change("sound", on))
	%Music.value_changed.connect(func(value: float) -> void: change("music", value))
	%Effects.value_changed.connect(func(value: float) -> void: change("effects", value))
	%Effects.drag_ended.connect(func(_changed: bool) -> void: Sound.play("wall"))  # so you can hear how loud
	%Vibration.toggled.connect(func(on: bool) -> void:
		change("vibration", on)
		if on:
			Input.vibrate_handheld(40))
	%Shake.toggled.connect(func(on: bool) -> void: change("shake", on))
	%Close.pressed.connect(close)
	%KeepGoing.pressed.connect(close)
	%Home.pressed.connect(func() -> void:
		close()
		quit.emit())
	%Fresh.pressed.connect(start_fresh)


func open(from_pause: bool) -> void:
	is_pause = from_pause
	sure = false
	%Heading.text = "Paused" if from_pause else "Settings"
	%PauseButtons.visible = from_pause
	%Close.visible = not from_pause
	%Fresh.visible = not from_pause
	%Fresh.text = "Start fresh"
	%Sound.set_pressed_no_signal(Save.settings.sound)
	%Music.set_value_no_signal(Save.settings.music)
	%Effects.set_value_no_signal(Save.settings.effects)
	%Vibration.set_pressed_no_signal(Save.settings.vibration)
	%Shake.set_pressed_no_signal(Save.settings.shake)
	refresh()
	show()
	$Appear.play("appear")
	Sound.play("tap")


func close() -> void:
	hide()
	Save.store()
	Sound.play("tap", 0.85)
	resumed.emit()


func change(setting: String, value: Variant) -> void:
	Save.settings[setting] = value
	Sound.apply_settings()
	refresh()
	if value is bool:
		Sound.play("tap")


## The volume rows fade out while everything is muted.
func refresh() -> void:
	for row: Control in [%MusicRow, %EffectsRow]:
		row.modulate.a = 1.0 if Save.settings.sound else 0.4
	%SoundPicture.texture = load("res://art/ui/sound_%s.svg" % ("on" if Save.settings.sound else "off"))


## Erases lanterns, items and best height. Needs two taps.
func start_fresh() -> void:
	if not sure:
		sure = true
		%Fresh.text = "Erase everything?"
		Sound.play("nope")
		return
	Save.start_fresh()
	close()
	quit.emit()
