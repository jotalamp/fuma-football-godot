extends Area3D

@onready var scoreboard = $"/root/Root/Scoreboard"
@onready var resetTimer = $"/root/Root/Scoreboard/ResetTimer"

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("ball"):# and %ResetTimer2.wait_time == 0.0:
		if resetTimer.is_stopped():
			resetTimer.start()
			get_parent().goals += 1
			scoreboard.updateScore()
		#$"/root/Root/Stadium/CrowdSound".unit_db = 11.0
