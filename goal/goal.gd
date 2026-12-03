extends Area3D

var goals = 0

func _on_body_entered(body: Node3D) -> void:
	if body is RigidBody3D:
		#var b = body as RigidBody3D
		if body.linear_velocity.length() > 7.0:
			body.linear_velocity = body.linear_velocity.limit_length(7.0)
