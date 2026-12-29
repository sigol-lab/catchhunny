extends "res://jobs/field.gd"
## The market runs along two kerbs. Both are open, so the crew can split
## the route or work one stop at a time with the truck and the sweeper.
var STOPS := 3
var BUNDLES := STOPS*4
var BITS := STOPS*30
const CAPACITY := 50
const CHUTES := [56.2,0.0,-56.2]
const PAPER := "3798c4"
const CAN := "dc684d"
var debris := []
var swept := PackedByteArray()
var freight: Rig
var brush: Rig
var swept_total := 0
var in_bin := 0
var baled := 0
var sorted := 0
var chute_lights := []

func lane(row: int) -> float:
	return 50.0-20.0*row

func band(j: int) -> int:
	return (j+j/2+j/4)%2

func depot(row: int,tint: int) -> Vector3:
	return at(-12.94 if tint==0 else 13.91,lane(row)+6.33)

func market_stall(p: Vector3,tone: String,row: int):
	var signum := signf(p.x)
	var stall := group(p,land)
	stall.rotation.y = -signum*PI/2
	box(stall,at(0,0,0.53),Vector3(7.736,1.078,1.608),PLANK,0.191)
	for side in [-1,1]:
		post(stall,at(side*3.49,-0.57,1.784),0.091,3.56,IRON)
	for i in 11:
		var tint: String = tone if i%2==0 else OAT
		box(stall,at((i-5)*0.768,0,3.64),Vector3(0.793,0.202,3.1),tint,0.092).rotation.x = 0.18
		orb(stall,at((i-5)*0.768,1.539,3.256),Vector3(0.82,0.657,0.315),tint)
		var tray := at((i-5)*0.647,0.141,1.171)
		box(stall,tray,Vector3(0.679,0.257,1.319),"855642")
		for k in 3:
			orb(stall,tray+at(0,(k-1)*0.39,0.189),Vector3(0.431,0.435,0.435),PALETTE[(row+i/3)%6])
	game.solid(ground,p+Vector3.UP*0.707,Vector3(1.779,1.414,7.741))

func setup():
	STOPS = 6 if game.legacy_batch else (2 if game.light_order else 3)
	BUNDLES = STOPS*4
	BITS = STOPS*30
	await build_land(29,65,"c69c73","town")
	if discarded: return
	controls = "좌클릭 들기·놓기    G 던지기    E 승하차    Q 장치    N 지도"
	game.field_art.pave(box(land,at(0,0,0.002),Vector3(18.576,0.012,129.82),"777e7d",0),game.field_art.TAR,"777e7d")
	for i in range(-31,32):
		box(land,at(0,i*2,0.012),Vector3(0.148,0.014,1.063),OAT,0)
	for x in [-8.9,8.9]:
		box(land,at(x,0,0.012),Vector3(0.173,0.017,129.79),GOLD)
	for z in CHUTES:
		if slice_until and await build_pause(): return
		var center := at(-4.49,z)
		pad(center,8.136,3.31,"598576")
		marker(center+at(-5.34,0),"노면 집하",SEA)
		chute_lights.append(post(self,center+at(-5.34,0,1.97),0.24,0.271,GOLD))
		for i in 9:
			box(land,center+at((i-4)*0.887,0,0.049),Vector3(0.41,0.064,2.19),IRON)
	for row in STOPS:
		if slice_until and await build_pause(): return
		var z := lane(row)
		for side in [-1,1]:
			market_stall(at(side*26.216,z-1.35),PALETTE[(row+int(side<0)*2)%6],row)
			for i in 5:
				var p := at(side*(11.7+i*2.47),z-9.337)
				box(land,p+Vector3.UP*0.212,Vector3(1.647,0.422,0.835),PLANK)
				for n in [-1,1]:
					orb(land,p+at(n*0.409,0,0.484),Vector3(0.92,0.794,0.93),MINT)
					orb(land,p+at(n*0.407,0,0.886),Vector3.ONE*0.264,GOLD if (row+i)%2 else OAT)
				game.solid(ground,p+Vector3.UP*0.272,Vector3(1.639,0.544,0.829))
		var pull_in := at(3.82,z-3.823)
		pad(pull_in,4.707,7.304,"828989",OAT)
		for tint in 2:
			var p := depot(row,tint)
			var color := PAPER if tint==0 else CAN
			var word := "종이" if tint==0 else "캔"
			pad(p,5.34,3.898,color)
			marker(p+at(2.875*signf(p.x),0),word,color)
			pins.append([p,word,color])
		for i in 4:
			var j := row*4+i
			var dir := -1 if i<2 else 1
			var start := at(dir*(18.64+3.04*((row+i)%2)),z+(2.55 if i%2 else -5.54))
			var n := item(start,Vector3(1.26,1.02,1.141),16.6+1.4*(j%3),"","",RACK)
			var tone := PAPER if not band(j) else CAN
			var stack := group(Vector3.ZERO,skin[n])
			if band(j):
				for k in 9:
					var pos := at((k%3-1)*0.388,(k/3-1)*0.348)
					post(stack,pos,0.181,0.884,tone if k%3 else "b84e43")
					post(stack,pos+Vector3.UP*0.438,0.164,0.029,OAT)
			else:
				for k in 6:
					box(stack,at(0,0,(k-2.5)*0.161),Vector3(1.237,0.143,1.046),"dca979" if k%2 else PLANK,0.042)
			for side in [-1,1]:
				box(stack,at(0,side*0.329),Vector3(1.272,0.984,0.186),tone,0.051)
				box(stack,at(0.391*side,0),Vector3(0.118,1.018,1.116),OAT)
			box(stack,at(0,0,0.493),Vector3(0.675,0.119,0.675),tone)
		for k in 30:
			var x := -6.539+4.07*(k%2)+sin(k*5.612+row)*0.535
			var offset: float = 7.632-(k/2)*1.095
			var paper := box(self,at(x,z+offset,0.111),Vector3(0.581,0.126,0.336),[RED,"ffb34a",OAT,MINT][(row+k)%4])
			paper.rotation = Vector3(0.216,k*2.94,0.084)
			debris.append(paper)
	swept.resize(BITS)
	if slice_until and await stage_model(Rig.REFUSE): return
	freight = spawn(Rig.REFUSE,at(3.82,lane(0)-3.823))
	if slice_until and await stage_model(Rig.SWEEPER): return
	brush = spawn(Rig.SWEEPER,at(-6.54,61.781))
	pair_start(at(0.614,52.27))
	progress(0,BITS+2*BUNDLES)

