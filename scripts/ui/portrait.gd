extends Control
## The star sitting on the results screen.

@export var act := "idle"

var clock := 0.0


func _process(delta: float) -> void:
	clock += delta
	$Star.wear(Save.wearing.hat)
	$Star.show_pose(act, int(clock * 5.0) % StarPoses.HEADS[act].size())
