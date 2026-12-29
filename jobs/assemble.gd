extends "res://jobs/field.gd"
## Eight dry joints per set. The notch must face the brass peg and somebody
## must take the load at the opposite clamp while the screw is seated.
var SETS := 3
const PARTS := 8
const FULL := 8
const WOODS := ["bb7045","edb778","af7451","e3965f"]
var pointers := []
var brackets := []
var heads := []
var clamps := []
var displays := []
var jacks := []
# A part can be pulled off the bench and refitted repeatedly before
# fastening. Count physical joints, including after loading an old save.
var fit: int:
	get:
		if screwed==PARTS: return PARTS
		var count := 0
		for i in mini(PARTS,state.size()):
			count += int(state[i] in [RESTING,FIXED])
		return count
var screwed := 0
var last := -1
var last_screw := -1
var loose_leg := 0
var jack_level := [0,0]
var colours := []
var pickets := []
var settle := 0.0

func board_size(i: int) -> Vector3:
	if alt:
		return [Vector3(0.23,1.12,0.23),Vector3(0.23,1.12,0.23),Vector3(1.55,0.24,1.99),Vector3(0.97,0.12,0.78)][i/2]
	return [Vector3(0.16,1.81,0.79),Vector3(1.33,0.14,0.77),Vector3(1.33,0.14,0.77),Vector3(1.33,0.14,0.77)][i/2]

func assembled(i: int) -> Vector3:
	var side := -1 if i%2==0 else 1
	if alt:
		return [at(1.34*side,-0.81,0.56),at(1.34*side,0.81,0.56),at(0.774*side,0,1.19),at(0.603*side,1.31,0.46)][i/2]
	return at(side*1.426,0,0.941) if i<2 else at(side*0.677,0,[0,0.17,0.93,1.742][i/2])

func bench(i: int) -> Vector3:
	return at((-1 if i%2==0 else 1)*1.39,(i/2-1.5)*1.09)

func stock(i: int) -> Vector3:
	var side := -1 if i%2==0 else 1
	return at(side*(19.4+(i/2)%2*2.59),[-8.07,-1.37,5.84,11.94][i/2])

func stand(idx: int) -> Vector3:
	return at((idx-3.5)*5.31,-23.3)

func quarter(i: int) -> int:
	return (i*3+1+stage+i/2+int(alt))%4

func code_letter(i: int) -> String:
	return ["A","B","C","D"][i/2]+("L" if i%2==0 else "R")

func brass(n: Node3D,z: float,height: float,tint: String) -> Node3D:
	var obj := group(at(0,z,height),n)
	post(obj,Vector3.ZERO,0.146,0.068,tint)
	box(obj,at(0,-0.157,0.012),Vector3(0.091,0.062,0.32),tint)
	for k in [-1,1]:
		box(obj,at(k*0.07,-0.273,0.012),Vector3(0.22,0.058,0.076),tint).rotation.y = k*0.81
	return obj

func model(n: Node3D,i: int,tint: String):
	var size := board_size(i)
	box(n,Vector3.ZERO,size,tint,minf(0.068,size.y*0.37))
	if i>=6 and alt:
		for k in [-1,1]:
			for t in [-1,1]:
				box(n,at(0.355*k,0.283*t,-0.221),Vector3(0.113,0.411,0.113),PLANK)
			box(n,at(k*0.34,0.33,0.22),Vector3(0.076,0.51,0.079),PLANK)
		box(n,at(0,0.33,0.494),Vector3(0.92,0.27,0.13),OAT)
	if not alt and i<2:
		for y in [-0.72,0,0.72]:
			orb(n,at(0,0.406,y),Vector3.ONE*0.084,GOLD)

func result(n: Node3D,tint: String):
	for i in PARTS:
		var part := group(assembled(i),n)
		model(part,i,tint if i%3 else PLANK)
	if not alt:
		box(n,Vector3.UP*0.94,Vector3(0.13,1.79,0.79),PLANK)
		for k in range(-3,4):
			box(n,at(k*0.31,0,0.57),Vector3(0.21,0.56,0.52),PALETTE[(k+3)%6]).rotation.z = 0.105
	else:
		for k in [-1,1]:
			post(n,at(0.617*k,0.26,1.341),0.35,0.065,OAT)
		post(n,at(0,0,1.49),0.149,0.37,SEA)
		orb(n,at(0,0,1.74),Vector3(0.51,0.29,0.46),GOLD)

