extends "res://jobs/field.gd"
## Winch length limits the rope, not the distance the car travels per tick.
## The front axle, locked rear wheel, lateral guide and deck have distinct roles.
var COUNT := 3
var neutral := PackedInt32Array()
var brakes := PackedInt32Array()
var decals := []
var chocks := []
var guide_lines := []
var strains := 0.0
var pending := -1
var collected := 0
var unsecured := 0.0
var wheel_lock := 0
var ties := []
var tracks := []
var winch: Rig
var entrance := Vector3.ZERO
var bays := []
var eyelets := []
var lanes := [0.0,11.0,-11.0]


func spawn_pos(i: int) -> Vector3:
	return at(lanes[i%3],27+(i/3)*9)

func destination(i: int) -> Vector3:
	var lane := i%3 if not alt else (3-i%3)%3
	return at(lanes[lane],-38-(2-i/3)*9)

func setup():
	COUNT = 9 if game.legacy_batch else (2 if game.light_order else 3)
	await build_land(18,65,"8ab968" if not alt else "e1c08b","meadow" if not alt else "pier")
	if discarded: return
	controls = "F 연결·유도   Q 중립   G 잠금   E 승하차   R 복구   N 지도"
	game.field_art.pave(box(land,at(0,0,0.001),Vector3(31,0.013,128),"acafa1" if alt else "cfac7c",0),game.field_art.DIRT,"b2936e")
	for side in [-1,1]:
		if slice_until and await build_pause(): return
		for i in range(-33,24,2):
			box(land,at(side*5.51,i,0.012),Vector3(0.13,0.015,1.24),OAT,0)
		for zone in range(4):
			var z := -17+zone*11
			block(at(side*15.8,z,0.39),Vector3(0.66,0.77,7.8),RED if zone%2 else OAT)
			for s in [-1,1]:
				box(land,at(15.8*side,z+2.41*s,0.78),Vector3(0.68,0.06,0.28),OAT)
		for row in range(-60,61,5):
			if not alt:
				for j in 5:
					var blade := box(land,at(side*(16+j%3*0.49),row+j*0.54,0.38),Vector3(0.091,0.99,0.09),GOLD)
					blade.rotation.z = sin(j+row)*0.44
					orb(land,blade.position+Vector3.UP*0.47,Vector3(0.27,0.43,0.21),"deb052")
			else:
				post(land,at(side*16.22,row,0.53),0.22,1.24,PLANK)
				orb(land,at(side*16.22,row,1.22),Vector3.ONE*0.41,RED)
	for x in lanes:
		marker(at(x+3.2,-30),"정비소" if alt else "인도선",SEA)
		marker(at(x+3.2,19),"갓길" if alt else "논둑",RED)
	for i in COUNT:
		if slice_until and await build_pause(): return
		var pt := spawn_pos(i)
		var bay := destination(i)
		var size := Vector3(1.96,1.4,3.8) if alt else Vector3(1.83,1.27,3.09)
		var j := item(pt,size,645 if alt else 440,"","",RESTING)
		var b := goods[j]
		var sign_side := 1 if pt.x<=0 else -1
		neutral.append(0)
		brakes.append(1 if not alt or i%2 else 3)
		b.rotation.y = (0.29 if alt else 0.12)*sign_side*(-1 if i%2 else 1)
		b.rotation.z = 0.14*sign_side if alt else 0.0
		start_pose[j] = b.transform
		b.collision_layer = 2
		make_car(j)
		var target := pad(bay,5.64,8.12,SEA if i%2==0 else "398caa")
		bays.append(target)
		sign_at(target,at(2.28,0,0.48),"%02d"%(i+1),SEA)
		for k in range(6):
			var mud := pt+at(sin(k*2.15)*1.46,cos(k*2.15)*1.71,0.017)
			orb(land,mud,Vector3(2.1,0.038,1.81),"a47c53" if not alt else "c3ab81")
		guide_lines.append(cord(self,GOLD,0.071))
		pins.append([bay,"%02d"%(j+1),SEA])
		pins.append([pt,"%02d"%(j+1),RED])
		tracks.append(0.0)
	if slice_until and await stage_model(Rig.TOW): return
	winch = spawn(Rig.TOW,at(0,17.9))
	pair_start(at(0,18.1),2.37)
	for side in [-1,1]:
		var tie := group(at(side*0.93,1.02,1.41),winch.shell)
		box(tie,Vector3.ZERO,Vector3(0.193,0.45,2.92),INK)
		for z in [-1.13,1.13]:
			box(tie,at(0,z,0.26),Vector3(0.196,0.21,0.37),GOLD)
		ties.append(tie)
	progress(0,COUNT)

