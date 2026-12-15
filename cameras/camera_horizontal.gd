extends Camera3D

@onready var ball = $"/root/Root/Ball"
@onready var players = $"/root/Root/Players"
@export var player : RigidBody3D
@onready var targetPosition = ball.position

func _physics_process(_delta):
	player = players.selectedPlayer()
	targetPosition = 0.97 * targetPosition + 0.03 * player.position
	position = targetPosition
	position.y = 5.0
	position.z += 15.0
	look_at( targetPosition, Vector3.UP )

	if Input.is_action_just_released("mouse_wheel_down"):
		fov += 1
	elif Input.is_action_just_released("mouse_wheel_up"):
		fov -= 1
		
	fov = clamp( fov, 1.0, 50.0 )
