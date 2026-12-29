extends "res://jobs/field.gd"
## Salvage stays indexed to its buoy through every missed attempt.
## A load must actually clear the pier and come to rest above its own bunk.
var COUNT := 22
const STEP := 8.42
# Keep a continuous walking lane outside the deployed stabilisers.
const EDGE := 4.05
const LANE := 3.33
var crane: Rig
var rings := []
var marker_flags := []
var rigging := []
var decals := []
var bunk_tags := []
var cargo_guide: MeshInstance3D
var sight: Node3D
var scope: Label3D
var lift_time := 0.0
var last_fail := -1
var safe_time := 0.0
var hands_off := 0.0

func mark(j: int) -> float:
	return (COUNT*0.5-0.5-j)*STEP

func anchor(j: int) -> Vector3:
	return at(EDGE+.87+(j*7%6)*0.26,mark(j)+sin(j*2.22)*1.7)

func berth(j: int) -> Vector3:
	return at(-4.05-((j*5+1)%7)*0.329,mark(j)+sin(j*1.93+0.71)*1.43,0.553)

func peg(j: int,k: int) -> Vector3:
	return at(LANE,mark(j)+(k*2-1)*2.27)

func cargo_name(j: int) -> String:
	if alt:
		return "%02d  %s"%[j+1,["금고","동전함","닻","선박 금고"][j%4]]
	return "%02d  %s"%[j+1,["고래 다방","달빛 수산","해녀 식당","등대 극장","문어 우체국"][j%5]]

func iron(j: int) -> bool:
	return j%4!=1 if alt else j%3==2

func winch_level(j: int) -> float:
	return berth(j).y+dims[j].y+0.26

