extends "res://jobs/field.gd"
## Each pasture is a real walking space. A ringing bell changes the
## destination of the flock. It never teleports an animal into its pen.
var PENS := 6
var FOOD := PENS*2
const FRONT := 30.0
const BACK := 41.0
const OPEN := 2.52
const SPAN := 6.31
const SLOT := 35.51
var herd := 3
var closed := PackedByteArray()
var bells := PackedFloat32Array()
var fed := PackedInt32Array()
var critters: Array[CharacterBody3D] = []
var jackets := []
var bodies := []
var feet := []
var leads := [-1,-1]
var leash := []
var goals := []
var gates := []
var gaps := []
var tags := []
var chimes := []
var hauler: Rig
var settled := 0.0
var tied := false

func side(j: int) -> int:
	return j%2*2-1

func center(j: int) -> float:
	return 41.0-j/2*44.0

func gate(j: int) -> Vector3:
	return at(side(j)*FRONT,center(j))

func hinge(j: int) -> Vector3:
	return gate(j)+at(0,OPEN)

func hole(j: int) -> Vector3:
	return at(side(j)*SLOT,center(j)-SPAN)

func table(j: int,n: int) -> Vector3:
	return at(side(j)*39.13,center(j)+(n*2-1)*1.38)

func rack(i: int) -> Vector3:
	return at(side(i)*(4.53+(i/2)%2*3.35),71.7-i/4*3.91)

func field_store(j: int) -> Vector3:
	return at(11.81*side(j),center(j)-10.34)

func bell(j: int) -> Vector3:
	return gate(j)+at(-side(j)*0.28,-OPEN-0.76)

func home(j: int,pos: Vector3) -> bool:
	var x := side(j)*pos.x
	return x>FRONT+0.33 and x<BACK and absf(pos.z-center(j))<SPAN-0.29

func flock_count(j: int) -> int:
	var count := 0
	for k in herd:
		if home(j,critters[j*herd+k].position):
			count += 1
	return count

func rail(j: int,gap: bool) -> Array:
	var pin_at := hole(j) if gap else gate(j)
	var node := StaticBody3D.new()
	add_child(node)
	node.position = pin_at
	var w := 3.2 if gap else OPEN*2
	var size := Vector3(w,1.02,0.22) if gap else Vector3(0.22,1.12,w)
	game.solid(node,Vector3.UP*0.52,size)
	node.collision_layer = 0
	var root := group(pin_at if gap else hinge(j))
	if not gap:
		for h in [0.32,0.89]:
			box(root,at(0,-OPEN,h),Vector3(0.119,0.18,w),"fdf3df")
		for n in 7:
			box(root,at(0,-(0.44+n*0.69),0.64),Vector3(0.11,0.86,0.13),PALETTE[j])
		box(root,at(0,-w,0.69),Vector3(0.24,1.33,0.23),PALETTE[j])
	else:
		for sx in [-1,1]:
			post(root,at(sx*1.53,0,0.26),0.16,0.49,RED)
		box(root,at(0,0,0.036),Vector3(w,0.053,0.56),GOLD)
	return [node,root]

