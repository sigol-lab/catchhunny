extends "res://jobs/outdoor.gd"
## A 30 m timber bridge. Ten 3 m spans share eleven nodes, with two
## fixed ends. Loads push on the nodes on either side of their contact.
## Tilt, collision and the four-wheel driving surface use the same points.
const RISE := 3.43
const HALF := 3.74
const CELLS := 10
const ALL := (1<<CELLS)-1
const STEP := 3.
const X := 11.52
const SIDE := [-X,X]
const HUE := ["c7854b","c79765","d19e6c","deab69"]
var deflect := PackedFloat32Array()
var velocity := PackedFloat32Array()
var stress := PackedFloat32Array()
var mass_now := PackedFloat32Array()
var boards := []
var slings := []
var main_lines := []
var pilot_lights := []
var checked := 0
var sag_max := 0.
var rope_count := 0
var rest_at := -1
var in_contact := false
var last_color := -1
var ballast := -1.
var travel := 1.
var bogie: Node3D
var valid_surface := 0
var dirty_surface := true

func source(j: int) -> Vector3:
	if j<CELLS: return at(SIDE[j%2],45.14+6.75*(j/2))
	if j<13: return at(0 if j==12 else SIDE[j%2],-52.75)
	return at(SIDE[j%2],-69.26)

func goal(j: int) -> Vector3:
	if j<CELLS: return at(SIDE[j%2],-32.75+5.82*(j/2))
	if j<13: return at(0. if j==12 else SIDE[j%2]*.69,37.21)
	return at(SIDE[j%2],17.58)

func joint_z(k: int) -> float:
	return -15.+k*STEP

func cable(k: int,x: float) -> Vector3:
	return at(x,joint_z(k),RISE+5.76-3.82*sin(k*.1*PI))