func workshop():
	# A dark parquet island gives the white join marks and pale timber contrast.
	for k in 28:
		var z := (k-13.5)*1.17
		for j in 4:
			var x := (j-1.5)*11.81
			box(land,at(x,z,0.0),Vector3(11.798,0.021,1.159),["c99971","d29d77","d5a67c"][(k+j)%3],0.004)
			for nail in [-1,1]:
				orb(land,at(x+nail*5.71,z,0.012),Vector3(0.086,0.023,0.086),PLANK)
	for leg in [-1,1]:
		var n := group(at(5.14*leg,-3.93),land)
		for x in [-0.84,0.84]:
			for z in [-0.39,0.39]:
				box(n,at(x,z,0.51),Vector3(0.17,1.04,0.18),INK)
		box(n,Vector3.UP,Vector3(2.36,0.19,1.21),PLANK,0.085)
		box(n,at(0,-0.5,1.78),Vector3(2.28,1.36,0.13),SEA)
		for j in 5:
			var x := (j-2)*0.39
			box(n,at(x,-0.37,1.78),Vector3(0.093,0.74,0.084),OAT)
			box(n,at(x,-0.36,2.13),Vector3(0.31,0.2,0.22),GOLD if j%2 else RED)
		for j in 3:
			var x := (j-1)*0.46
			post(n,at(x,0.26,1.26),0.194,0.343,IRON)
			post(n,at(x,0.26,1.45),0.205,0.054,PALETTE[j])
		box(land,at(5.5*leg,0.35,0.02),Vector3(0.119,0.023,7.86),GOLD)
		for j in 9:
			var chip := at(leg*(3.39+sin(j*5.1)*0.81),-3.46+cos(j)*1.16,0.047)
			box(land,chip,Vector3(0.225,0.063,0.074),OAT,0.03).rotation.y = j*1.22
		for j in 5:
			var rack := at(leg*(6.32+j*3.4),20.88)
			for k in 3:
				box(land,rack+Vector3.UP*(0.26+0.46*k),Vector3(2.76,0.412,1.58),WOODS[(j+k)%4],0.086)
			for k in [-1,1]:
				box(land,rack+at(k*0.71,0,0.71),Vector3(0.18,1.41,1.66),IRON)
	marker(at(0,7.86),"조립대",IRON)
	for i in 5:
		var n := group(at((i-2)*6.88,-26.2),land)
		box(n,Vector3.UP*1.26,Vector3(6.72,2.52,0.33),SEA if i%2 else IRON)
		box(n,Vector3.UP*2.59,Vector3(6.83,0.27,0.54),PLANK)
		for j in range(-1,2):
			box(n,at(j*2.1,0.19,1.42),Vector3(1.76,1.62,0.16),OAT)
			box(n,at(j*2.1,0.28,1.42),Vector3(1.52,1.36,0.09),SKY)

func setup():
	SETS = 8 if game.legacy_batch else (2 if game.light_order else 3)
	await build_land(25,27,"e2c798","town")
	if discarded: return
	workshop()
	controls = "F 놓기·꾹 고정   Q 회전·받침   G 체결   E 높이   R 복구   N 지도"
	pad(Vector3.ZERO,6.02,6.78,"ba8457")
	for k in 2:
		if slice_until and await build_pause(): return
		var side := k*2-1
		marker(at(20*side,15.67),"목재실" if not alt else "가구 창고",SEA)
		var base := group(at(side*2.43,0))
		clamps.append(base)
		post(base,at(0,0,0.27),0.181,0.56,IRON)
		box(base,at(0,0,0.55),Vector3(0.54,0.17,0.24),GOLD)
		var foot := group(at(side*2.74,2.99))
		jacks.append(foot)
		foot.visible = alt
		box(foot,Vector3.UP*0.15,Vector3(0.49,0.32,0.49),IRON)
		box(foot,Vector3.UP*0.32,Vector3(0.52,0.082,0.51),RED)
		sign_at(foot,Vector3.UP*1.88,"",IRON,0.006)
		for i in 4:
			var p := at(side*23.85,7.01*i-8.34)
			for j in range(3):
				box(land,p+at(0,0,0.34+0.79*j),Vector3(0.97,0.15,5.92),PLANK)
				for t in 5:
					box(land,p+at(0,1.14*(t-2),0.72+0.79*j),Vector3(0.84,0.57,0.98),WOODS[(t+j)%4],0.068)
	for i in SETS:
		if slice_until and await build_pause(): return
		var dest := stand(i)
		pad(dest,4.78,4.25,SEA)
		var display := group(dest)
		displays.append(display)
		result(display,WOODS[i%4])
		sign_at(land,dest+at(0,-1.72,2.06),"%02d"%(i+1),SEA)
	pins.append([at(0,-23.3),"전시대",SEA])
	pins.append([Vector3.ZERO,"조립대",PLANK])
	for i in PARTS:
		if slice_until and await build_pause(): return
		var sz := board_size(i)
		var j := item(stock(i),sz,9.4+float(i%4), "", "",RACK)
		model(skin[j],i,WOODS[j/2])
		sign_at(skin[j],at(0,0,sz.y/2+0.48),code_letter(i),INK,0.0062)
		brass(skin[j],0,sz.y/2+0.03,GOLD)
		var m := group(bench(i))
		brackets.append(m)
		box(m,at(0,0,0.091),Vector3(0.94,0.085,0.89),IRON)
		sign_at(m,at(0,0.02,0.57),code_letter(i),IRON,0.0059)
		pointers.append(brass(m,0,0.15,OAT))
		heads.append(post(m,at(0,0,0.16),0.26,0.23,SEA))
		pad(stock(i),2.5,2.9,"c3935a")
	var sz := Vector3(3.12,1.37,2.52) if alt else Vector3(3.11,1.84,0.91)
	var j := item(Vector3.ZERO,sz,38,"","",STOWED)
	result(group(Vector3.DOWN*(sz.y*0.5),skin[j]),"eaa667")
	pair_start(at(0,4.51),1.43)
	begin_set(0)
	progress(0,SETS*9)