func setup():
	if game.light_order:
		PENS = 4
		FOOD = PENS*2
	await build_land(47,78,"9bcc7e" if not alt else "c5cb7a")
	if discarded: return
	controls = "F 고삐·짐   Q 문·회전   G 종·몰기   E 탑승   N 지도   R 복구"
	herd = 2 if alt else 3
	closed.resize(PENS)
	bells.resize(PENS)
	fed.resize(PENS)
	box(land,at(0,0,0.008),Vector3(7.82,0.031,154.0),"c99c73")
	for k in [-1,1]:
		if slice_until and await build_pause(): return
		box(land,at(k*1.44,0,0.027),Vector3(0.81,0.015,154),"d5b386")
		shack(at(k*14.51,70.7),PI,RED,IRON)
		fence(at(k*10.6,64),at(k*16.61,64),OAT)
		for z in [19,-25]:
			fence(at(k*6.91,z),at(k*44.85,z),OAT)
			for i in 5:
				var tree := group(at((k*(12.8+i*7.44)),z+(1 if i%2 else -1)*2.16),land)
				game.tree(Vector3.ZERO,tree)
	for i in FOOD:
		if slice_until and await build_pause(): return
		var id := item(rack(i),Vector3(0.87,0.79,0.86),21.4 if alt else 17,"","건초",RACK)
		var root: Node3D = skin[id]
		box(root,Vector3.ZERO,Vector3(0.87,0.8,0.85),"e8b14d",0.159)
		for k in [-1,1]:
			box(root,at(k*0.24,0),Vector3(0.073,0.84,0.875),OAT)
			for z in [-1,1]:
				box(root,at(0,k*0.438,z*0.173),Vector3(0.83,0.064,0.037),"ffdb75")
	for j in PENS:
		if slice_until and await build_pause(): return
		var x := side(j)
		var z := center(j)
		var col: String = PALETTE[j]
		pad(at(SLOT*x,z),10.93,12.61,"cfa776",OAT)
		fence(at(BACK*x,z-SPAN),at(BACK*x,z+SPAN),col)
		fence(at(FRONT*x,z+SPAN),at(BACK*x,z+SPAN),OAT)
		for k in [-1,1]:
			fence(at(FRONT*x,z+OPEN*k),at(FRONT*x,z+k*SPAN),col)
		fence(at(FRONT*x,z-SPAN),at(x*(SLOT-1.6),z-SPAN),OAT)
		fence(at(x*(SLOT+1.6),z-SPAN),at(BACK*x,z-SPAN),OAT)
		gaps.append(rail(j,true))
		gates.append(rail(j,false))
		var chime := group(bell(j))
		post(chime,Vector3.UP*0.89,0.117,1.85,PLANK)
		var clapper := group(Vector3.UP*1.64,chime)
		chimes.append(clapper)
		orb(clapper,Vector3.ZERO,Vector3(0.63,0.58,0.63),GOLD)
		post(clapper,Vector3.DOWN*0.174,0.33,0.17,GOLD)
		orb(clapper,Vector3.DOWN*0.32,Vector3.ONE*0.21,INK)
		sign_at(chime,Vector3.UP*2.37,"종",INK,0.0056)
		tags.append(sign_at(self,hinge(j)+at(0,0.31,1.78),"",col,0.006))
		for n in 2:
			pad(table(j,n),1.86,2.14,"96684e")
			var bin := group(table(j,n),land)
			for q in [-1,1]:
				box(bin,at(0.71*q,0,0.26),Vector3(0.137,0.51,1.96),PLANK)
				box(bin,at(0,0.91*q,0.26),Vector3(1.54,0.51,0.139),col)
			sign_at(bin,Vector3.UP*1.13,"건초",PLANK,0.0049)
		var id := item(field_store(j),Vector3(3.07,1.05,0.26),33.4,"","울타리",RACK)
		for k in [-1,1]:
			box(skin[id],at(0,0,k*0.284),Vector3(3.06,0.143,0.13),OAT)
		for k in range(-2,3):
			box(skin[id],at(k*0.69,0),Vector3(0.168,1.04,0.136),col)
		for n in herd:
			friend(j,n)
		for n in 16:
			var pos := at(x*(6.42+((n*11+j)%23)),z+sin(n*4.73+j)*16.51)
			for k in [-1,1]:
				var grass := orb(land,pos+at(k*0.098,0,0.091),Vector3(0.19,0.36,0.164),"659f61")
				grass.rotation.z = k*0.52
			orb(land,pos+Vector3.UP*0.25,Vector3.ONE*0.16,OAT if n%2 else GOLD)
		pins.append([gate(j),"%02d"%(j+1),col])
	for pn in 2:
		leash.append(cord(self,IRON,0.058))
	if slice_until and await stage_model(Rig.TRACTOR): return
	hauler = spawn(Rig.TRACTOR,at(0,67.71))
	pair_start(at(0,74.54),1.85)
	marker(at(0,76.61),"해뜰 목장",SEA)
	progress(0,PENS*(herd+4)+1)

