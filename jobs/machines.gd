extends "res://jobs/field.gd"
## Twelve independent machines and physical test materials. An unscored
## playground, so nobody is paid for resetting a demonstration.
var strips := []
var litter := []
var plugs := []
var drains := []
var pit: MeshInstance3D
var concrete: MeshInstance3D
const Firelight = preload("res://jobs/firelight.gd")
var fire: Firelight
var pump_truck: Rig
var water := 0.0
var pouring := 0.0
var stake := Vector3.ZERO
var target := Vector3.ZERO
var hose_target := Vector3.ZERO
var lamp_bits := 0
var dirt := 0
var holes := 0
var rolled := 0

func setup():
	await build_land(49,35,"a7977f","town")
	if discarded: return
	controls = "E 탑승    F 조작    Q 장치    G 보조    N 지도"
	for j in 12:
		if slice_until and await build_pause(): return
		var x := (j%6-2.5)*15
		var z := -18 if j<6 else 18
		var angle := PI if j in [2,5,9,10,11] else 0.0
		if slice_until and await stage_model(Rig.LADDER+j): return
		var r := spawn(Rig.LADDER+j,at(x,z),angle)
		pins.append([r.position,r.NAMES[r.kind],r.tone])
		pad(r.position,7.28,9.418,"9b9e93")
		for i in range(-3,4):
			box(land,at(x+i*1.14,z+signf(z)*5.693,0.018),Vector3(0.491,0.025,0.84),GOLD).rotation.y = 0.628
		marker(at(x+4.982,z*0.79),r.NAMES[r.kind],r.tone)
		var p := at(x,z*0.403)
		match r.kind:
			Rig.LADDER,Rig.SKYLIFT:
				var h := 6.42 if j==0 else 5.237
				var az := -12.879 if j==0 else -16.637
				var center := at(x+1.821,az,h)
				post(land,center-Vector3.UP*h*0.5,0.13,h,IRON)
				orb(land,center,Vector3.ONE*0.816,INK)
				plugs.append(orb(self,center+at(-0.219,0.113,0.181),Vector3.ONE*0.667,RED))
			Rig.LOADER:
				var n := item(at(x,-13.719),Vector3(1.657,0.73,0.914),54,"","",RACK)
				for k in 7:
					orb(skin[n],at(0.486*cos(k),0.272*sin(k),0.15*sin(k*3.733)),Vector3(0.777,0.744,0.627),IRON if k%2 else "84837f")
			Rig.TIPPER:
				var n := item(at(x,-14),Vector3(1.535,0.875,1.144),40,GOLD,"",RACK)
				mount_item(r,n,2)
			Rig.MIXER:
				target = r.tool.liquid_point(r.tool.range_time())
				target.y = 0.057
				pad(target-Vector3.UP*0.046,3.1,2.72,"8b6e58")
				concrete = box(self,target,Vector3(2.96,0.288,2.558),"a5a9a1")
			Rig.FIRE:
				hose_target = r.tool.liquid_point(r.tool.range_time())
				hose_target.y = 0.04
				pump_truck = r
				post(land,hose_target,1.165,0.173,IRON)
				fire = Firelight.new()
				fire.ignite(self,hose_target+Vector3.UP*.102,1.94,1.982,3.61)
				fire.illuminate(4.17,1.55)
			Rig.SWEEPER:
				for k in 8:
					litter.append(box(self,at(x+0.704*cos(k*2.187),14.098-k*1.095,0.124),Vector3(0.46,0.238,0.397),PALETTE[k%6]))
			Rig.ROLLER:
				for k in 8:
					strips.append(box(self,at(x,14.27-k*1.073,0.057),Vector3(2.727,0.231,0.954),"ab7449"))
			Rig.DOZER:
				item(at(x,14.433),Vector3(1.67,0.916,0.872),52,SKY,"",RACK)
				pad(p,4.95,3.35,"baa17c")
			Rig.LOGGER:
				var n := item(at(x,14.296),Vector3(2.236,0.913,0.784),59,"","",RACK)
				for k in 3:
					var pt := at(0,-0.187 if k==0 else 0.187 if k==1 else 0.0,-0.166 if k<2 else 0.194)
					post(skin[n],pt,0.215,2.288,PLANK).rotation.z = PI/2
					for s in [-1,1]:
						post(skin[n],pt+Vector3.RIGHT*s*1.15,0.153,0.032,OAT).rotation.z = PI/2
			Rig.AUGER:
				stake = r.tool.tip_position()
				stake.y = 0.057
				pad(stake-Vector3.UP*0.046,2.58,2.58,"b48b62")
				pit = post(self,stake,0.689,0.086,INK)
			Rig.REFUSE:
				item(at(x,14.183),Vector3(1.317,1.075,1.284),18,"72aa65","",RACK)
	for n in range(-9,10):
		box(land,at(5.0*n,0,0.029),Vector3(2.19,0.042,0.131),OAT)
	for k in range(-8,9):
		if slice_until and await build_pause(): return
		var base := at(k*4.8,0,0.014)
		for s in [-1,1]:
			box(land,base+at(0,4.284*s),Vector3(4.704,0.022,0.164),OAT)
			if k%2:
				for side in [-1,1]:
					box(land,base+at(side*0.27,2.145*s),Vector3(0.173,0.024,0.913),GOLD).rotation.y = side*s*0.73
	marker(at(-1.98,-6.34),"동력 실습",SEA)
	marker(at(2.91,-6.34),"차고 02",RED)
	pair_start(at(-2.47,-8.72))
	game.work_done = 0

