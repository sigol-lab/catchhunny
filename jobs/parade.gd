extends "res://jobs/events.gd"
## A float can be walked backwards through an arch, loaded on a pickup,
## nudged by a second float or winched from off course. Order is free.
const COUNT := 15
const ARCH := [Vector3(-30,0,-8),Vector3(0,0,-36),Vector3(30,0,-8)]
const CANDY := ["dc6a75","4890ac","7e72ac"]
const ROW := [-16.5,-5.5,5.5,16.5]
const TITLES := ["동백","달빛","은하"]
const PARTS := ["꽃다발","풍선","등불","안내판"]
var visits := [0,0,0]
var signs := []
var wheels := []
var stages := []
var installed := []
var animated := -1
var last_marks := [-1,-1,-1]
var last_hubs := [Vector3.INF,Vector3.INF,Vector3.INF]
var finished_effect := false
var number := 0

func source(j: int) -> Vector3:
	if j<3: return at((j-1)*14.,24.)
	return at(ROW[(j-3)%4],-3.-((j-3)/4)*9.9)

func goal(j: int) -> Vector3:
	if j<3: return at((j-1)*14.,39.)
	return at(ROW[(j-3)%4],7.9+((j-3)/4)*5.73)

func setup():
	await foundation("a3bf7f","town")
	if discarded: return
	placard(at(7,47.),"장터  ·  달빛 행진",SEA,5.64)
	for gate in 3:
		var stop: Vector3 = ARCH[gate]
		var w := 9.78
		var col: String = CANDY[gate]
		pad(stop,w,5.618,"a27963",GOLD)
		for side in [-1,1]:
			block(stop+at(side*w*.5,0,2.688),Vector3(.573,5.376,.54),col,.158)
			post(land,stop+at(side*w*.5,0,5.79),.082,1.24,OAT)
			orb(land,stop+at(side*w*.5,0,6.34),Vector3(.643,.78,.64),GOLD)
		block(stop+Vector3.UP*5.44,Vector3(10.234,.769,.54),col)
		swag(land,stop+at(-4.77,.31,5.03),stop+at(4.77,.31,5.03),GOLD,22,.34)
		sign_at(land,stop+at(0,.31,5.49),["장터 입구","소원 광장","강변 무대"][gate],OAT,.011)
		for k in 3:
			var light = orb(self,stop+at((k-1)*1.24,.21,6.12),Vector3.ONE*.419,OAT)
			signs.append(light)
		shack(at((gate-1)*23.,-49.),0.,OAT,col)
		for k in 7:
			var q := at((gate-1)*23.+(k-3)*1.67,-42.2)
			guest(q,k+gate)
	for side in [-1,1]:
		for i in 3:
			var z := i*20.-27.
			for k in 4: guest(at(39.7*side,z+k*1.5),i+k).rotation.y = -side*1.581
		for j in 4:
			var p := at(side*21.5,2.+j*13.)
			post(land,p+Vector3.UP*1.858,.091,3.73,PLANK)
			orb(land,p+Vector3.UP*3.96,Vector3(.72,.91,.742),CANDY[j%3])
			if j: swag(land,p+at(0,-13.,3.58),p+Vector3.UP*3.58,OAT,26,.76,true)
	for j in COUNT:
		var cart := j<3
		var k := j if cart else (j-3)/4
		var color: String = CANDY[k]
		var label0: String = TITLES[k]+(" 수레" if cart else " "+PARTS[(j-3)%4])
		var size0 := Vector3(2.853,1.255,2.678) if cart else Vector3(1.908,1.247,1.144)
		item(source(j),size0,66.8 if cart else 43.+3.*(j%4),"",label0,RACK)
		if cart:
			make_float(j,color)
			# The animal and garlands extend beyond the platform collider.
			# Lift the load name above both without changing its handholds.
			for part in skin[j].get_children():
				if part is Label3D: part.position.y = 2.737
			var b := goods[j]
			b.physics_material_override.friction = .172
			b.physics_material_override.bounce = .006
			b.linear_damp = .548
			b.angular_damp = 4.9
			b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
			b.center_of_mass = Vector3.DOWN*.348
		else:
			make_set(skin[j],(j-3)%4,color)
		slot_tag(goal(j),label0+(" · 종점" if cart else ""),color,4.34 if cart else 2.89,3.77 if cart else 2.13)
		if not cart: game.batch_props(skin[j])
	progress(0,COUNT+9)

func guest(q: Vector3,k: int) -> Node3D:
	var guest0 := group(q,land)
	var tint: String = CANDY[k%3]
	var coat: String = ["fff4d9","bd8058","ecb03c"][k%3]
	orb(guest0,Vector3.UP*.734,Vector3(.74,.912,.686),tint)
	orb(guest0,Vector3.UP*1.386,Vector3(1.025,.889,.891),coat)
	for sign0 in [-1,1]:
		orb(guest0,at(.27*sign0,.001,1.792),Vector3(.288,.318,.244),coat)
		orb(guest0,at(.186*sign0,.4,1.413),Vector3(.085,.145,.074),INK)
		orb(guest0,at(.189*sign0,.08,.184),Vector3(.251,.263,.327),coat)
		orb(guest0,at(.398*sign0,.209,.974),Vector3(.275,.538,.239),coat).rotation.z = sign0*.41
	orb(guest0,at(0,.447,1.32),Vector3(.1,.079,.047),INK)
	game.batch_props(guest0)
	return guest0

