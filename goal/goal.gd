extends Area3D


# Declare member variables here. Examples:
# var a = 2
# var b = "text"
var goals = 0
@onready var scoreboard = $"/root/Root/Scoreboard"
@onready var resetTimer = $"/root/Root/Scoreboard/ResetTimer"

# Called when the node enters the scene tree for the first time.
func _ready():
	pass


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
	#pass

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("ball"):# and %ResetTimer2.wait_time == 0.0:
		var b = body as RigidBody3D
		if b.linear_velocity.length() > 20.0:
			b.linear_velocity = b.linear_velocity.limit_length(20.0)
		resetTimer.start()
		goals += 1
		scoreboard.updateScore()
		#$"/root/Root/Stadium/CrowdSound".unit_db = 11.0