func friend(j: int,n: int):
	var body := CharacterBody3D.new()
	add_child(body)
	critters.append(body)
	body.position = at(side(j)*(14.13+n*4.62),center(j)+(n-0.74)*10.36)
	body.rotation.y = 2.12*j+n*0.93
	body.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	body.collision_layer = 64
	body.collision_mask = 1|2|64
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.54 if alt else 0.48
	shape.shape = ball
	shape.position.y = 0.68
	body.add_child(shape)
	var skin_node := group(Vector3.ZERO,body)
	bodies.append(skin_node)
	var coat := "f5ebdd" if alt else "fff6e3"
	var fur := "51393b" if (n+j)%2 else "965335"
	var muzzle := "ffd0ac" if alt else fur
	orb(skin_node,Vector3.UP*0.75,Vector3(1.136,1.031,1.5),coat)
	for k in [-1,1]:
		if alt:
			for z in [-1,1]:
				orb(skin_node,at(k*0.466,z*0.294,0.82+0.089*z),Vector3(0.29,0.64,0.67),fur)
		else:
			for i in 4:
				orb(skin_node,at(0.34*k,(i-1.5)*0.29,0.94),Vector3(0.686,0.743,0.672),coat)
		orb(skin_node,at(k*0.38,0.824,1.22),Vector3(0.32,0.157,0.224),fur).rotation.z = 0.34*k
		if alt:
			post(skin_node,at(k*0.27,0.759,1.39),0.081,0.33,OAT).rotation.z = -0.31*k
	orb(skin_node,at(0,-0.692,0.86),Vector3(0.31,0.38,0.41),fur if alt else coat)
	orb(skin_node,at(0,0.726,1.025),Vector3(0.814,0.856,0.766),fur)
	orb(skin_node,at(0,1.048,0.91),Vector3(0.77,0.461,0.381),muzzle)
	post(skin_node,at(0,0.63,0.797),0.507,0.221,PALETTE[j])
	orb(skin_node,at(0,1.132,0.677),Vector3.ONE*0.19,GOLD)
	for k in [-1,1]:
		orb(skin_node,at(k*0.204,1.042,1.12),Vector3(0.14,0.194,0.11),INK)
		orb(skin_node,at(k*0.19,1.081,1.17),Vector3.ONE*0.054,"ffffff")
		orb(skin_node,at(k*0.142,1.23,0.93),Vector3(0.086,0.061,0.061),INK)
		for z in [-1,1]:
			var hoof := group(at(k*0.319,z*0.419,0.392),skin_node)
			feet.append(hoof)
			post(hoof,Vector3.DOWN*0.067,0.104,0.441,fur)
			orb(hoof,Vector3.DOWN*0.284,Vector3(0.249,0.2,0.261),INK)
	goals.append(body.position)
	if n==0:
		for q in [-1,1]:
			orb(skin_node,at(0.128*q,0.71,1.56),Vector3(0.33,0.229,0.223),RED)
		orb(skin_node,at(0,0.812,1.56),Vector3.ONE*0.167,GOLD)
	var label := sign_at(body,Vector3.UP*1.92,"%02d"%(j+1)+("  ♡" if n==0 else ""),PALETTE[j],0.0047)
	jackets.append(label)

func keys(pn: int) -> String:
	if vehicle(pn):
		return "WASD 운전    Q 연결    F 건초 끈    E 하차    H 정차    R 복구"
	return super.keys(pn)

func traction(r: Rig) -> float:
	if not r.attached:
		return 1.0
	return 0.94-cargo_count(r)*(0.064 if tied else 0.089)

