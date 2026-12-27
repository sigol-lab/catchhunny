extends RefCounted
## Crests on the real rural heightfield. The road frame supplies the launch
## tangent. While unloaded the tyres cannot steer, brake or boost the body.
const V = preload("res://jobs/vehicle_art.gd")
const GRAVITY := 9.81
# Filter isolated vertices of the 10 m triangle grid at cruising speed.
# At roughly 50 km/h a steep crest can unload both axles.
const MIN_SPEED := 14.
const LOOK_AHEAD := .265
const TRAVEL := .13

static func allow(r) -> bool:
	return r.site.code=="village" and not r.dynamics.engaged() and not r.pinned and not r.operating and not r.attached and not r.blade_down and not r.controls_cab.raised and not r.controls_cab.locked() and r.snare<0 and r.pusher<0 and r.dynamics.lockout<=0. and r.kind not in [V.BOAT,V.TROLLEY,V.TRACTOR] and not (r.tool and r.tool.raised())

static func launch(r,old: Vector3,v: Vector3,ground: Transform3D,dt: float) -> bool:
	# Free rolling over a crest requires both downward curvature and enough
	# future clearance for the suspension to extend. No work on level roads.
	if old.y<.18 or dt<=0.: return false
	# Short removable ramps have a sharp end even at walking speeds.
	# Only a real drop can launch a slow car. The slope solver still
	# rejects gentle rises, grades and stationary cars.
	var lip := old.y-ground.origin.y>.45 and v.length_squared()>.36
	if (absf(r.speed)<MIN_SPEED and not lip) or not allow(r): return false
	if v.y-(ground.origin.y-old.y)/dt<GRAVITY*dt*1.07: return false
	var horizontal := Vector3(v.x,0,v.z)
	var speed := horizontal.length()
	if speed<MIN_SPEED and not lip: return false
	var span := clampf(r.spec[1]*.342,.68,2.71)
	var rear := old-horizontal*(span/speed)
	var rise: float = (old.y-r.site.game.floor_at(rear))/span
	var up := clampf(rise,-.42,.42)*speed
	if lip: up = maxf(0.,v.y)
	var ahead := old+horizontal*LOOK_AHEAD
	var predicted := old.y+LOOK_AHEAD*(up-.5*GRAVITY*LOOK_AHEAD)
	if not lip and (predicted-r.site.game.floor_at(ahead)<TRAVEL or up<(ground.origin.y-old.y)/dt): return false
	var d = r.dynamics
	d.mode = d.FLIGHT
	d.first_flight = true
	d.pitch = r.rotation.x
	d.heading = r.rotation.y
	d.lean = r.rotation.z
	d.kick = Vector3.ZERO
	d.loose_velocity = Vector3(v.x,up-dt*GRAVITY,v.z)
	r.position.y = maxf(ground.origin.y,old.y+dt*(up-.5*GRAVITY*dt))
	r.speed = -horizontal.dot(Vector3.BACK.rotated(Vector3.UP,d.heading))
	return true

static func land(r,ground: Transform3D):
	var d = r.dynamics
	var incoming: Vector3 = d.loose_velocity
	var normal := ground.basis.y
	var impact := maxf(0.,-normal.dot(incoming))
	var rolling := incoming.slide(normal)
	var loss := clampf(impact*.012,.0,.22)
	d.settle(r,ground)
	d.kick = Vector3.ZERO
	d.lockout = .14
	r.speed = clampf(-rolling.dot(ground.basis.z)*(1.-loss),-36.,36.)
	r.lateral = clampf(rolling.dot(ground.basis.x)*.63,-4.,4.)
	r.surge = -signf(r.speed)*minf(impact*1.8,18.)
	r.bounce = clampf(impact*.026,.032,.245)
	if impact>6.: r.controls_cab.impact(impact)
	r.body_response(1./60.)