func setup():
	await foundation("88aa75","meadow")
	if discarded: return
	controls = "좌클릭  옮기기    R  바로 세우기"
	placard(at(5.8,75.89),"두물머리   ·   현수교",SEA,5.28)
	pad(at(0,0),34.24,24.62,"64a8bb","8bc7cc")
	pad(at(-11.53,0),9.92,27.421,"d9ac6f",OAT)
	pad(at(11.53,0),9.92,27.421,"d9ac6f",OAT)
	for side in [-1.,1.]:
		for k in 15:
			post(land,at(side*16.354,(k-7)*1.883,.303),.162,.649,OAK)
			post(land,at(side*16.354,(k-7)*1.883,.647),.19,.112,SEA)
		flight(at(0,31.5*side),at(0,15.*side,RISE),HALF*2.,PLANK)
		for x in [-HALF,HALF]:
			var q := at(x,15.*side)
			block(q+Vector3.UP*4.61,Vector3(.441,9.214,.552),OAK,.093)
			for h in [1.042,3.55,7.81,9.15]:
				box(land,q+Vector3.UP*h,Vector3(.513,.213,.628),GOLD)
			var wire := cord(land,INK,.105)
			stretch(wire,q+Vector3.UP*(RISE+5.76),at(x*1.27,28.37*side,.326))
			for m in 6:
				var pos := at(x,side*(16.+m*2.739),RISE*(15.5-m*2.739)/16.5)
				post(land,pos+Vector3.UP*.483,.093,.972,PLANK)
				post(land,pos+Vector3.UP*.983,.127,.114,GOLD)
		box(land,at(0,15.*side,RISE+5.52),Vector3(7.742,.36,.49),OAK)
		for m in 7:
			var z := m*6.361+31.832
			game.tree(at(16.81*side,-z),land)
			game.tree(at(-16.81*side,z),land)
	for storage in [deflect,velocity,stress,mass_now]: storage.resize(CELLS+1)
	grade_profile.append(Vector2(-31.5,0.))
	for j in CELLS+1:
		grade_profile.append(Vector2(joint_z(j),RISE))
		if j<CELLS: plank_unit(j)
	grade_profile.append(Vector2(31.5,0.))
	grade_width = HALF
	for d in [-1.,1.]:
		var side0 := group()
		for k in CELLS:
			var wire := cord(side0,INK,.126)
			stretch(wire,cable(k,d*HALF),cable(k+1,d*HALF))
		main_lines.append(side0)
	# Ballast on one of the fixed test bogies can also prove the deck.
	for side in [-1.,1.]: switch_pad(at(side*5.53,side*33.05),"시험 수레",GOLD)
	bogie = group()
	bogie.hide()
	box(bogie,at(0,0,.783),Vector3(2.21,.818,1.81),SEA,.191)
	for x in [-.894,.894]:
		for z in [-.653,.653]:
			post(bogie,at(x,z,.353),.354,.29,INK).rotation.z = PI*.5
	for i in 4:
		box(bogie,at(0,0,1.22+.198*i),Vector3(1.78,.201,1.531),"5a6876")
	for j in COUNT:
		var kind := 0 if j<CELLS else 1 if j<13 else 2
		var label: String = ["접이식 상판","와이어 릴","시험 무게추"][kind]
		var color: String = [OAK,SEA,RED][kind]
		var sz: Vector3 = [Vector3(2.962,.713,1.772),Vector3(1.931,1.672,1.653),Vector3(1.715,1.361,1.348)][kind]
		item(source(j),sz,[56.5,49.3,57.1][kind],"",label,RACK)
		var n: Node3D = skin[j]
		if kind==0:
			for h in 4:
				var y := -.267+.176*h
				box(n,at(0,0,y),Vector3(2.962,.164,1.772),HUE[h],.046)
			for side in [-1.,1.]: box(n,at(side*.963,0,0),Vector3(.131,.741,1.817),INK)
		elif kind==1:
			post(n,Vector3.ZERO,.677,1.752,INK).rotation.z = PI*.5
			for k in 11:
				post(n,at((k-5)*.135,0.),.691,.1,"5a6876").rotation.z = PI*.5
			for side in [-1.,1.]:
				post(n,at(side*.825,0.),.841,.187,SEA).rotation.z = PI*.5
				post(n,at(side*.918,0.),.246,.093,GOLD).rotation.z = PI*.5
		else:
			box(n,Vector3.ZERO,sz,"6d7278",.142)
			box(n,Vector3.ZERO,sz*Vector3(1.012,.18,1.018),RED)
		game.batch_props(n)
		station(goal(j),kind,label,color,1.89,4.38 if kind==0 else 3.97,3.052)
	progress(0,COUNT+CELLS)

func plank_unit(i: int):
	var board := AnimatableBody3D.new()
	add_child(board)
	board.name = "Span%02d"%i
	board.sync_to_physics = false
	board.collision_mask = 0
	board.collision_layer = 0
	board.hide()
	boards.append(board)
	game.solid(board,Vector3.DOWN*.145,Vector3(HALF*2.,.29,3.056))
	for j in 6:
		box(board,at(0,(j-2.5)*.499,-.151),Vector3(7.412,.292,.479),HUE[(i+j)%4],.042)
	for sign0 in [-1.,1.]:
		var x: float = HALF*sign0
		box(board,at(.959*x,0,.089),Vector3(.104,.178,2.991),INK)
		post(board,at(x,0,.56),.088,1.122,OAK)
		box(board,at(x,0,1.09),Vector3(.123,.124,3.05),OAT)
		var wire := cord(self,INK,.062)
		slings.append(wire)
	var light = box(board,at(3.292,0,.029),Vector3(.24,.037,2.053),GOLD)
	pilot_lights.append(light)
	game.batch_props(board)

func ready_for_test() -> bool:
	return valid_surface==ALL and rope_count==3

func deck_height(pos: Vector3) -> float:
	if absf(pos.z)<15. and not valid_surface&(1<<clampi(floori((pos.z+15.)/STEP),0,9)): return 0.
	return super.deck_height(pos)