func make_car(i: int):
	var n: Node3D = skin[i]
	var d := dims[i]
	var base: String = PALETTE[(i+1)%PALETTE.size()]
	var l := d.z
	var w := d.x
	box(n,Vector3.DOWN*0.121,Vector3(w,0.68,l),base,0.246)
	box(n,at(0,0.19,0.41),Vector3(w*0.886,0.69,l*(0.76 if alt else 0.59)),OAT,0.19)
	box(n,at(0,0.18,0.37),Vector3(w*0.91,0.43,l*(0.78 if alt else 0.62)),"457283",0.14)
	for s in [-1,1]:
		box(n,at(0.45*w*s,-0.07,0.39),Vector3(0.09,0.46,0.11),OAT)
		for k in [-1,1]:
			post(n,at(s*w*0.434,k*l*0.301,-d.y*0.5+0.32),0.351,0.257,INK).rotation.z = PI/2
			orb(n,at(s*w*0.513,k*l*0.301,-d.y*0.5+0.32),Vector3(0.109,0.38,0.38),OAT)
		orb(n,at(0.57*s,-l/2),Vector3(0.31,0.26,0.11),GOLD)
	var ch := []
	for s in [-1,1]:
		var stop := group(at(w*0.52*s,l*0.31,-0.33),n)
		box(stop,Vector3.ZERO,Vector3(0.24,0.58,0.41),RED)
		box(stop,Vector3.UP*0.02,Vector3(0.25,0.14,0.43),GOLD)
		ch.append(stop)
	chocks.append(ch)
	var ring := post(n,at(0,-d.z*0.5-0.06,-0.29),0.14,0.18,GOLD)
	eyelets.append(ring)
	decals.append(sign_at(n,Vector3.UP*1.06,"",INK,0.0076))

func can_carry(_p: int,_j: int) -> bool:
	return false

func physical(j: int):
	super.physical(j)
	if state[j]==LOOSE:
		goods[j].physics_material_override.friction = 0.13
	if state[j]==RESTING:
		goods[j].collision_layer = 0 if winch and winch.snare==j and state[j]==RESTING else 2

func nearest_car(pn: int) -> int:
	var best := 3.24
	var item_id := -1
	for j in goods.size():
		if state[j]==FIXED:
			continue
		var d := distance(here(pn),goods[j].position)
		if d<best:
			best = d
			item_id = j
	return item_id

func hook(i: int,pn: int) -> bool:
	var grip := winch.to_local(eyelets[i].global_position)
	if state[i]!=RESTING or not winch.operating or not neutral[i] or grip.z<1.91 or grip.z>12.5 or absf(grip.x)>4.15 or brakes[i]>0:
		return false
	winch.snare = i
	amount[i] = 0
	winch.helper = pn
	winch.reach = clampf(distance(winch.position,goods[i].position)-1.29,0.0,11.5)
	goods[i].collision_layer = 0
	latch(pn)
	return true

func unhook(i: int):
	winch.snare = -1
	winch.helper = -1
	winch.reach = 1.36
	physical(i)

func lower(i: int,pn: int):
	var target := Space.point(self,winch,at(0,5.64,dims[i].y*0.5+0.034))
	if not game.bounds.grow(1.93).has_point(flat(target)):
		return
	for n in goods.size():
		if n!=i and state[n]!=FIXED and distance(target,goods[n].position)<4.21:
			return
	pin(i,RESTING,Transform3D(winch.basis,target))
	amount[i] = 1
	wheel_lock = 0
	unsecured = 0
	unhook(i)
	pending = i
	latch(pn)

