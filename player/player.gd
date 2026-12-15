extends RigidBody3D
class_name Player

@export var playerID = 0
@export var controllerIDNumber = 0
@export var maxSpeed = 0.6 * 10.0 # m/s
@export var jogAnimationSpeed = 0.6
@export var maxTurningTorque = 11000.0
@export var shootPowerRiseSpeed : float = 3.0
@export var ballLockRange = 3.0 # meters
@export var skeleton : Skeleton3D
@export var physicalBoneSimulator : PhysicalBoneSimulator3D
@export var rightFoot : PhysicalBone3D
@export var leftFoot : PhysicalBone3D
@export var IK : SkeletonIK3D
@export var IK2 : SkeletonIK3D

var superCancelValue = 0.0 # 0.0: no super cancel - 1.0: full super cancel
var maxForce = 5.0 * mass * 6.0 # m/s2 = N
var direction = Vector2()
var shootDirection = Vector3()
var animationPlayer
var inputDirection2D = Vector2()
var inputDirection3D = Vector3()
var dribblePosition = Vector3()
var verticalCamera = false
var delta_position = Vector2()

@onready var debug_draw: DebugDraw3D = %DebugDraw3D
@onready var teamDatas = $"/root/Root/TeamDatas"
@onready var cameras = $"/root/Root/Cameras"
@onready var players = $"/root/Root/Players"
@export var ball : RigidBody3D
#@onready var rightFoot = $"./Animations/RightFoot"
@onready var shootHeightBar = $"./PowerBar/ShootHeightBar"
@onready var shootPowerBar = $"./PowerBar/ShootPowerBar"
@onready var arrow = $"./Arrow"

@onready var controllers = $"/root/Root/Controllers"
@onready var team = $"../"
@onready var radar = $"/root/Root/Radar"

var currentCamera : Camera3D

enum State { STATE_IDLE, STATE_DRIBBLE, STATE_PREPARE_TO_KICK, STATE_KICK }

var currentState = State.STATE_IDLE

# Called when the node enters the scene tree for the first time.
func _ready():
	radar.addPlayerDot()
	
	var mesh = $"./Animations/Armature/Skeleton3D/Ch38_Shirt"
	var mat = mesh.get_active_material(0).duplicate(true)
	
	mat.albedo_color = getTeamColor()
		
	mesh.set_surface_override_material(0, mat)
	
	animationPlayer = $"./Animations/AnimationPlayer"
	
	var animations = ['Jog_02','Kick_05','Idle_01']
	
	var animation = animationPlayer.get_animation('Jog_02')	
	animation.loop = true
	
	for animation2 in animations:
		animation2 = animationPlayer.get_animation(animation2)	
		
	arrow.modulate = getTeamColor()
	
	direction = -get_global_transform().basis.x
	
func resetPowerBar():
	$"./PowerBar/ShootPowerBar".value = 0.0

func getTeamId():
	return team.id
	
func getTeamData():
	return team.getTeamData()

func controller():
	return controllers.controllers[controllerIDNumber-1]

func getControllerIDString():
	return "C" + str(controllerIDNumber) + "_"

func getAxis(name1: String):
	var fullName = getControllerIDString() + name1
	return Input.get_axis( fullName + "-", fullName + "+")

func getTeamColor():
	return getTeamData().getTeamColor()

func getShootHeightBarValue():
	return shootHeightBar.value
	
func getShootPowerBarValue():
	return shootPowerBar.value
	
func getShootCurveFactor():
	return getAxis("Curve")
	#return Input.get_axis( getControllerIDString() + "Curve-", getControllerIDString() + "Curve+")
	#return Input.get_action_strength(controllerID + "_Curve+") - Input.get_action_strength(controllerID + "_Curve-")
	
func getShootSpinFactor():
	#var spin = Input.get_axis( controllerID + "_TopSpin", controllerID + "_BackSpin")
	var spin = getAxis("Spin")
	if spin < 0.0:
		return spin
	else:
		return 2.0 * spin
	#return Input.get_action_	#return Input.get_action_strength(controllerID + "_TopSpin") - Input.get_action_strength(controllerID + "_BackSpin")
	
func shooted():
	shootPowerBar.value = 0

func distanceToBall():
	return (position - ball.position).length()

func rightFootPosition():
	var bone_idx: int = skeleton.find_bone("mixamorig5_RightToeBase")
	var local_bone_transform: Transform3D = skeleton.get_bone_global_pose(bone_idx)
	var global_bone_pos: Vector3 = skeleton.to_global(local_bone_transform.origin)
	return global_bone_pos
	
func leftFootPosition():
	var bone_idx: int = skeleton.find_bone("mixamorig5_LeftToeBase")
	var local_bone_transform: Transform3D = skeleton.get_bone_global_pose(bone_idx)
	var global_bone_pos: Vector3 = skeleton.to_global(local_bone_transform.origin)
	return global_bone_pos