func setup():
	if game.light_order:
		COUNT = 12
	await build_land(12,99,"52b6c1" if not alt else "499ab7","pier")
	if discarded: return
	controls = "G 부표    F 매듭    Q 유도 줄    E 탑승    R 회수    N 지도"
	var span := EDGE+12.
	var mid := (EDGE-12.)*.5
	box(land,at(mid,0,0.012),Vector3(span,0.06,197.58),"b98865")
	# Keep workers and chassis out of the water. The hoist must cross
	# this navigation boundary, including while its hook is submerged.
	var water := StaticBody3D.new()
	add_child(water)
	game.solid(water,at(EDGE+8.91*.5,0,1.22),Vector3(8.91,2.9,199.0))
	for k in 248:
		if slice_until and await build_pause(): return
		var z := k*0.79-97.43
		game.field_art.pave(box(land,at(mid,z,0.025),Vector3(span,0.062,0.765),"ca9367" if k%3 else "dba574",0.021),game.field_art.BOARDS,"bb855f" if k%3 else "cd996c")
		if k%2:
			box(land,at(8+2.1*sin(k),z,0.019),Vector3(1.17,0.021,0.093),"b2efe7",0.008)
		if k%4:
			for x in [-1.75,1.75]:
				box(land,at(x,z,0.059),Vector3(0.104,0.014,0.76),OAT,0.004)
	for j in COUNT:
		if slice_until and await build_pause(): return
		var origin := anchor(j)
		var bay := berth(j)
		var sz := Vector3(1.41,1.42,1.29) if alt else Vector3(2.32,1.01,0.51)
		var tint: String = PALETTE[j%6]
		var gut := item(origin-Vector3.UP*(sz.y+0.16),sz,(280 if alt else 97)+j*2,"",cargo_name(j),RESTING)
		var n: Node3D = skin[gut]
		if alt:
			box(n,Vector3.ZERO,sz,IRON,0.114)
			box(n,at(0,0.646),Vector3(1.24,1.26,0.115),tint,0.054)
			post(n,at(0,0.74),0.29,0.14,OAT).rotation.x = PI*0.5
			for dx in [-1,1]:
				for dz in [-1,1]:
					orb(n,at(dx*0.52,0.729,dz*0.52),Vector3.ONE*0.08,GOLD)
		else:
			box(n,Vector3.ZERO,sz,PLANK,0.118)
			box(n,at(0,0.26),Vector3(2.12,0.84,0.084),tint,0.041)
			for k in 6:
				orb(n,at(-0.95+k*0.38,0.31,0.314),Vector3.ONE*0.094,GOLD)
		box(n,Vector3.UP*(sz.y*0.5),Vector3(0.21,0.56,0.18),IRON)
		var flag := group(origin)
		marker_flags.append(flag)
		orb(flag,Vector3.UP*0.14,Vector3(0.92,0.76,0.92),RED)
		post(flag,Vector3.UP*0.175,0.461,0.14,OAT)
		post(flag,Vector3.UP*0.84,0.048,0.96,IRON)
		box(flag,at(0.21,0,1.21),Vector3(0.54,0.35,0.072),GOLD)
		var foam := group(origin)
		rings.append(foam)
		for k in 8:
			var a := TAU*k/8
			orb(foam,at(0.69*sin(a),0.7*cos(a),0.12),Vector3(0.21,0.18,0.19),"defaff")
		var label := sign_at(self,origin+Vector3.UP*1.84,"",INK,0.0065)
		decals.append(label)
		var plinth := group(at(bay.x,bay.z),land)
		for k in [-1,1]:
			post(plinth,at(0,0.68*k,0.25),0.19,0.47,IRON)
			for side in [-1,1]:
				box(plinth,at(k*1.14,0.96*side,0.32),Vector3(0.19,0.31,0.19),GOLD)
		box(plinth,Vector3.UP*0.45,Vector3(2.63,0.207,2.31),tint)
		for side in [-1,1]:
			box(plinth,at(0,0.71*side,0.56),Vector3(2.44,0.055,0.129),OAT)
		bunk_tags.append(sign_at(self,bay+Vector3.UP*1.36,cargo_name(j),INK,0.006))
		for k in 2:
			var pos := peg(j,k)
			var lock := group(pos)
			post(lock,Vector3.UP*0.291,0.214,0.46,IRON)
			post(lock,Vector3.UP*0.57,0.293,0.14,INK)
			var spool := post(lock,Vector3.UP*0.407,0.248,0.156,GOLD)
			rigging.append([spool,cord(self,INK if alt else GOLD,0.061),sign_at(lock,Vector3.UP*1.12,"",INK,0.0048)])
		box(land,at(0,mark(j)-0.83,0.065),Vector3(2.26,0.012,0.121),GOLD,0.004)
		if j%3==0:
			pins.append([at(0,mark(j)),"%02d"%(j+1),tint])
		if j%2==0:
			shack(at(-10.69,mark(j)),PI*0.5,OAT,tint)
		else:
			for k in 3:
				post(land,at(-9.81,mark(j)+k*1.1,0.67),0.51,1.31,tint)
				post(land,at(-9.81,mark(j)+k*1.1,1.29),0.53,0.13,IRON)
	if slice_until and await stage_model(Rig.CRANE): return
	crane = spawn(Rig.CRANE,at(0,94.1))
	crane.contacts.obstacle.exclude = [water.get_rid()]
	sight = group()
	for k in range(12):
		var a := TAU*k/12
		box(sight,at(sin(a)*0.6,cos(a)*0.6),Vector3(0.196,0.036,0.061),OAT,0.014).rotation.y = a
	scope = sign_at(self,Vector3.ZERO,"",INK,0.006)
	cargo_guide = cord(self,GOLD,0.061)
	pair_start(at(0,95.1),2.38)
	marker(at(-4.78,96.55),"해양 구조대",SEA)
	progress(0,COUNT*4)

func can_carry(_pn: int,_j: int) -> bool:
	return false

func nearest_bay(pt: Vector3) -> int:
	return clampi(roundi((mark(0)-pt.z)/STEP),0,COUNT-1)

