extends Node3D

@export var magnusForceFactor = 0.3

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit() # Quits the game