func _deltaAngle(current: Vector2, target: Vector2):
	var targetAngle = atan2( target.y, target.x )
	
	if( targetAngle < 0.0 ):
		targetAngle += 2.0 * PI
	
	var currentAngle = atan2( current.y, current.x ) + PI
	var deltaAngle = targetAngle - currentAngle
	
	if deltaAngle > PI:
		deltaAngle -= 2.0 * PI
	elif deltaAngle < -PI:
		deltaAngle += 2.0 * PI
		
	return deltaAngle

func isNearestPlayerToBall():
	if playerID == players.idOfNearestPlayerToBall():
		return true
	else:
		return false
	
func _physics_process(_delta):
	
	if players.selectedPlayerNumber != playerID:
		return
	
	# Increase max speed when pressing run button
	maxSpeed = 4.5 + 4.5 * Input.get_action_strength("C1_Run")
	
	# Super Cancel value
	superCancelValue = Input.get_action_strength("SuperCancelValue")
	
	currentCamera = $"/root/Root/Cameras".currentCamera()
	
	# Game controller input
	var input = Vector2( Input.get_joy_axis(controllerIDNumber-1, JOY_AXIS_LEFT_X), -Input.get_joy_axis(controllerIDNumber-1, JOY_AXIS_LEFT_Y) )
	
	# Keyboard input
	if playerID == 1:
		if Input.is_action_pressed("ui_up"):
			input = Vector2( 0.0, +1.0 )
		elif Input.is_action_pressed("ui_down"):
			input = Vector2( 0.0, -1.0 )
			
		if Input.is_action_pressed("ui_left"):
			input += Vector2( -1.0, 0.0 )
		elif Input.is_action_pressed("ui_right"):
			input += Vector2( +1.0, 0.0 )
		
	# Direction where player moves when moving joystick up
	var cameraForward = currentCamera.transform.basis.z.normalized()
	
	# Movement depends on camera direction
	inputDirection3D = -cameraForward * input.y - cameraForward.cross(Vector3.UP) * input.x
	inputDirection2D =  Vector2( -inputDirection3D.z, -inputDirection3D.x )
	
	# Direction where player is facing
	direction = -get_global_transform().basis.x
	
	input = inputDirection2D
	
	var inputAngle = atan2( input.y, input.x )
	$"./Arrow".rotation = Vector3( $"./Arrow".rotation.x, inputAngle - rotation.y, $"./Arrow".rotation.z )
		
	var ballFuturePosition = ball.position + 0.2 * ball.linear_velocity
	if %Debug.showDebugLines:
		debug_draw.draw_line(ball.position, ballFuturePosition, Color.WHITE, 2.0)
	var deltaPosition3D = position - ballFuturePosition
	var deltaPosition2D = Vector2(deltaPosition3D.z,deltaPosition3D.x)
		
	# AI
	#
	if (
			##isNearestPlayerToBall() 
			##and abs( ball.position.z ) < 50.0
			##false
			##and 
			#not controller().isSuperCancelPressed()
			#and 
			deltaPosition2D.length() < ballLockRange
			#and 
			#ball.linear_velocity.length_squared() > 0.1
			#and 
			#deltaPosition2D.length() > 0.5
			#and deltaPosition2D.length() > 0.7
	):
		#input = deltaPosition2D#.normalized()
		input = lerp( input, deltaPosition2D, 0.9*deltaPosition2D.limit_length().length() )
		#if ( ( currentState == State.STATE_PREPARE_TO_KICK ) or ( currentState == State.STATE_KICK ) ):
			#input = 3.0 * deltaPosition2D
		#else:
			#currentState = State.STATE_DRIBBLE