func over_grade(t: Transform3D,span0: float) -> Transform3D:
	var pose := super.over_grade(t,span0)
	if absf(t.origin.x)>HALF or absf(t.origin.z)>31.5+span0+1.15: return pose
	# The axle chord cuts inside a convex crest and sagging planks may
	# rise again while a wheel is still travelling. Sample the swept sill,
	# not just the axles, before classifying a chassis hit as an accident.
	var reach := maxf(.7,absf(pose.basis.z.z)*(span0+.41)+absf(pose.basis.x.z)*.97)
	var y := pose.origin.y
	var slope := -pose.basis.y.z/maxf(.7,pose.basis.y.y)
	for i in 7:
		var z := reach*(i-3)/3.
		var q := pose.origin+Vector3.BACK*z
		var ground_y := deck_height(q)
		if ground_y>.001:
			y = maxf(y,ground_y-slope*z+minf(.112,.051+ground_y*.51))
	pose.origin.y = y
	return pose

func mounted():
	valid_surface = 0
	rope_count = total_in(1)
	for i in CELLS:
		var yes: bool = occupant[i]>=0
		if yes: valid_surface |= 1<<i
		var body: AnimatableBody3D = boards[i]
		body.visible = yes
		body.collision_layer = 1 if yes else 0
		for k in 2: slings[i*2+k].visible = yes and rope_count>k
	for i in CELLS: skin[i].visible = seats[i]<0
	for k in 2: main_lines[k].visible = k<rope_count
	rest_at = placements
	dirty_surface = true

func pressure(q: Vector3,kg: float,visitor: int):
	if absf(q.x)>HALF or absf(q.z)>=14.99: return
	var distance_to := (q.z+15.)/STEP
	var i := clampi(floori(distance_to),0,9)
	if not (valid_surface&(1<<i)): return
	var total_height := lerpf(deflect[i],deflect[i+1],distance_to-i)+RISE
	if q.y<total_height-.46 or q.y>total_height+.62: return
	mass_now[i] += kg*(1.+i-distance_to)
	mass_now[i+1] += kg*(distance_to-i)
	in_contact = true
	if kg>15. and ready_for_test() and not (checked&(1<<i)):
		checked |= 1<<i
		latch(visitor)

func weigh_fleet(fleet: Array):
	for r in fleet:
		if not r.available or not r.visible or not r.collision_layer: continue
		var q: Vector3 = r.position if r.get_parent()==self else to_local(r.global_position)
		var kg := clampf(r.dynamics.KG[r.kind]+r.dynamics.load_kg,25.,3110.)
		var rear: Vector3 = r.basis.z*r.spec[1]*.311
		pressure(q-rear,kg*.42,maxi(0,r.pilot))
		pressure(q+rear,kg*.58,maxi(0,r.pilot))

func run_loads(dt: float):
	mass_now.fill(0.)
	in_contact = false
	for p in 2:
		if not game.seat[p]: pressure(here(p),71.,p)
	for j in COUNT:
		if state[j]==LOOSE and not hand.has(j):
			pressure(goods[j].position-Vector3.UP*dims[j].y*.5,goods[j].mass,last_owner.get(j,last_actor))
	weigh_fleet(rigs)
	if game.parked_town: weigh_fleet(game.parked_town.rigs)
	if not ready_for_test() or checked==ALL and ballast<0.: return
	if ballast<0.:
		for k in 2:
			var side := 2*k-1.
			if pressed_on(at(5.53*side,33.05*side)):
				travel = -side
				ballast = 0.
				break
	else:
		ballast += dt*2.63
		var z := travel*(ballast-15.53)
		for dz in [-.65,.65]:
			var q := at(0,z+dz)
			q.y = deck_height(q)
			pressure(q,434.,last_actor)
		if ballast>31.1: ballast = -1.