func vehicle_action(r: Rig,pn: int,key: String) -> bool:
	if key!="grab" or not r.attached:
		return false
	if absf(r.speed)<0.43:
		tied = not tied
		latch(pn)
	return true

func can_carry(pn: int,j: int) -> bool:
	return super.can_carry(pn,j) and not (tied and state[j]==CARGO)

func vehicle_tick(r: Rig,_dt: float):
	if not r.attached or tied or r.busy>0:
		return
	var slip := wrapf(r.trailer_yaw-r.rotation.y,-PI,PI)
	if absf(slip)*absf(r.speed)<1.82:
		return
	for k in FOOD:
		if state[k]==CARGO:
			loose(k,-r.basis.z*r.speed+r.basis.x*signf(slip)*2.4+Vector3.UP)
			r.busy = 0.92
			break

func drop(pn: int,j: int) -> bool:
	var pos := goods[j].position
	if j>=FOOD:
		var id := j-FOOD
		if distance(pos,hole(id))<1.63 and absf(goods[j].basis.x.x)>0.886 and goods[j].basis.y.y>0.77:
			pin(j,FIXED,Transform3D(Basis.IDENTITY,hole(id)+Vector3.UP*0.543))
			gaps[id][0].collision_layer = 1
			latch(pn)
			return true
	elif absf(pos.x)>36.13:
		for i in PENS:
			if fed[i]>=2:
				continue
			for m in 2:
				if distance(pos,table(i,m))<1.96:
					pin(j,FIXED,Transform3D(Basis.IDENTITY,table(i,fed[i])+Vector3.UP*0.48))
					fed[i] += 1
					bells[i] = 12.0
					latch(pn)
					return true
	return super.drop(pn,j)

func near_doorway(j: int) -> bool:
	for body in critters:
		if absf(body.position.x-gate(j).x)<0.66 and absf(body.position.z-center(j))<OPEN+0.52:
			return true
	for k in 2:
		if absf(here(k).x-gate(j).x)<0.59 and absf(here(k).z-center(j))<OPEN+0.42:
			return true
	return false

func unhold(pn: int):
	leads[pn] = -1
	super.unhold(pn)

func hand_point(pn: int,k: int) -> Vector3:
	if leads[pn]>=0:
		return here(pn)+actor(pn).basis*at((k*2-1)*0.11,0.54,0.87)
	return super.hand_point(pn,k)

func speed(pn: int) -> float:
	return (1.61 if alt else 1.84) if leads[pn]>=0 else super.speed(pn)

func adjust(pn: int,step: Vector3) -> Vector3:
	if leads[pn]<0:
		return super.adjust(pn,step)
	var diff := critters[leads[pn]].position-here(pn)
	diff.y = 0
	return step+diff.normalized()*clampf((diff.length()-2.44)*2.37,0,2.51)

func custom(pn: int,key: String) -> bool:
	if leads[pn]>=0 and key in ["grab","ride"]:
		leads[pn] = -1
		latch(pn)
		return true
	if key=="grab" and hand[pn]<0 and nearest(pn)<0:
		var best := 2.69
		for i in range(0,critters.size(),herd):
			var d := distance(critters[i].position,here(pn))
			if d<best and leads[1-pn]!=i and clear_path(here(pn),critters[i].position):
				leads[pn] = i
				best = d
		if leads[pn]>=0:
			game.pulling = [false,false]
			latch(pn)
			return true
	if hand[pn]>=0:
		return false
	if key=="strap" and distance(here(pn),hauler.trail.position)<2.71:
		tied = not tied
		latch(pn)
		return true
	for j in PENS:
		if key=="strap" and (distance(here(pn),hinge(j))<1.85 or distance(here(pn),bell(j))<1.91):
			if not closed[j] and near_doorway(j):
				game.horn = 0.26
				return true
			closed[j] = 1-closed[j]
			gates[j][0].collision_layer = 1 if closed[j] else 0
			latch(pn)
			return true
		if key=="punch" and distance(here(pn),bell(j))<1.91:
			bells[j] = 34.0
			latch(pn)
			game.horn = 0.29
			return true
	if key=="punch":
		var herded := false
		for b in critters:
			if distance(here(pn),b.position)<3.9:
				b.velocity += (b.position-here(pn)).normalized()*4.61
				herded = true
		if herded:
			game.punch[pn] = 0.42
			return true
	return false