#
			#var r = deltaPosition2D.normalized().dot(inputDirection2D.normalized())
			#
			#if ( deltaPosition2D.length() < 0.3 ) and ( inputDirection2D.length() < 0.3 ):
				##input = Vector2.ZERO
				#pass
			#elif r > 0.0: # input direction similar to direction to ball
				#input = lerp( deltaPosition2D, inputDirection2D, 0.6 )
			#else: # input direction opposite to direction to ball
				#input = lerp( deltaPosition2D, -inputDirection2D.normalized(), 1.0 )
	else:
		input = inputDirection2D
		
	input = input.limit_length()
	#direction = -get_global_transform().basis.x
	
	var targetAngle = atan2( input.y, input.x )
	
	if( targetAngle < 0.0 ):
		targetAngle += 2.0 * PI
	
	var currentAngle = rotation.y + PI
	var deltaAngle = targetAngle - currentAngle
	
	if deltaAngle > PI:
		deltaAngle -= 2.0 * PI
	elif deltaAngle < -PI:
		deltaAngle += 2.0 * PI
	
	#if deltaPosition2D.length() > 0.1:
	var turningTorque = 0.002 * input.length() * mass * maxTurningTorque * (deltaAngle*abs(deltaAngle)) * Vector3.UP / ( linear_velocity.length() + 2.0 )
	apply_torque( turningTorque.limit_length(maxTurningTorque) );
	
	#if deltaAngle > 0.5 * PI:
		#apply_central_force( -0.001*abs(deltaAngle) * mass * maxForce * input.length() * Vector3( sin( rotation.y ), 0.0, cos( rotation.y ) ));
	
	if( linear_velocity.length() < maxSpeed ):# and deltaPosition2D.length() > 0.3):
		apply_central_force( (0.02 * mass * maxForce * input.limit_length(0.7).length_squared() - 2.0*linear_velocity.length()) * Vector3( sin( rotation.y ), 0.0, cos( rotation.y ) ));
	#else:
		#apply_central_force( -linear_velocity + 0*input.length() * mass * maxForce * Vector3( sin( rotation.y ), 0.0, cos( rotation.y ) ));
		
	
	var tf = get_global_transform()
	var vel = get_linear_velocity()
	var right_normal = tf.basis.x
	#get the orthogonal velocity vector
	var right_vel = right_normal.dot(vel) * right_normal
	apply_central_impulse( - mass * right_vel );
	
	delta_position = $"/root/Root/Ball".position - (position - 1.0 * Vector3(direction.normalized().y,0.0,direction.normalized().x))


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	
	if players.selectedPlayerNumber != playerID:
		return
	
	# Super Cancel
	#if controller().isSuperCancelPressed():
		#ball.prepareToShoot = false
		#ball.shooting = false
		#ball.shootPowerFactor = 0.0
		#$"./ShootPowerBar".value = 0.0
	
	var screen_pos : Vector2
	if cameras.currentCamera().is_position_in_frustum(position):
		screen_pos = cameras.currentCamera().unproject_position( position )
	
	$"./PowerBar/ShootPowerBar".position = Vector2( screen_pos.x -25, screen_pos.y + 15 )
	
	var animationTree = $"./Animations/AnimationTree"
	var stateMachine = animationTree.get("parameters/playback")
	
	var tf = get_global_transform()
	var right_normal = tf.basis.z
	
	#animationTree.set("parameters/WalkRun/Blend2/blend_amount", 0.5*linear_velocity.dot(right_normal)/maxSpeed)
	
	animationTree.root_motion_track = ""
	
	if stateMachine.get_current_node() == "Jog_02":
		animationTree.advance( jogAnimationSpeed * linear_velocity.dot(right_normal) * delta )
	elif stateMachine.get_current_node() == "FastRun":
		animationTree.root_motion_track = ""
		animationTree.advance( 0.05 * linear_velocity.dot(right_normal) * delta )
	elif stateMachine.get_current_node() == "Kick_05":
		animationTree.root_motion_track = "Armature/Skeleton3D:mixamorig5_Hips"
		animationTree.advance( delta )
	else:
		animationTree.advance(delta)
	
	if Input.is_action_just_pressed( controller().getAction("Shoot") ):
		# Puppet mode
		#ragdoll.puppet(true)
		#var dir = Vector3.UP
		#ragdoll.puppet_hit(&"mixamorig5_LeftArm", dir * 12.0)
		#ragdoll.puppet_hit(&"Head", dir * 12.0)
		#ragdoll.balance_lost.connect(func(): ragdoll.release("fall"))
		# while ragdoll.stumbling(): move the character at ragdoll.stumble_velocity()
		
		#stateMachine.travel("Kick_05")
		currentState = State.STATE_PREPARE_TO_KICK
		shootDirection = Vector3( -direction.y, 0.0, -direction.x )
		ball.prepareToShoot = true
		ball.shootHeightFactor = getShootHeightBarValue()
		ball.shootCurveFactor = getShootCurveFactor()
		ball.shootSpinFactor = getShootSpinFactor()
		
	if linear_velocity.length() < 0.3:
		currentState = State.STATE_IDLE
		stateMachine.travel("Idle_12")
	elif linear_velocity.length() < 5.0:
		stateMachine.travel("Jog_02")
	else:
		stateMachine.travel("FastRun")
		
		
	if Input.is_action_just_released( controller().getAction("Shoot") ):
		#stateMachine.travel("Kick_05")
		ball.shooting = true
		ball.shootPowerFactor = getShootPowerBarValue()
		currentState = State.STATE_KICK
		
	if ball.prepareToShoot and delta_position.length() < 0.8:
		#pass
		currentState = State.STATE_KICK
		#stateMachine.travel("Kick_05")
		
	if Input.is_action_pressed( controller().getActionShoot() ):
		currentState = State.STATE_PREPARE_TO_KICK
		#stateMachine.travel("Kick_05")
		$"./PowerBar/ShootPowerBar".value += shootPowerRiseSpeed
	else:
		$"./PowerBar/ShootPowerBar".value -= 0.1 * shootPowerRiseSpeed
	
	$"./PowerBar/ShootHeightBar".value = 0.7 + 0.7*Input.get_action_strength("C1_ShootHeight+") - 0.3*Input.get_action_strength("C1_ShootHeight-")

	if delta_position.length() < 0.8:
		IK.start()
		IK.start()
	else:
		IK.stop()
		IK.stop()