func flex(dt: float):
	# Kg enter once per contact. Stiffness is reduced until the third
	# tension line arrives. Fixed substeps bound the response on slow hosts.
	var k0 := 22.+rope_count*8.5
	var stiffness := 76.+rope_count*44.
	var n := clampi(ceili(dt*120.),1,12)
	var h := minf(.009,dt/n)
	var awake := false
	for j in n:
		for i in range(1,CELLS):
			var bend := stiffness*(deflect[i+1]+deflect[i-1]-deflect[i]*2.)
			var load0 := 2.36+minf(mass_now[i],3020.)*.049
			stress[i] = bend-k0*deflect[i]-velocity[i]*4.663-load0
		for i in range(1,CELLS):
			var v := clampf(velocity[i]+stress[i]*h,-3.46,3.46)
			var y := clampf(deflect[i]+v*h,-.874,.235)
			if y<=-.874 or y>=.235: v *= .06
			deflect[i] = y
			sag_max = maxf(sag_max,-y)
			velocity[i] = v
			awake = awake or absf(v)>.00074
	dirty_surface = awake or in_contact
	surface()

func surface():
	for k in CELLS+1:
		grade_profile[k+1].y = RISE+deflect[k]
	for i in CELLS:
		if occupant[i]<0: continue
		var a := at(0,joint_z(i),RISE+deflect[i])
		var b := at(0,joint_z(i+1),RISE+deflect[i+1])
		var pose := Transform3D(Basis(Vector3.RIGHT,-atan2(b.y-a.y,STEP)),(a+b)*.5)
		var board: AnimatableBody3D = boards[i]
		board.transform = pose
		for k in 2:
			if k>=rope_count: break
			var x := HALF*(k*2.-1.)
			stretch(slings[2*i+k],pose*at(x,0,.22),cable(i,x).lerp(cable(i+1,x),.5))

func tick(dt: float):
	var paid: bool = game.finished
	super.tick(dt)
	if paid:
		# Keep the bridge live for the return journey after settlement.
		run_loads(dt)
		if dirty_surface or in_contact: flex(dt)

func step(dt: float):
	settle(dt)
	if rest_at!=placements: mounted()
	if not valid_surface:
		progress(placements,COUNT+CELLS)
		return
	run_loads(dt)
	if dirty_surface or in_contact: flex(dt)
	recount()

func recount():
	var n := 0
	for i in CELLS: n += (checked>>i)&1
	progress(placements+n,COUNT+CELLS)

func tally(_p: int) -> String:
	if ready_for_test(): return "도크 %d/%d   ·   하중 검사 %d/10"%[carried(),needed(),completed-carried()]
	return "상판 %d/%d   ·   밧줄 %d/3   ·   무게추 %d/2"%[total_in(0)-supplied_in(0),10-supplied_in(0),rope_count,total_in(2)]

func refresh():
	super.refresh()
	if boards.size()!=CELLS or occupant.size()!=COUNT: return
	if rest_at!=placements: mounted()
	if game.guest_view: surface()
	bogie.visible = ballast>=0.
	if ballast>=0.:
		var z := travel*(ballast-15.53)
		bogie.position = at(0.,z,deck_height(at(0.,z)))
	display_switches(3 if ready_for_test() else 0)
	if last_color!=checked:
		last_color = checked
		for i in CELLS: pilot_lights[i].material_override = game.lens("6ddda1" if checked&(1<<i) else "ffbe42",1.126)

func pack_extra(f: PackedFloat32Array):
	super.pack_extra(f)
	f.append_array([checked,ballast,travel,sag_max])
	f.append_array(deflect)
	f.append_array(velocity)

func restore_extra(f: PackedFloat32Array,k: int):
	super.restore_extra(f,k)
	k += 4
	checked = int(f[k])&ALL
	ballast = clampf(f[k+1],-1.,31.11)
	travel = signf(f[k+2])
	sag_max = clampf(f[k+3],0.,.88)
	deflect = f.slice(k+4,k+15)
	velocity = f.slice(k+15,k+26)
	for j in CELLS+1:
		deflect[j] = clampf(deflect[j],-.875,.236)
		velocity[j] = clampf(velocity[j],-3.46,3.46)
	mounted()
	surface()
	recount()