func custom(pn: int,key: String) -> bool:
	var i := nearest_car(pn)
	if i<0:
		return false
	var point := Space.local(self,goods[i],here(pn))
	if key=="strap" and state[i]==CARGO:
		wheel_lock ^= 1 if point.x<0 else 2
		latch(pn)
		return true
	if key=="strap" and state[i] in [LOOSE,RESTING] and winch.snare!=i:
		if absf(point.x)>0.67:
			if state[i]==LOOSE:
				if goods[i].linear_velocity.length()>0.62 or goods[i].position.y>1.14:
					return true
				pin(i,RESTING,goods[i].transform)
			neutral[i] = 1-neutral[i]
			latch(pn)
		return true
	if key=="punch" and state[i]==RESTING and point.z>0.06:
		brakes[i] &= ~(1 if point.x<0 else 2)
		if brakes[i] and not alt:
			brakes[i] = 0
		game.punch[pn] = 0.43
		latch(pn)
		return true
	if key=="grab":
		if state[i]==CARGO and winch.operating:
			lower(i,pn)
		elif winch.snare==i:
			if winch.helper==pn:
				winch.helper = -1
			else:
				winch.helper = pn
		elif winch.snare<0 and distance(here(pn),Space.point(self,eyelets[i]))<1.94:
			hook(i,pn)
		return true
	return false

func vehicle_action(r: Rig,pn: int,key: String) -> bool:
	var j := r.snare
	if key=="grab":
		if j>=0 and state[j]==CARGO and r.operating:
			lower(j,pn)
		return true
	if key=="strap" and j>=0 and state[j]==RESTING and r.operating:
		unhook(j)
		return true
	return false

func return_item(j: int):
	pin(j,RESTING,start_pose[j])

func recover(pn: int):
	var j := nearest_car(pn)
	if j>=0 and state[j] in [RESTING,LOOSE,RACK]:
		if winch.snare==j:
			unhook(j)
		pin(j,RESTING,start_pose[j])
		latch(pn)
	else:
		super.recover(pn)

func vehicle_tick(r: Rig,dt: float):
	var j := r.snare
	if j>=0 and state[j]==CARGO:
		var brace: bool = r.rider>=0 and game.acting[r.rider]
		var shake := absf(r.turn_rate()*r.speed)+absf(r.surge)*0.11
		var slack := 0 if wheel_lock==3 else 1 if wheel_lock else 2
		unsecured = clampf(unsecured+dt*((shake-0.92)*slack*0.31 if shake>1.1 and not brace else -0.22),0,1.4)
		if unsecured>=1.0:
			r.speed = move_toward(r.speed,0,dt*17)
			if absf(r.speed)<0.27:
				lower(j,0 if r.pilot<0 else r.pilot)
			return
	if j<0 or state[j]!=RESTING:
		return
	var car := goods[j]
	var home := Space.point(self,r,at(0,1.3))
	var forward := home-car.position
	forward.y = 0
	var dist := forward.length()
	var diff := Space.local(self,r,car.position)
	var control_side := r.tilt
	if r.helper>=0:
		var helper: int = r.helper
		if distance(here(helper),car.position)>5.0 or game.seat[helper]:
			r.helper = -1
		elif game.acting[helper]:
			var lead := Space.local(self,r,here(helper))
			control_side += clampf(lead.x-diff.x,-1,1)*0.48
	var taut := maxf(0,dist-r.reach)
	strains = clampf(taut*3.3,0,1)
	var pull := clampf(taut*3.9,0,1.9 if alt else 2.48)
	var centering := clampf(-diff.x*2.75,-0.73,0.73)
	var current := (forward.normalized()*pull+r.basis.x*(control_side+centering)*strains)*dt
	if taut<0.004 and r.reach>dist+0.6 and dist<6.3:
		current = r.basis.z*dt*0.77
	car.position += current
	car.position.y = dims[j].y*0.5+0.04+clampf((4.96-diff.z)/3.95,0,1)*0.79
	car.rotation.y = lerp_angle(car.rotation.y,r.rotation.y-control_side*0.38,dt*2.05)
	car.rotation.z = move_toward(car.rotation.z,0,dt*0.15)
	car.rotation.x = clampf((diff.z-1.5)*0.113,0,0.24)*clampf((6.0-diff.z)*0.45,0,1)
	r.tow_pos = Space.point(self,eyelets[j])
	if diff.z<1.86 and absf(diff.x)<0.41 and absf(wrapf(car.rotation.y-r.rotation.y,-PI,PI))<0.234:
		mount_item(r,j,0)
		wheel_lock = 0
		unsecured = 0
		r.operating = false
		r.open = false
		r.helper = -1
		r.update_gear()
		r.tow_pos = Space.point(self,eyelets[j])
		r.reach = 1.02