func last_feeder(j: int,n: int) -> Vector3:
	var delta := at(-side(j)*(1.55+(n%2)*0.78),1.63*(n-(herd-1)*0.5))
	return table(j,n%2)+delta

func advice(i: int) -> Vector3:
	var j := i/herd
	var pt := critters[i].position
	var inside := home(j,pt)
	var slot_num := i%herd
	var x := side(j)*pt.x
	var away := pt.z-center(j)
	if inside and closed[j] and state[FOOD+j]!=FIXED and bells[j]<=0:
		return hole(j)+at(0,-3.56)
	if inside and (fed[j]>0 or closed[j]):
		return last_feeder(j,slot_num)
	var guide := leads.find(i)
	if guide>=0:
		var delta := pt-here(guide)
		delta.y = 0
		return here(guide)+delta.normalized()*1.33
	if bells[j]>0 and fed[j]>0 and (slot_num!=0 or (x>FRONT-3.32 and absf(away)<OPEN)):
		if x>FRONT-0.7 and absf(away)>SPAN and state[FOOD+j]!=FIXED and away<0 and absf(x-SLOT)<3.56:
			return hole(j)+at(0,0.89 if absf(x-SLOT)<0.88 else -1.44)
		if x>FRONT+0.6 and absf(away)<OPEN:
			return last_feeder(j,slot_num)
		if x>FRONT-1.65 and absf(away)>SPAN:
			return gate(j)+at(-side(j)*3.41,signf(away)*(SPAN+1.93))
		if absf(away)>1.35 and x<FRONT+0.66:
			return gate(j)+at(-side(j)*2.74,0)
		return gate(j)+at(side(j)*2.11,0)
	var closest := 11.6 if not alt else 9.41
	var winner := Vector3.INF
	for k in 2:
		if hand[k]<0 or hand[k]>=FOOD:
			continue
		var where := goods[hand[k]].position
		var d := distance(where,pt)
		if d<closest and clear_path(pt,where):
			closest = d
			winner = where
	if winner.is_finite():
		return winner+at(-side(j)*1.95,0.97*(slot_num-0.81))
	var now: float = game.elapsed*(0.15 if alt else 0.27)
	return at(side(j)*(15.24+sin(now+i*4.23)*6.62),center(j)+cos(now*0.8-i*4.13)*12.43)

func walk_herd(dt: float):
	for i in critters.size():
		var j := i/herd
		var b := critters[i]
		var pt := b.position
		var diff := advice(i)-pt
		diff.y = 0
		var calm := home(j,pt) and fed[j]>0
		var pace := (2.41 if alt else 2.93) if (bells[j]>0 and i%herd!=0) or leads.has(i) else (1.17 if alt else 1.39)
		var aim := (diff*1.39).limit_length(pace)
		for k in herd:
			var other := critters[j*herd+k]
			if b==other:
				continue
			var sep := pt-other.position
			aim += sep.normalized()*clampf((1.64-sep.length())*1.78,0,1.67)
		for k in 2:
			var away := pt-here(k)
			away.y = 0
			if not calm and leads[k]!=i and (hand[k]<0 or hand[k]>=FOOD):
				aim += away.normalized()*clampf((2.07-away.length())*1.62,0,3.45)
		b.velocity = b.velocity.lerp(aim,dt*4.9)
		b.velocity.y = 0
		b.move_and_slide()
		b.position.y = 0
		if b.velocity.length()>0.18:
			b.rotation.y = lerp_angle(b.rotation.y,atan2(b.velocity.x,b.velocity.z),dt*5.1)