static func advance(r,dt: float):
	var d = r.dynamics
	if d.first_flight:
		d.first_flight = false
		return
	var v: Vector3 = d.loose_velocity
	var delta := v*dt-Vector3.UP*(.5*GRAVITY*dt*dt)
	v.y = maxf(v.y-GRAVITY*dt,-29.)
	var ground: Transform3D = d.ground_pose(r,r.position+delta,d.heading)
	var contact: bool = r.position.y+delta.y<=ground.origin.y+.004 and v.dot(ground.basis.y)<=.025
	if contact: delta.y = ground.origin.y-r.position.y
	var bump: KinematicCollision3D = r.move_and_collide(delta)
	if bump:
		# Sweep through actual bridge furniture, trees, sides and ceilings.
		var normal := bump.get_normal()
		var closing := maxf(0.,-v.dot(normal))
		if closing>0.:
			var other = bump.get_collider()
			if other is V and other.dynamics.mode==d.ROAD and normal.y<.55:
				var impulse: float = closing*d.mass(r)/(d.mass(r)+other.dynamics.mass(other))
				var shove := Vector3(-normal.x,0.,-normal.z)*impulse
				if not other.dynamics.tip(other,shove,bump.get_position(),impulse*.37):
					other.dynamics.kick = (other.dynamics.kick+shove).limit_length(14.)
					other.controls_cab.impact(impulse)
					other.bounce = maxf(other.bounce,minf(.21,impulse*.016))
			if closing>5.2 and absf(normal.y)<.58:
				if r.glass.size()>=4 or r.pickup: r.broken = r.controls_cab.pane(r.broken,4 if r.speed>=0 else 8)
				r.bounce = .18
			v = v.slide(normal)
			r.controls_cab.impact(closing)
		ground = d.ground_pose(r,r.position,d.heading)
		contact = r.position.y<=ground.origin.y+.005 and v.dot(ground.basis.y)<=.025
		if normal.y>.65 and not contact and absf(v.x)+absf(v.z)<.55:
			v += -r.basis.z*1.6
	d.loose_velocity = v
	if contact:
		land(r,ground)
		return
	var speed := Vector2(v.x,v.z).length()
	var forward := Vector3.FORWARD.rotated(Vector3.UP,d.heading)
	r.speed = v.dot(forward)
	r.wheel_input = move_toward(r.wheel_input,0.,dt*3.)
	# As the front axle reaches the ground, let the rear suspension follow
	# the landing plane. Avoid snapping the passenger's pitch on touchdown.
	var closing := -v.dot(ground.basis.y)
	if closing>0. and r.position.y-ground.origin.y<closing*.21+.08:
		var slope: Vector3 = ground.basis.get_euler()
		d.pitch = move_toward(d.pitch,slope.x,dt*2.82)
		d.lean = move_toward(d.lean,slope.z,dt*2.28)
	else:
		d.pitch = move_toward(d.pitch,clampf(atan2(v.y*signf(r.speed),maxf(3.,speed)),-.46,.46),dt*.63)
		d.lean = move_toward(d.lean,0.,dt*.45)
	var turn := Basis.from_euler(Vector3(d.pitch,d.heading,d.lean))
	if not r.test_move(Transform3D(turn,r.global_position),Vector3.ZERO,null,.001,true):
		r.basis = turn
	r.surge = 0.
	r.bounce = maxf(0.,r.bounce-dt*.81)
	r.body_response(dt)

# The 8-word public car and the 14-word personal car both retain their
# size. A free-flight record has no carrier, leaving four marker bits for
# lateral drift. Heading and vertical velocity share 24 exact float32 bits.
static func pack(r,f: PackedFloat32Array,k: int,crew: int):
	var d = r.dynamics
	var velocity: Vector3 = d.loose_velocity
	var axis := Vector3.BACK.rotated(Vector3.UP,d.heading)
	var along := clampi(roundi(-velocity.dot(axis)*3.15),-127,127)+128
	var side := clampi(roundi(velocity.dot(Vector3(axis.z,0,-axis.x))*2.),-8,7)+8
	var vertical := clampi(roundi(velocity.y*64.),-2048,2047)+2048
	var turn := roundi(d.heading*4096./TAU)&4095
	var pitch := clampi(roundi(r.rotation.x*200.),-128,127)+128
	var roll := clampi(roundi(r.rotation.z*200.),-128,127)+128
	f[k+2] = (turn|(vertical<<12))/32.
	f[k+3] = (along|(pitch<<8)|(roll<<16))/32.
	f[k+4] = r.position.y
	f[k+6] = -float(crew+(side<<12)+(d.FLIGHT<<16)+1)

static func unpack(r,f: PackedFloat32Array,k: int,marker: int) -> Transform3D:
	var d = r.dynamics
	var path := roundi(f[k+2]*32.)
	var pose := roundi(f[k+3]*32.)
	d.mode = d.FLIGHT
	d.owner_id = -1
	d.pending_bind = false
	d.first_flight = false
	d.heading = wrapf((path&4095)*TAU/4096.,-PI,PI)
	d.pitch = ((pose>>8&255)-128)/200.
	d.lean = ((pose>>16&255)-128)/200.
	var along := ((pose&255)-128)/3.15
	var side := (((marker>>12)&15)-8)*.5
	var vertical := ((path>>12)-2048)/64.
	d.loose_velocity = Basis(Vector3.UP,d.heading)*Vector3(side,vertical,-along)
	var basis := Basis.from_euler(Vector3(d.pitch,d.heading,d.lean))
	return Transform3D(basis,Vector3(f[k],f[k+4],f[k+1]))