func shove(pn: int,dt: float):
	var j := nearest_car(pn)
	if j<0 or state[j] not in [RESTING,LOOSE] or winch.snare==j or brakes[j] or not neutral[j]:
		return
	var b := goods[j]
	var local := Space.local(self,b,here(pn))
	if absf(local.x)>dims[j].x*0.5+1.06 or absf(local.z)>dims[j].z*0.5+1.06 or absf(local.y)>1.41:
		return
	if state[j]==RESTING:
		loose(j)
	var dir := b.position-here(pn)
	dir.y = 0
	b.apply_central_impulse(dir.normalized()*b.mass*dt*4.5)
	last_actor = pn

func step(dt: float):
	for pn in 2:
		if by_hand(pn):
			shove(pn,dt)
	for k in goods.size():
		if state[k]==FIXED:
			goods[k].position.y = move_toward(goods[k].position.y,-1.6,dt*1.32)
	var i := winch.snare
	if i>=0 and state[i]==CARGO:
		winch.tow_pos = Space.point(self,eyelets[i])
	else:
		strains = 0.0 if i<0 else strains
	for ready in COUNT:
		if state[ready] not in [RESTING,LOOSE] or winch.snare==ready:
			tracks[ready] = 0.0
			continue
		pending = ready
		var b := goods[pending]
		var ok := b.position.y>0.25 and b.position.y<1.23 and b.basis.y.y>0.78 and b.angular_velocity.length()<0.22
		var sz := dims[pending]
		for x in [-1,1]:
			for z in [-1,1]:
				var delta := Space.point(self,b,sz*Vector3(0.5*x,0,0.5*z))-destination(pending)
				if absf(delta.x)>2.84 or absf(delta.z)>4.02:
					ok = false
		tracks[ready] = tracks[ready]+dt if ok and b.linear_velocity.length()<0.14 else 0.0
		if tracks[ready]>=0.67:
			pin(pending,FIXED,b.transform)
			latch()
			collected += 1
			progress(collected,COUNT)
			pending = -1

func refresh():
	for i in goods.size():
		var stowed := state[i]==FIXED
		if stowed:
			decals[i].text = "%02d  ✓"%(i+1)
		elif state[i]==CARGO:
			decals[i].text = "%02d    고정 %d/2"%[i+1,(wheel_lock&1)+(wheel_lock>>1)]
		else:
			decals[i].text = "%02d   %s"%( [i+1,"N" if neutral[i] else "P"] )
		for k in 2:
			chocks[i][k].visible = (brakes[i]&(1<<k))!=0
		var line: Node3D = guide_lines[i]
		if winch.snare==i and winch.helper>=0:
			stretch(line,Space.point(self,eyelets[i]),here(winch.helper)+Vector3.UP)
		else:
			line.hide()
		if stowed:
			goods[i].visible = goods[i].position.y> -1.1
			bays[i].get_child(5).text = "✓ %02d"%(i+1)
	for k in 2:
		ties[k].visible = winch.snare>=0 and state[winch.snare]==CARGO and wheel_lock&(1<<k)!=0
	if winch.snare>=0:
		if state[winch.snare]==CARGO:
			goods[winch.snare].transform = slot_pose(winch,0,winch.snare).translated_local(at(0,unsecured*0.79))
		winch.tow_pos = Space.point(self,eyelets[winch.snare])
		winch.update_gear()

func keys(pn: int) -> String:
	if vehicle(pn):
		return "WASD 운전·윈치   Q 데크   F 감기·하역   G 풀기   E 내리기    N 지도    R 복구"
	return super.keys(pn)

func tally(_p: int) -> String:
	return "인도 %d / %d"%[game.work_done,COUNT]+("    흔들림 %d%%"%roundi(unsecured*100) if unsecured>0.1 else "")+("   장력 %d%%"%roundi(strains*100) if winch.snare>=0 and winch.operating else "")

func pack_extra(f: PackedFloat32Array):
	f.append_array([collected,pending,strains,wheel_lock,unsecured])
	for i in COUNT:
		f.append(neutral[i]+brakes[i]*2)

func restore_extra(f: PackedFloat32Array,k: int):
	collected = clampi(int(f[k]),0,COUNT)
	pending = clampi(int(f[k+1]),-1,COUNT-1)
	strains = f[k+2]
	wheel_lock = int(f[k+3])&3
	unsecured = f[k+4]
	for i in COUNT:
		neutral[i] = int(f[k+5+i])&1
		brakes[i] = (int(f[k+5+i])>>1)&3
	if winch.snare>=0 and state[winch.snare]==RESTING:
		goods[winch.snare].collision_layer = 0
	progress(collected,COUNT)