func custom(pn: int,key: String) -> bool:
	var pt := here(pn)
	var j := nearest_bay(pt)
	if key=="strap":
		if crane.helper==pn:
			crane.helper = -1
		elif crane.operating and distance(pt,crane.bucket.position)<8.8:
			crane.helper = pn
			latch(pn)
		return true
	if pt.x<1.41 or state[j]!=RESTING:
		return false
	if key=="punch" and not int(amount[j]) and absf(pt.z-mark(j))<1.96:
		amount[j] = 1
		game.punch[pn] = 0.41
		latch(pn)
		return true
	if key=="grab" and amount[j]>0:
		for k in 2:
			if distance(pt,peg(j,k))<1.36:
				amount[j] = int(amount[j]) | (2<<k)
				latch(pn)
				return true
	return false

func adjust(pn: int,step: Vector3) -> Vector3:
	var walk := super.adjust(pn,step)
	if crane.helper==pn and crane.snare>=0:
		var delta := crane.bucket.position-here(pn)
		delta.y = 0.0
		walk += delta.normalized()*clampf((delta.length()-6.35)*1.4,0,2.16)
	return walk

func hand_point(pn: int,k: int) -> Vector3:
	if crane.helper==pn:
		return here(pn)+actor(pn).basis.z*0.53+at((k*2-1)*0.17,0,0.91)
	return super.hand_point(pn,k)

func recover(pn: int):
	if crane.helper==pn:
		crane.helper = -1
	elif crane.snare>=0 and distance(here(pn),crane.bucket.position)<3.28:
		release_load()
	else:
		super.recover(pn)

func release_load():
	var j := crane.snare
	if j<0:
		return
	pin(j,RESTING,start_pose[j])
	crane.snare = -1
	last_fail = j
	hands_off = 1.14
	lift_time = 0
	safe_time = 0
	latch()

func vehicle_action(r: Rig,_pn: int,key: String) -> bool:
	if key=="strap" and r.snare>=0:
		return true
	if key=="grab":
		# F is also the modifier for crane height. Handle contact in tick.
		return true
	if key=="punch" and r.operating and r.snare>=0:
		release_load()
		return true
	return false

func vehicle_tick(r: Rig,dt: float):
	hands_off = maxf(0.0,hands_off-dt)
	if r.helper>=0 and (not r.operating or game.seat[r.helper] or distance(here(r.helper),r.bucket.position)>10.4):
		r.helper = -1
	if not r.operating:
		if r.snare>=0:
			release_load()
		return
	var pos := r.bucket.position
	if r.snare<0:
		var j := nearest_bay(pos)
		var picked := distance(goods[j].position,anchor(j))<0.9 and state[j]==RESTING and int(amount[j])==7 and iron(j)==r.magnetic
		if picked and hands_off<=0 and pos.y<0.196 and distance(pos,anchor(j))<0.824 and r.pendulum.length()<1.38:
			mount_item(r,j,0,true)
			last_fail = -1
			lift_time = 0.0
		return
	var j := r.snare
	lift_time += dt
	# Waterlogged timber tries to pull the hook back. The guiding rope
	# takes some of this load, and the bank knocks low cargo back into the sea.
	if pos.y<0.42 and pos.x>EDGE and lift_time<2.21:
		r.height = maxf(-0.21,r.height-dt*(0.73 if r.helper>=0 else 1.27))
	var foot := pos.y-dims[j].y-0.26
	if (pos.x<EDGE+0.49 and foot<0.22) or (absf(pos.x)<1.63 and absf(pos.z-r.position.z)<2.61 and foot<1.89):
		release_load()
		return
	var shore := berth(j)
	if distance(pos,shore)<1.02 and foot-shore.y<0.334 and foot>0.21 and r.pendulum.length()<0.97:
		safe_time += dt
		if safe_time>=0.35:
			pin(j,FIXED,Transform3D(Basis.IDENTITY,shore+Vector3.UP*(dims[j].y*0.5)))
			r.snare = -1
			safe_time = 0.0
			latch(r.pilot)
	else:
		safe_time = 0.0