func step(dt: float):
	for j in PENS:
		bells[j] = maxf(0.0,bells[j]-dt)
	walk_herd(dt)
	for pn in 2:
		var i: int = leads[pn]
		if i>=0 and (home(i/herd,critters[i].position) or distance(here(pn),critters[i].position)>4.6):
			leads[pn] = -1
	var count := 0
	for j in PENS:
		count += flock_count(j)+fed[j]+closed[j]+int(state[FOOD+j]==FIXED)
	var goal := PENS*(herd+4)
	settled = settled+dt if count==goal else 0.0
	progress(count+int(settled>=0.66),goal+1)

func refresh():
	for k in FOOD:
		lines[k].visible = tied and state[k]==CARGO
	var time: float = game.elapsed
	for pn in 2:
		var id: int = leads[pn]
		leash[pn].visible = id>=0
		if id>=0:
			stretch(leash[pn],hand_point(pn,0),Space.point(self,critters[id],at(0,0.64,0.79)))
	for i in critters.size():
		var b := critters[i]
		if game.guest_view:
			b.position = b.position.lerp(goals[i],0.46)
		var stride := clampf(b.velocity.length()*0.48,0,1.0)
		bodies[i].position.y = absf(sin(time*10.31+i))*0.107*stride
		bodies[i].rotation.x = 0.083*sin(time*9.21+i)*stride+(1.0-stride)*(0.17+0.11*sin(time*2.16+i))
		for k in 4:
			feet[i*4+k].rotation.x = sin(time*10.31+i)*0.53*stride*(1 if k==0 or k==3 else -1)
		jackets[i].visible = not home(i/herd,b.position)
	for j in PENS:
		var sealed := state[j+FOOD]==FIXED
		gaps[j][1].visible = not sealed
		gaps[j][0].collision_layer = 1 if sealed else 0
		gates[j][0].collision_layer = 1 if closed[j] else 0
		gates[j][1].rotation.y = 0.0 if closed[j] else PI*0.5*side(j)
		chimes[j].rotation.z = 0.65*sin(time*13) if bells[j]>0 else 0.0
		var txt := "✓" if closed[j] and sealed and flock_count(j)==herd and fed[j]==2 else "%d/%d   %s"%[flock_count(j),herd,"●".repeat(fed[j])+"○".repeat(2-fed[j])]
		tags[j].text = "%02d   "%(j+1)+txt

func tally(_pn: int) -> String:
	var sum := 0
	var grain := 0
	for j in PENS:
		sum += flock_count(j)
		grain += fed[j]
	return "%s %d / %d     건초 %d / %d     문 %d / %d"%["송아지" if alt else "양",sum,PENS*herd,grain,FOOD,closed.count(1),PENS]+("   묶음" if tied else "")

func pack_extra(f: PackedFloat32Array):
	for j in PENS:
		f.append_array([bells[j],fed[j]+closed[j]*4])
	for b in critters:
		var movement := roundi((b.rotation.y+PI)*96.0)+1024*clampi(roundi(b.velocity.length()*12),0,96)
		f.append_array([b.position.x,b.position.z,movement])
	f.append_array([settled,leads[0],leads[1],int(tied)])

func restore_extra(f: PackedFloat32Array,k: int):
	for j in PENS:
		bells[j] = f[k]
		fed[j] = mini(2,int(f[k+1])&3)
		closed[j] = (int(f[k+1])>>2)&1
		k += 2
	for i in critters.size():
		var b := critters[i]
		goals[i] = at(f[k],f[k+1])
		if snap or not game.guest_view or distance(b.position,goals[i])>3:
			b.position = goals[i]
		var movement := int(f[k+2])
		b.rotation.y = (movement%1024)/96.0-PI
		b.velocity = b.basis.z*((movement/1024)/12.0)
		k += 3
	settled = f[k]
	tied = bool(f[k+3])
	for pn in 2:
		leads[pn] = clampi(int(f[k+1+pn]),-1,critters.size()-1)
