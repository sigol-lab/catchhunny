extends "res://tests/rig_dynamics.gd"
# Exercise both parking and network record widths including a nonzero
# index, signed velocity extrema, every spin code, and the older tag.
func records(car: Rig,copy: Rig,compact: bool):
	var d = car.dynamics
	var other = copy.dynamics
	var width := 8 if compact else Rig.SIZE
	d.mode = D.AIR
	for n in 363:
		var t := float(n)/362.
		car.pilot = n%2
		car.rider = 1-car.pilot
		car.position = Vector3(113.25,243.*(2.*t-1.),-61.25)
		d.heading = wrapf(n*.313,-PI,PI)
		d.lean = wrapf(n*.791,-PI,PI)
		if n<4: d.lean = [PI,-PI,PI-.0001,-PI+.0001][n]
		d.pitch = .34*sin(n*.119)
		d.spin = (n%121-60)*.1
		d.loose_velocity = Vector3(sin(n*.47),cos(n*.059),cos(n*.27)).normalized()*22.
		if n<6: d.loose_velocity = [Vector3.LEFT,Vector3.RIGHT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD][n]*22.
		car.basis = Basis.from_euler(Vector3(d.pitch,d.heading,d.lean))
		var f := PackedFloat32Array([9.,10.])
		car.pack(f,compact)
		check(f.size()==2+width and f[0]==9. and f[1]==10.,"record boundaries")
		for word in f: check(is_finite(word) and absf(word)<1000000.,"finite save")
		copy.unpack(f,2,true,compact)
		check(other.mode==D.AIR and car.pilot==copy.pilot and car.rider==copy.rider,"both seats in motion")
		if n<4: check(signf(d.lean)==signf(other.lean),"roll direction preserved at PI")
		check(absf(d.spin-other.spin)<.001 and other.loose_velocity.distance_to(d.loose_velocity)<.564,"spin and velocity")
		check(car.position.distance_to(copy.position)<.0011 and car.quaternion.angle_to(copy.quaternion)<.003,"pose precision")
		# RC15 records had angles and altitude, without momentum.
		if n%20==0:
			var crew := car.pilot+1+3*(car.rider+1)
			f[8] = -float(crew+(D.AIR<<16)+1)
			f[4] = d.heading
			f[6] = car.position.y
			copy.unpack(f,2,true,compact)
			check(other.mode==D.AIR and other.spin==0. and other.loose_velocity==Vector3.ZERO,"no stale motion from prior pose")
			check(car.position.distance_to(copy.position)<.001 and car.quaternion.angle_to(copy.quaternion)<.003 and car.rider==copy.rider,"legacy pose and crew")
		if errors: return

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	await stage_site(g.Job.TEST_YARD)
	for compact in [true,false]: records(yard.rigs[Rig.PICKUP],peer.site.rigs[Rig.PICKUP],compact)
	if not errors: print("PASS 726 rotating records, both signed extrema, 38 legacy compact and full poses")
	quit(int(errors>0))