# The two released shore lines can be hauled without a crane. The load
# rises clear of the bank before following the worker across the quay.
func haul(pn: int,dt: float):
	var p := here(pn)
	var j := nearest_bay(p)
	if state[j]!=RESTING or int(amount[j])!=7 or absf(p.z-mark(j))>3.48:
		return
	var b := goods[j]
	if distance(p,b.position)>5.21:
		return
	var bay := berth(j)+Vector3.UP*(dims[j].y*0.5)
	var target := p
	target.y = bay.y+0.42
	if b.position.y<target.y-0.01:
		target.x = b.position.x
		target.z = b.position.z
	b.position = b.position.move_toward(target,dt*(0.86 if alt else 1.23))
	if distance(b.position,bay)<0.94 and b.position.y>=bay.y:
		pin(j,FIXED,Transform3D(Basis.IDENTITY,bay))
		latch(pn)

func step(dt: float):
	for pn in 2:
		if by_hand(pn):
			haul(pn,dt)
	var count := 0
	for j in COUNT:
		var bits := int(amount[j])
		count += (bits&1)+((bits>>1)&1)+((bits>>2)&1)+int(state[j]==FIXED)
	progress(count,COUNT*4)

func refresh():
	for j in COUNT:
		var active := state[j]==RESTING
		var dry := state[j]==FIXED
		var bits := int(amount[j])
		var foam: Node3D = rings[j]
		var flag: Node3D = marker_flags[j]
		flag.visible = bool(bits&1) and not dry
		foam.visible = active
		if active:
			foam.scale = Vector3.ONE*(0.78+0.16*sin(game.elapsed*2.86+j))
			foam.rotation.y = game.elapsed*0.43+j
		flag.position.y = 0.074*sin(2.65*game.elapsed+j*2.3)
		decals[j].visible = not dry
		decals[j].text = ("자석" if iron(j) else "고리") if bits==7 else "●" if bits else "　"
		if last_fail==j and hands_off>0:
			decals[j].text = "첨벙!"
		bunk_tags[j].outline_modulate = Color(SEA if dry else INK)
		bunk_tags[j].text = ("✓  " if dry else "")+cargo_name(j)
		for k in 2:
			var rig := j*2+k
			var locked := active and (bits&(2<<k))==0
			rigging[rig][0].visible = locked
			rigging[rig][1].visible = locked
			if locked:
				stretch(rigging[rig][1],peg(j,k)+Vector3.UP*0.41,anchor(j)+Vector3.UP*0.06)
			rigging[rig][2].text = "" if not locked or not bits else ("그물" if alt else "사슬")
	var pos := crane.bucket.position
	sight.visible = crane.operating
	scope.visible = sight.visible
	sight.position = at(pos.x,pos.z,0.126)
	scope.position = pos+Vector3.UP*0.98
	var j := crane.snare
	scope.text = ("%.1f m"%pos.y) if j<0 else ("%02d  ↑ %.1f m"%[j+1,pos.y-dims[j].y-0.26])
	cargo_guide.visible = crane.helper>=0
	if cargo_guide.visible:
		stretch(cargo_guide,hand_point(crane.helper,0),pos)

func tally(pn: int) -> String:
	var status := "    유도 중" if crane.helper==pn else ""
	return "안착 %d / %d     매듭 %d"%[state.count(FIXED),COUNT,game.work_done-state.count(FIXED)]+status

func keys(pn: int) -> String:
	if vehicle(pn):
		return "Q 받침   A·D 회전   W·S 길이   F+W·S 높이   G 자석·풀기   E 하차   R 복구"
	return super.keys(pn)

func pack_extra(f: PackedFloat32Array):
	f.append_array([lift_time,last_fail,safe_time,hands_off,crane.pendulum.x,crane.pendulum.y])

func restore_extra(f: PackedFloat32Array,k: int):
	lift_time = f[k]
	last_fail = int(f[k+1])
	safe_time = f[k+2]
	hands_off = f[k+3]
	crane.pendulum = Vector2(f[k+4],f[k+5])