func begin_set(idx: int):
	stage = idx
	screwed = 0
	last = -1
	last_screw = -1
	jack_level = [0,0]
	for i in PARTS:
		pin(i,RACK,start_pose[i])
	store(FULL)

func shim(k: int) -> int:
	return (stage+2*k+1)%3

func level() -> bool:
	return not alt or (jack_level[0]==shim(0) and jack_level[1]==shim(1))

func clamped(pn: int) -> bool:
	return absf(here(pn).x)>1.29 and absf(here(pn).x)<3.65 and absf(here(pn).z)<3.53 and game.acting[pn] and hand[pn]<0

func join(i: int):
	if state[i]!=RESTING:
		return
	state[i] = FIXED
	screwed += 1
	last_screw = i
	progress(stage*9+screwed,SETS*9)
	if screwed==PARTS:
		for k in PARTS:
			store(k)
		pin(FULL,RACK,start_pose[FULL])
	latch()

func custom(pn: int,key: String) -> bool:
	if hand[pn]>=0:
		return false
	var other := 1-pn
	if key=="strap" and alt:
		for k in 2:
			if distance(here(pn),jacks[k].position)<1.36:
				jack_level[k] = (jack_level[k]+1)%3
				latch(pn)
				return true
	if key=="punch" and screwed<PARTS and distance(here(pn),Vector3.ZERO)<4.02:
		var j := -1
		var best := 1.91
		for i in PARTS:
			if state[i]==RESTING and distance(here(pn),bench(i))<best:
				best = distance(here(pn),bench(i))
				j = i
		if j>=0 and clamped(other) and here(other).x*here(pn).x<0 and level():
			join(j)
			game.punch[pn] = 0.5
			last_actor = pn
		return true
	if key=="grab" and screwed<PARTS and distance(here(pn),Vector3.ZERO)<3.88:
		if nearest(pn)<0:
			return true
	return false

func recover(pn: int):
	if hand[pn]<0 and last_screw>=0 and screwed<PARTS and distance(here(pn),bench(last_screw))<1.61:
		state[last_screw] = RESTING
		screwed -= 1
		last_screw = -1
		progress(stage*9+screwed,SETS*9)
		latch(pn)
		return
	super.recover(pn)

func drop(pn: int,i: int) -> bool:
	if i==FULL:
		var box_on_stand := distance(goods[i].position,stand(stage))<1.62
		if box_on_stand and absf(goods[i].basis.x.x)>0.84 and goods[i].basis.y.y>0.82:
			store(i)
			progress((stage+1)*9,SETS*9)
			latch(pn)
			if stage<SETS-1:
				begin_set(stage+1)
			return true
		return false
	if distance(goods[i].position,bench(i))>1.34:
		return false
	var angle_error := wrapf(goods[i].rotation.y-quarter(i)*PI/2,-PI,PI)
	if absf(angle_error)>0.28:
		return false
	pin(i,RESTING,Transform3D(Basis.IDENTITY,assembled(i)))
	last = i
	latch(pn)
	return true

func step(_dt: float):
	loose_leg = int(not level())

func refresh():
	for i in SETS:
		displays[i].visible = i<stage or (i==stage and game.work_done==9*SETS)
	for k in 2:
		clamps[k].get_child(1).rotation.y = 1.46 if clamped(0) or clamped(1) else 0
		if alt:
			jacks[k].get_child(1).position.y = 0.29+jack_level[k]*0.086
			jacks[k].get_child(2).text = ["−","·","+"][1+signi(shim(k)-jack_level[k])]
	for i in PARTS:
		brackets[i].visible = screwed!=PARTS
		pointers[i].rotation.y = quarter(i)*PI*0.5
		pointers[i].visible = state[i]!=FIXED
		heads[i].visible = state[i]==FIXED

func tally(_pn: int) -> String:
	return "전시 %02d / %d     맞춤 %d    체결 %d"%[game.work_done/9,SETS,fit,screwed]+("    수평" if level() else "    기울어짐")

func pack_extra(f: PackedFloat32Array):
	f.append_array([fit,screwed,last,last_screw,jack_level[0],jack_level[1]])

func restore_extra(f: PackedFloat32Array,k: int):
	stage = mini(stage,SETS-1)
	# f[k] remains reserved for older clients. Rebuild fit from the parts.
	screwed = clampi(int(f[k+1]),0,PARTS)
	last = clampi(int(f[k+2]),-1,7)
	last_screw = clampi(int(f[k+3]),-1,7)
	jack_level = [clampi(int(f[k+4]),0,2),clampi(int(f[k+5]),0,2)]