func attachment_action(r: Rig,pn: int) -> bool:
	if r.kind not in [Rig.LADDER,Rig.SKYLIFT]:
		return false
	var i := r.kind-Rig.LADDER
	var point: Vector3 = Space.point(self,r.bucket)+Vector3.UP
	if r.rider==pn and point.distance_to(plugs[i].position)<2.26:
		lamp_bits |= 1<<i
		latch(pn)
	return true

func attachment_step(r: Rig,dt: float):
	var p: Vector3 = r.tool.contact
	match r.kind:
		Rig.SWEEPER:
			if r.blade_down:
				for j in litter.size():
					if distance(p,litter[j].position)<1.247:
						dirt |= 1<<j
		Rig.ROLLER:
			if r.blade_down:
				for j in strips.size():
					if distance(p,strips[j].position)<1.112:
						rolled |= 1<<j
		Rig.FIRE:
			if r.blade_down and distance(hose_target,p)<1.437:
				water = minf(1,water+dt*0.356)
		Rig.MIXER:
			if r.blade_down and distance(target,p)<1.713:
				pouring = minf(1,pouring+dt*0.427)
		Rig.AUGER:
			if r.blade_down and r.height< -0.843 and distance(stake,p)<0.928:
				holes = 1

func refresh():
	if not concrete:
		return
	for i in plugs.size():
		plugs[i].material_override = game.paint("fff468" if lamp_bits&(1<<i) else RED)
	for j in 8:
		litter[j].visible = not bool(dirt&(1<<j))
		var smooth := bool(rolled&(1<<j))
		strips[j].scale.y = 0.137 if smooth else 1.0
		strips[j].material_override = game.paint(IRON if smooth else "ab7449")
	concrete.visible = pouring>0
	concrete.scale.y = maxf(0.01,pouring)
	concrete.position.y = 0.041+pouring*0.139
	var hitting := pump_truck.blade_down and distance(hose_target,pump_truck.tool.contact)<1.437 and (water<1. or fire.fuel>0.)
	fire.flow(1.-water,hitting,game.elapsed,flat(-pump_truck.bucket.global_basis.z))
	pit.visible = holes>0
	if state[4]!=HOOK:
		compact_load(4,amount[4])

func tally(pn: int) -> String:
	var r := vehicle(pn)
	return "%d km/h"%roundi(3.6*absf(r.speed)) if r else "장비 12대 · 자유 실습"

func pack_extra(f: PackedFloat32Array):
	f.append_array([dirt+(rolled<<8)+(lamp_bits<<16)+(holes<<18),water,pouring])

func restore_extra(f: PackedFloat32Array,k: int):
	var flags := int(f[k])
	dirt = flags&255
	rolled = (flags>>8)&255
	lamp_bits = (flags>>16)&3
	holes = (flags>>18)&1
	water = clampf(f[k+1],0,1)
	pouring = clampf(f[k+2],0,1)
