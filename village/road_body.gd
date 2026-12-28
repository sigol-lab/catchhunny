extends CharacterBody3D
## A road user has a physical body independent of its distance-culled art.
## All positions are relative to the permanent street. Only the host drives.
const Space = preload("res://jobs/space.gd")
const SOFT := 128
const SOLIDS := 1|2|4|8|16|32|SOFT
enum { CAR, WALKER, PET, RESIDENT }
var kind := CAR
var drift := Vector2.ZERO
var offset := Vector2.ZERO
var lean := Vector2.ZERO
var brake := 0.
var recovery := 0.
var active := false
var backing := 0.
var retry := 0.

func setup(parent: Node3D,role: int,size: float,height:=1.56):
	kind = role
	collision_layer = 0
	collision_mask = 0
	parent.add_child(self)
	var collider := CollisionShape3D.new()
	if kind==CAR:
		# Keep the bumper low enough to meet a case, clear of curbs and
		# undulations in the gravel. The windshield is narrower than the body.
		var box := BoxShape3D.new()
		box.size = Vector3(1.824,.836,2.*size-.092)
		collider.position.y = .592
		collider.shape = box
		var roof := CollisionShape3D.new()
		var glass := BoxShape3D.new()
		glass.size = Vector3(1.56,height-1.,size*1.17)
		roof.position = Vector3(0,.50+height*.5,-.122)
		roof.shape = glass
		add_child(roof)
	else:
		var capsule := CapsuleShape3D.new()
		capsule.radius = (.32 if kind==PET else .437)*size
		capsule.height = (.802 if kind==PET else 1.822)*size
		collider.position.y = .082+capsule.height*.5
		collider.shape = capsule
	add_child(collider)

func put(pose: Transform3D):
	velocity = Vector3.ZERO
	transform = pose
	if not active:
		collision_layer = 2 if kind==CAR else SOFT
		collision_mask = SOLIDS
		active = true
	Space.place_vehicle(self)

func retire():
	if active:
		active = false
		collision_layer = 0
		collision_mask = 0
		drift = Vector2.ZERO
		offset = Vector2.ZERO
		lean = Vector2.ZERO
		brake = 0.
		recovery = 0.
		backing = 0.
		retry = 0.

# Transfer only the incoming component. A grazing wing mirror is different
# from a head-on impact. The limits keep a nudge from becoming a launch.
func push(normal: Vector3,speed: float,vehicle: bool):
	var away := Vector2(normal.x,normal.z).normalized()
	if not active or speed<.12 or away.is_zero_approx():
		return
	if kind==CAR:
		if not vehicle:
			return
		# A following car touching our rear bumper must not reset the
		# brake on every tick. Keep trying to clear the lane ahead.
		var along := normal.dot(global_basis.z)
		# A cart holding the throttle against a door repeatedly makes tiny
		# sideways contacts. Let the through lane clear after the first jolt.
		if absf(along)<.42 and speed<1.05: return
		if along<.37:
			brake = maxf(brake,.28+minf(speed*.041,.56))
		if recovery>0.: return
		drift = (drift+away*speed*.32).limit_length(3.72)
	else:
		if recovery>0.: return
		var gain := (.94 if kind==PET else .69) if vehicle else (.72 if kind==PET else .44)
		drift = (drift+away*maxf(speed*gain,.93 if vehicle else .36)).limit_length(5.74)
	recovery = .105
	lean = away*minf(1.,speed/(7.4 if vehicle else 5.4))

# Player-controlled chassis sweep against traffic and soft bodies on the
# same tick. Return true for a soft contact (brake without glass damage).
func closing_speed(hit: KinematicCollision3D,motion: Vector3) -> float:
	return maxf(0.,(velocity-motion).dot(hit.get_normal()))

func follow_speed(motion: Vector3) -> float:
	return clampf(velocity.dot(motion.normalized()),0.,motion.length())*.94

func driven_into(hit: KinematicCollision3D,motion: Vector3,source: Vector3) -> bool:
	var normal := -hit.get_normal()
	var speed := closing_speed(hit,motion)
	push(normal,speed,true)
	# A sliding corner can have almost zero *relative* speed because it
	# already pushes this body. Use the driver's inward motion for intent.
	if kind==CAR and retry<=0. and motion.dot(normal)>.004:
		var along := normal.dot(global_basis.z)
		var ahead := (source-global_position).dot(global_basis.z)
		var across := absf(along)<.42
		# At a T-bone the contact normal alone cannot distinguish a hit
		# near the front door from one beside the tail. Finish crossing if
		# already ahead. Otherwise give the side road room, one swept step
		# at a time. The controller aborts if anyone is behind.
		if (ahead>0. if across else along<-.21):
			# A long bonnet turning across the lane needs space for the
			# front overhang before the driver can turn the wheels again.
			var reach := absf((hit.get_position()-source).dot(global_basis.z))
			backing = clampf(4.05+reach-ahead,2.0,5.15) if across else 2.95
			retry = 3.45
			brake = maxf(brake,.52)
	if kind!=CAR and speed>.08:
		var side := Vector2(motion.x,motion.z).normalized().orthogonal()
		var delta := global_position-hit.get_position()
		var signum := -1. if side.dot(Vector2(delta.x,delta.z))<0 else 1.
		drift = (drift+side*signum*clampf(speed*.51,.82,2.78)).limit_length(6.)
	return kind!=CAR

func decay(dt: float):
	retry = maxf(0.,retry-dt)
	recovery = maxf(0.,recovery-dt)
	brake = maxf(0, brake-dt)
	if drift!=Vector2.ZERO: drift *= exp(-4.74*dt)
	if lean!=Vector2.ZERO: lean *= exp(-4.25*dt)

func slide_to(pose: Transform3D) -> KinematicCollision3D:
	var motion := pose.origin-position
	if basis!=pose.basis: basis = pose.basis
	var hit := move_and_collide(motion,false,.002,true,3)
	if hit:
		var normal := hit.get_normal()
		normal.y = 0.
		if not normal.is_zero_approx():
			normal = normal.normalized()
			var incoming := Vector3(drift.x,0,drift.y)
			if incoming.dot(normal)<0:
				incoming = incoming.slide(normal)
				drift = Vector2(incoming.x,incoming.z)
			var remain := hit.get_remainder().slide(normal)
			if not remain.is_zero_approx():
				move_and_collide(remain,false,.002)
	# The road height is analytical. Capsule recovery at a low wall must
	# never let a passer-by climb a vehicle or sink through the ground.
	if position.y!=pose.origin.y: position.y = pose.origin.y
	return hit