func make_float(k: int,c: String):
	var root: Node3D = skin[k]
	var hull := group(Vector3.ZERO,root)
	box(hull,Vector3.UP*.012,Vector3(2.851,.561,2.66),c,.136)
	box(hull,Vector3.UP*.187,Vector3(2.911,.106,2.67),GOLD)
	box(hull,Vector3.UP*.349,Vector3(2.751,.166,2.61),PLANK)
	var hubs := []
	for side in [-1,1]:
		for end in [-1,1]:
			var wheel := group(at(1.229*side,.861*end,-.221),root)
			post(wheel,Vector3.ZERO,.4,.304,INK).rotation.z = PI*.5
			post(wheel,Vector3.RIGHT*.171*side,.239,.057,GOLD).rotation.z = PI*.5
			box(wheel,Vector3.RIGHT*.21*side,Vector3(.032,.35,.087),OAT)
			hubs.append(wheel)
		for i in 4: blossom(hull,at(-.966+i*.647,1.337*side,.0),OAT,.112)
		box(hull,at(1.42*side,0,.0),Vector3(.082,.195,1.29),OAT)
	game.batch_props(hull)
	wheels.append(hubs)
	var star := guest(Vector3.ZERO,3+k)
	star.reparent(root,false)
	star.position = Vector3.UP*.425
	stages.append(star)
	for j in 4:
		var part := group(at(.794 if j%2 else -.794,.796 if j<2 else -.796,.826),root)
		make_set(part,j,c)
		part.scale = Vector3.ONE*.657
		game.batch_props(part)
		part.hide()
		installed.append(part)

func make_set(root,kind: int,c: String):
	box(root,Vector3.DOWN*.425,Vector3(1.793,.365,1.102),PLANK,.089)
	box(root,Vector3.DOWN*.287,Vector3(1.876,.131,1.182),c)
	for i in 3:
		var x := (i-1)*.544
		match kind:
			0:
				post(root,at(x,0,-.046),.073,.461,SEA)
				blossom(root,at(x,0,.293),OAT if i%2 else c,.181)
			1:
				post(root,at(x,0,.044),.019,.748,OAT)
				orb(root,at(x,0,.404+.24*(i%2)),Vector3(.596,.734,.596),CANDY[i])
			2:
				post(root,at(x,0,.034),.215,.521,GOLD)
				post(root,at(x,0,.363),.232,.114,c)
				orb(root,at(x,0,.492),Vector3.ONE*.154,OAT)
			3:
				if i==1: box(root,Vector3.UP*.339,Vector3(1.814,.492,.141),c)
				else: post(root,at(x,0,.096),.051,.666,OAK)
				box(root,at(x,.082,.344),Vector3(.21,.217,.046),OAT).rotation.z = PI*.25

func rest_at(j: int) -> bool:
	if j<3: return visits[j]==7 and rest_zone(j,1.971)
	if inside(j,1.61,.838): return true
	# Directly loading the actual float also counts. A dropped parcel
	# passing over it only becomes eligible if it comes to rest there.
	var b := goods[(j-3)/4]
	var off := b.to_local(goods[j].global_position)
	return absf(off.x)<1.77 and absf(off.z)<1.675 and off.y>.73 and off.y<1.977

func recount():
	number = 0
	for m in visits:
		for i in 3: number += (int(m)>>i)&1
	progress(count_fixed()+number,COUNT+9)

func step(dt: float):
	for j in COUNT:
		if state[j]==FIXED: continue
		var b := goods[j]
		if j<3:
			if state[j]==LOOSE and not hand.has(j):
				var axis := b.basis.x
				b.apply_central_force(-axis*b.linear_velocity.dot(axis)*1.22*b.mass)
			for k in 3:
				if visits[j]&(1<<k): continue
				var d: Vector3 = b.position-ARCH[k]
				if absf(d.x)<4.261 and absf(d.z)<2.777 and d.y>.23 and d.y<4.51 and b.basis.y.y>.523:
					visits[j] |= 1<<k
					latch(last_owner.get(j,last_actor))
		if state[j]==LOOSE and resting(j,dt,rest_at(j),.248):
			fix(j)
	recount()

func tally(_p: int) -> String:
	return "꽃수레   ·   아치 %d / 9    ·    장식과 종점 %d / %d"%[number,net_fixed_count(),needed()]

func refresh():
	if goods.size()!=COUNT: return
	for j in 3:
		var loc := goods[j].position
		if last_hubs[j].is_finite():
			var diff: Vector3 = loc-last_hubs[j]
			if diff.length_squared()<9.:
				for n in wheels[j]: n.rotation.x += diff.dot(goods[j].basis.z)*2.5
		last_hubs[j] = loc
		stages[j].rotation.z = sin(time_here*3.5+j)*.105
		if visits[j]!=last_marks[j]:
			for k in 3:
				var success := bool(visits[j]&(1<<k))
				signs[k*3+j].material_override = game.lens("54df82" if success else "f19457",1.34)
				if success and last_marks[j]>=0 and not last_marks[j]&(1<<k): scatter(ARCH[k]+Vector3.UP*3.,k)
			last_marks[j] = visits[j]
	var n := count_fixed()
	if n!=animated:
		animated = n
		for j in COUNT:
			tags[j].visible = state[j]!=FIXED
			if j>=3:
				skin[j].visible = state[j]!=FIXED
				installed[j-3].visible = state[j]==FIXED
	if completed==total and not finished_effect:
		finished_effect = true
		scatter(at(0.,39.,2.6),57)

func pack_extra(f: PackedFloat32Array):
	f.append(visits[0]|visits[1]<<3|visits[2]<<6)

func restore_extra(f: PackedFloat32Array,k: int):
	for j in 3: visits[j] = (int(f[k])>>(3*j))&7
	animated = -1
	recount()
