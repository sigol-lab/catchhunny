extends RigidBody3D
## A body whose authority was moved by a streamed street or respawn can
## report an enormous kinematic velocity at the next contact. Only discard
## that spurious velocity from parked rigs. Keep real road and crane impacts.
var prior := Vector3.ZERO
var prior_spin := Vector3.ZERO
var softened := 0
var rest_normal := Vector3.ZERO
var rest_time := 0.
var guided := false

func _integrate_forces(state: PhysicsDirectBodyState3D):
	rest_time = maxf(0.,rest_time-state.step)
	if (state.linear_velocity-prior).length_squared()>36.:
		for i in state.get_contact_count():
			var other = state.get_contact_collider_object(i)
			if not other is CharacterBody3D or not "machine_id" in other: continue
			if absf(other.speed)>.44 or other.dynamics.engaged() or other.dynamics.kick.length_squared()>.24: continue
			var n := state.transform.basis*state.get_contact_local_normal(i)
			var speed := state.get_contact_collider_velocity_at_position(i)
			var outgoing := state.linear_velocity.length()
			if speed.length_squared()<=36. and outgoing<=prior.length()+5.5: continue
			state.linear_velocity = prior.slide(n)*.58+n*clampf(prior.dot(n)*-.11,.03,.82)
			state.angular_velocity = prior_spin*.54
			rest_time = .56
			rest_normal = n.normalized()
			softened += 1
			break
	# Grip force is still limited by the human, even when pressing against
	# an immovable body for many ticks. Throwing releases this limit.
	if guided and rest_time>0.:
		var v := state.linear_velocity
		var tangent := Vector2(v.x,v.z).limit_length(4.95)
		state.linear_velocity = Vector3(tangent.x,v.y,tangent.y)
	prior = state.linear_velocity
	prior_spin = state.angular_velocity
