extends Camera3D

@onready var ball = $"/root/Root/Ball"
var player : RigidBody3D
@onready var players = $"/root/Root/Players"
@onready var targetPosition = ball.position

func _physics_process(_delta):
	player = players.selectedPlayer()
	targetPosition = 0.99 * targetPosition + 0.01 * player.position
	#targetPosition = player.position
	position = targetPosition
	position.y = 5.0
	position.x += 15.0
	
	look_at( targetPosition, Vector3.UP )

	if Input.is_action_just_released("mouse_wheel_down"):
		fov += 1
	elif Input.is_action_just_released("mouse_wheel_up"):
		fov -= 1
		
	fov = clamp( fov, 5.0, 50.0 )
