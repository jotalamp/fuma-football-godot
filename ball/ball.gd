extends RigidBody3D

var _initial_transform
@export var maxShootPower : float
var shooting = false
var prepareToShoot = false

@onready var debug_draw: DebugDraw3D = %DebugDraw3D
@onready var players = $"/root/Root/Players"
@onready var resetTimer = $"/root/Root/Scoreboard/ResetTimer"
@export var nearestPlayer : Player

@export var magnusForceFactor = 0.3
@export var shootHeightFactor = 2.0
@export var shootPowerFactor = 1.0
@export var shootCurveFactor = 2.0
@export var shootSpinFactor = 2.0

var collision_force : Vector3 = Vector3.ZERO

enum ResetState { NO_RESET, RESET_TO_CENTER, RESET_TO_PLAYER }
var currentResetState = ResetState.NO_RESET

func _ready():
	currentResetState = ResetState.NO_RESET
	#shootPowerBar.value = 0.0
	_initial_transform = self.global_transform

func _process(_delta):
	
	nearestPlayer = players.nearestPlayerToBall()
	
	var delta_position = nearestPlayer.position - position
	
	#var playerShootPowerBarValue = nearestPlayer.shootPowerBarValue()

	#var player_direction = Vector2()
	#player_direction = nearestPlayer.direction.normalized
	
	#if ( shooting or prepareToShoot ) and delta_position.length() < 0.5:
	
	# cancel shoot if ball is lost
	if shooting and delta_position.length() > 4.0:
		shooting = false
		nearestPlayer.resetPowerBar()
		
	var ballToRightFootDistance = (nearestPlayer.rightFootPosition() - position).length()
	var ballToLeftFootDistance = (nearestPlayer.leftFootPosition() - position).length()
	
	#if shooting and delta_position.length() < 0.6:
	if shooting and ((ballToRightFootDistance < 0.4)or(ballToLeftFootDistance < 0.4)):
		
		#var player_direction_3d = Vector3( -player_direction.y, 0.0, -player_direction.x )
		var player_direction_3d = Vector3.ZERO
		player_direction_3d += 2.5 * nearestPlayer.inputDirection3D
		player_direction_3d = player_direction_3d.normalized()
		
		apply_central_impulse( 
				( 0.1 + 1.3 * shootPowerFactor * maxShootPower ) * 
				Vector3( 
					player_direction_3d.x, 
					( 0.4 + 0.5*nearestPlayer.controller().getShootHeight() ) * 0.4 * shootPowerFactor, 
					player_direction_3d.z 
				).normalized() + 0.5 * nearestPlayer.linear_velocity);
		
		#var top_spin = ( 0.7 - Input.get_joy_axis(0, 6) ) * player_direction_3d.cross(Vector3(0.0, 1.0, 0.0)).normalized()
		shootSpinFactor = nearestPlayer.getShootSpinFactor()
		var top_spin = 0.1 * ( 0.1 - 1.1 * shootSpinFactor ) * player_direction_3d.cross(Vector3(0.0, 1.0, 0.0)).normalized()
		top_spin *= -1.0
		#var top_spin = shootSpinFactor * player_direction_3d.cross(Vector3(0.0, 1.0, 0.0))
		apply_torque_impulse( Vector3( 0.5 * top_spin.x, -6.0 * nearestPlayer.controller().getAxis("Curve"), 0.5 * top_spin.z ) )
		shooting = false
		nearestPlayer.shooted()
		prepareToShoot = false
		
		$KickAndBounceSound.volume_db = 40.0 * shootPowerFactor
		$KickAndBounceSound.play()
	
	# Dribble
	#if delta_position.length() < 0.4 and nearestPlayer.inputDirection2D.length() > 0.1:
	#if nearestPlayer.inputDirection2D.length() < 0.2:
		
	if ( ( ballToRightFootDistance < 0.3 ) or ( ballToLeftFootDistance < 0.3) ):
		if nearestPlayer.inputDirection2D.length() > 0.1:
			var positionAtFrontOfPlayer = nearestPlayer.position + 30.0 * nearestPlayer.inputDirection3D
			var impulseDirection = positionAtFrontOfPlayer - position
			impulseDirection.y = 0.25 * impulseDirection.length()
			var dribbleImpulse = 0.11 * impulseDirection.normalized() * (2.0+0.2*nearestPlayer.inputDirection2D.length()+0.3*nearestPlayer.linear_velocity.length()) - 0.03*linear_velocity
			apply_central_impulse( dribbleImpulse.limit_length(0.5) );
		#else: # stop the ball
			#var impulseDirection = -0.5*linear_velocity
			#apply_central_impulse( delta * impulseDirection );
			
func _physics_process(_delta):
	if position.y < 0.23:
		linear_damp = 0.32
		angular_damp = 0.32
	else:
		linear_damp = 0.9 * 0.12
		angular_damp = 0.1 * 0.09
	# magnus force
	apply_central_force( 0.0001*magnusForceFactor * angular_velocity.cross(linear_velocity) * linear_velocity.length())
	

func _integrate_forces(state):
	if Input.is_action_just_pressed("reset"):
		pass
		currentResetState = ResetState.RESET_TO_PLAYER
		
	if Input.is_action_just_pressed("reset") and Input.is_action_pressed("CursorChange"):
		currentResetState = ResetState.RESET_TO_CENTER

	match currentResetState:
		ResetState.RESET_TO_PLAYER:
			#transform = nearestPlayer.global_transform
			transform = players.selectedPlayer().global_transform
			transform.origin += 2.0 * transform.basis.z + Vector3.UP
			state.set_transform(transform)
			linear_velocity = Vector3()
			resetTimer.stop()
			currentResetState = ResetState.NO_RESET
		
		ResetState.RESET_TO_CENTER:
			state.set_transform(_initial_transform)
			linear_velocity = Vector3()
			resetTimer.stop()
			currentResetState = ResetState.NO_RESET
		
	collision_force = Vector3.ZERO
	
	for i in range(state.get_contact_count()):
		collision_force += state.get_contact_impulse(i) * state.get_contact_local_normal(i)

func _on_body_shape_entered(_body_rid: RID, body: Node, _body_shape_index: int, _local_shape_index: int) -> void:
	if collision_force.length() > 0.5:
		
		if body.is_in_group("posts"):
			$HitPostSound.volume_db = 1.8 * collision_force.length()
			$HitPostSound.play()
			
		elif collision_force.length() > 0.5:
			$KickAndBounceSound.volume_db = 1.9 * collision_force.length()
			$KickAndBounceSound.play()
		pass


func _on_reset_timer_timeout() -> void:
		currentResetState = ResetState.RESET_TO_CENTER
		#$"/root/Root/Referee/WhistleSound".play()