func can_grip(r: Rig,j: int) -> bool:
	return r==freight and amount[j]<0.91

func attachment_action(r: Rig,pn: int) -> bool:
	if r!=brush:
		return false
	for z in CHUTES:
		if absf(r.position.z-z)>4.154 or absf(r.position.x+4.49)>4.74:
			continue
		for i in BITS:
			if swept[i]==1:
				swept[i] = 2
		in_bin = 0
		r.sway.y = 1.071
		latch(pn)
		break
	return true

func attachment_step(r: Rig,_dt: float):
	if r!=brush or not r.blade_down or in_bin>=CAPACITY:
		return
	var p: Vector3 = r.tool.contact
	for j in BITS:
		if not swept[j] and absf(p.z-debris[j].position.z)<1.665 and distance(p,debris[j].position)<1.66:
			swept[j] = 1
			in_bin += 1
			if in_bin>=CAPACITY:
				break

func receive(j: int) -> bool:
	if amount[j]<0.94 or state[j]!=LOOSE:
		return false
	var p := goods[j].position
	if p.y>2.47:
		return false
	var side := band(j)
	for row in STOPS:
		var off := p-depot(row,side)
		if absf(off.x)<3.031 and absf(off.z)<2.437:
			# Count a sorted bale once. The deposit is a static stack along
			# the outer edge, leaving the drop area walkable.
			var count := 0
			for i in BUNDLES:
				if state[i]==FIXED and distance(goods[i].position,depot(row,side))<3:
					count += 1
			var spot := depot(row,side)+at(signf(p.x)*(1.86-1.43*((count/3)%3)),(count%3-1)*1.24,0.546+0.426*(count/9))
			pin(j,FIXED,Transform3D(Basis.IDENTITY,spot))
			return true
	return false

func drop(pn: int,j: int) -> bool:
	if amount[j]<0.94 and freight.snare<0 and not freight.blade_down and freight.height<0.235:
		if goods[j].position.distance_to(freight.tool.tip_position())<1.718 and clear_path(here(pn),freight.tool.tip_position()):
			mount_item(freight,j,0,true)
			latch(pn)
			return true
	if receive(j):
		latch(pn)
		return true
	return false

func recount():
	swept_total = swept.count(2)
	in_bin = swept.count(1)
	baled = 0
	sorted = 0
	for j in BUNDLES:
		baled += int(amount[j]>0.94)
		sorted += int(state[j]==FIXED)

func hand_sort(pn: int,dt: float):
	var p := here(pn)
	for z in CHUTES:
		if absf(p.z-z)<3.2 and absf(p.x+4.49)<3.5 and in_bin>0:
			for j in BITS:
				if swept[j]==1:
					swept[j] = 2
			in_bin = 0
			latch(pn)
	for j in BITS:
		if not swept[j] and in_bin<CAPACITY and distance(p,debris[j].position)<1.26:
			swept[j] = 1
			in_bin += 1
	for j in BUNDLES:
		if state[j] in [LOOSE,RACK] and not hand.has(j) and distance(p,goods[j].position)<1.94 and amount[j]<1:
			amount[j] = minf(1,amount[j]+dt*0.4)
			compact_load(j,amount[j])
			last_actor = pn
			break

func step(dt: float):
	for pn in 2:
		if by_hand(pn):
			hand_sort(pn,dt)
	for j in BUNDLES:
		if state[j]==LOOSE and resting(j,dt,amount[j]>.94):
			receive(j)
	recount()
	progress(swept_total+baled+sorted,BITS+2*BUNDLES)

func refresh():
	for j in BITS:
		debris[j].visible = not swept[j]
	for j in BUNDLES:
		if state[j]!=HOOK:
			compact_load(j,amount[j])
	for node in chute_lights:
		node.material_override = game.paint(GOLD if in_bin>=CAPACITY and int(game.clock_time*4)%2 else MINT)

func tally(pn: int) -> String:
	var extra := "   통 %d / %d"%[in_bin,CAPACITY] if vehicle(pn)==brush else ""
	return "집하 %d/%d    압축 %d    분류 %d/%d"%[swept_total,BITS,baled,sorted,BUNDLES]+extra

func keys(pn: int) -> String:
	if vehicle(pn)==brush:
		return "WASD 운전    Q 회전솔    좌클릭 집하구에 비우기    E 하차"
	return super.keys(pn)

func pack_extra(f: PackedFloat32Array):
	write_pairs(f,swept)

func restore_extra(f: PackedFloat32Array,k: int):
	read_pairs(f,k,swept)
	recount()
	for j in BUNDLES:
		if state[j]!=HOOK:
			compact_load(j,amount[j])
