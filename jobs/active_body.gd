extends RefCounted
## Mass-weighted position constraints in player-relative, world-aligned axes.
## The networked CharacterBody moves the centre; joints retain independent
## momentum, floor contact and spring motors toward the animated skeleton.
const IDS := [0,3,5,8,9,10,12,13,14,19,20,21,23,24,25]
const MASS := [4.0,5.0,3.7,1.3,0.8,0.58,1.8,1.2,0.9,1.3,0.8,0.58,1.8,1.2,0.9]
const RAD := [0.26,0.32,0.456,0.12,0.113,0.14,0.13,0.12,0.17,0.12,0.113,0.14,0.13,0.12,0.17]
const LINKS := [[0,1,0.386],[1,2,0.454],[0,2,0.824],
	[1,3,0.39],[3,4,0.226],[4,5,0.232],[0,6,0.17],[6,7,0.18],[7,8,0.18],
	[1,9,0.39],[9,10,0.226],[10,11,0.232],[0,12,0.17],[12,13,0.18],[13,14,0.18],
	[3,9,0.78],[6,12,0.34],[0,3,0.55],[0,9,0.55],[3,6,0.415],[9,12,0.415]]
var pos: Array[Vector3] = []
var vel: Array[Vector3] = []
var direction := Vector3.BACK
var last := 0.0
var strength := 0.0
var dragged := false

func solve(g,d,r,dt: float):
	var p: int = r.index
	var hit: float = g.hit[p]
	var tug: bool = g.pulling[1-p]
	var actor: Node3D = g.players[p]
	var offset := actor.global_position
	var root: Node3D = d.root
	var fall := hit>0.0
	if g.seat[p] or (not fall and not tug and strength<0.005):
		pos.clear()
		strength = 0
		last = 0
		dragged = false
		return
	var goals: Array[Vector3] = []
	for id in IDS:
		goals.append(root.to_global(r.local[id].origin)-offset)
	if pos.is_empty():
		pos.assign(goals)
		vel.resize(IDS.size())
		vel.fill(Vector3.ZERO)
	var gap: Vector3 = actor.position-g.players[1-p].position
	gap.y = 0
	if hit>last+0.08 or (tug and not dragged):
		direction = gap.normalized() if gap.length()>0.01 else actor.basis.z
		if tug or dragged:
			direction *= -1
		if fall:
			vel[2] += direction*5.7+Vector3.UP*1.45
			vel[1] += direction*2.6
			for k in [5,11,8,14]:
				vel[k] += Vector3.UP*(3.2 if k in [5,14] else 1.9)-direction*1.8
	last = hit
	dragged = tug
	var elapsed := clampf(dt,0.001,0.067)
	var steps := ceili(elapsed*120)
	var h := elapsed/steps
	var ground: float = minf(0.0,g.floor_at(actor.position)-actor.position.y)
	var loose := smoothstep(0.32,0.98,hit)
	var lift := smoothstep(0.25,0.66,hit)*(1.0-smoothstep(0.66,0.95,hit))
	var side := direction.cross(Vector3.UP)
	# Probe from the capsule to stop the falling body at walls. Keep the
	# contact plane fixed through the substeps so limbs slide along it.
	var plane := Plane()
	var space := actor.get_world_3d().direct_space_state
	var center := offset+Vector3.UP*0.48
	var contact := space.intersect_ray(PhysicsRayQueryParameters3D.create(center,center+direction*1.57,3))
	if contact and absf(contact.normal.y)<0.55:
		plane = Plane(contact.normal,contact.position-offset)
	var old: Array[Vector3] = []
	for step in steps:
		old.assign(pos)
		strength = move_toward(strength,1.0 if tug or hit>0.23 else 0.0,h*6)
		for j in IDS.size():
			var target := goals[j]
			var spring := 172.0
			if tug:
				var pull := -gap.normalized()*clampf(gap.length()*0.31,0.12,0.72)
				target += pull*clampf(target.y,0.0,1.0)
				if j==2:
					target += pull*0.54
			elif fall:
				var prone := direction*(goals[j].y-0.64)+side*goals[j].dot(side)
				prone.y = ground+RAD[j]
				target = target.lerp(prone,loose)
				spring = lerpf(210.0,23.0,loose)
				if j in [5,11,7,13]:
					target.y = lerpf(target.y,ground+RAD[j],lift)
					target += direction*lift*0.23
			var drive := (target-pos[j])*spring-vel[j]*sqrt(spring)*1.28
			vel[j] += (drive+Vector3.DOWN*(10.8*loose))*h
			pos[j] += vel[j]*h
		for pass_id in 5:
			for edge in LINKS:
				var a: int = edge[0]
				var b: int = edge[1]
				var line := pos[b]-pos[a]
				var diff := line*(1.0-float(edge[2])/maxf(line.length(),0.0001))
				var share: float = MASS[b]/(MASS[a]+MASS[b])
				pos[a] += diff*share*0.76
				pos[b] -= diff*(1-share)*0.76
			for j in IDS.size():
				pos[j].y = maxf(pos[j].y,ground+RAD[j])
				if plane.normal!=Vector3.ZERO:
					pos[j] += plane.normal*maxf(0,RAD[j]-plane.distance_to(pos[j]))
		for j in IDS.size():
			vel[j] = ((pos[j]-old[j])/h).limit_length(11)
			if pos[j].y<=ground+RAD[j]+0.001:
				vel[j] *= 0.72
	var q: Array[Vector3] = []
	for j in IDS.size():
		q.append(root.to_local(offset+goals[j].lerp(pos[j],strength)))
	var up := (q[1]-q[0]).normalized()
	var turn := Basis(Quaternion(Vector3.UP,up)) if up.length_squared()>0.99 else Basis.IDENTITY
	for j in 4:
		r.write(j,Transform3D(r.local[j].basis.slerp(turn,strength),q[0].lerp(q[1],j/3.0)))
	d.head.position = q[2]
	d.head.basis = turn.slerp(Basis.IDENTITY,0.21)*d.head.basis
	r.write(4,Transform3D(turn,q[1].lerp(q[2],0.34)))
	r.write(5,Transform3D(d.head.basis.orthonormalized(),q[2]))
	for k in 2:
		var start := 3+6*k
		var base := 6+11*k
		for j in 2:
			r.write(base+j,Transform3D(turn,q[1].lerp(q[start],0.32+0.26*j)))
		for j in [0,1,3,4]:
			r.span(IDS[start+j],q[start+j],q[start+j+1])
		var wrist := Transform3D(r.axis(q[start+2]-q[start+1]),q[start+2])
		r.write(base+4,wrist)
		r.write(base+5,wrist)
		var boot: Node3D = d.boots[k]
		boot.position = q[start+5]
		boot.basis = turn.slerp(boot.basis,1.0-loose*strength)
		r.write(base+8,boot.transform)
		r.write(base+9,boot.transform.translated_local(Vector3(0,-0.105,0.094)))
		r.write(base+10,r.local[5]*d.ears[k].transform)
