extends "res://jobs/field.gd"
## A dual-material weighbridge. Machinery on opposite sides of the road
## loads pairs into the same body. Tip and release over the active grate.
var PAIRS := 10
const LOAD := 28.0
const FINISH := -38.0
const CODES := ["A","B"]
const STEEL := "77919b"
var picker: Rig
var loader: Rig
var dump: Rig
var scales := []
var batches := []
var lights := []
var count := 0
var platforms := []
var teeth := []

func mill(index: int) -> Vector3:
	return at(-7.43 if index==0 else 7.43,FINISH+6.3)

func ticket(k: int) -> int:
	return [0,1,1,0,1,0,0,1,0,1][mini(k,PAIRS-1)]

func hopper(j: int) -> Vector3:
	var k := j/2
	if j%2==0:
		return at(-14.72-fposmod(k*3.37,6.24),LOAD+1.435) # Keep both grips clear of the parked loader.
	var arm := 2.972+fposmod(k*1.738,2.362)
	var angle := 0.45+fposmod(0.834*k+0.612,1.159)
	return at(4.29+sin(angle)*arm,LOAD+0.827+cos(angle)*arm)

func material(n: Node3D,engine: bool,tint: String):
	if engine:
		box(n,Vector3.ZERO,Vector3(1.534,0.515,1.038),STEEL)
		for side in [-1,1]:
			var bank := group(at(0,0.269*side,0.195),n)
			bank.rotation.x = 0.615*side
			box(bank,Vector3.ZERO,Vector3(1.557,0.423,0.413),INK)
			box(bank,Vector3.UP*0.166,Vector3(1.585,0.164,0.455),tint)
			for k in range(-1,2):
				post(bank,at(0.479*k,0,0.247),0.081,0.106,STEEL)
		post(n,at(0.793,0,0),0.316,0.144,IRON).rotation.z = PI/2
		post(n,at(0.881,0,0),0.143,0.158,GOLD).rotation.z = PI/2
		box(n,Vector3.DOWN*0.332,Vector3(1.881,0.164,1.158),PLANK)
	else:
		for k in 3:
			var p := at((k-1)*0.352,0,-0.02)
			box(n,p,Vector3(0.348,0.74,1.854),PLANK if k!=1 else "915434",0.045)
			for end in [-1,1]:
				box(n,p+at(0,0.953*end),Vector3(0.278,0.589,0.068),OAT)
		for end in [-1,1]:
			box(n,at(0,0.59*end),Vector3(1.116,0.794,0.127),tint)

func setup():
	if game.light_order:
		PAIRS = 5
	await build_land(38,51,"aba081")
	if discarded: return
	controls = "E 승하차    Q 장치    좌클릭 작업    R 근처 짐 회수    N 지도"
	game.field_art.pave(box(land,at(0,-2.5,0.006),Vector3(20.3,0.016,93.63),"757977",0),game.field_art.TAR,"757977")
	for i in range(-11,10):
		box(land,at(0,4*i,0.021),Vector3(0.211,0.019,2.64),OAT)
		for side in [-1,1]:
			box(land,at(side*9.789,4*i,0.017),Vector3(0.217,0.016,3.92),GOLD)
	# Fork in the road. There is enough clearance to turn a loaded truck
	# and to back in, as well as to drive nose-first.
	for side in [-1,1]:
		if slice_until and await build_pause(): return
		for z in [12.8,1.2,-14.63]:
			var off: float = side*(8.537 if z>0 else 9.173)
			block(at(off,z,0.452),Vector3(3.912,0.905,1.853),IRON)
			for i in range(-2,3):
				box(land,at(off+i*0.751,z,0.51),Vector3(0.442,0.898,1.945),GOLD,0.083).rotation.z = -0.241
		for z in range(-42,17,9):
			var scrap := group(at(20.12*side,z),land)
			box(scrap,at(0,0,0.371),Vector3(6.57,0.743,3.592),IRON)
			for i in 3:
				var pos := at(side*0.24*(i%2),0.299*(i%2),1.121+0.906*i)
				box(scrap,pos,Vector3(5.24,0.684,2.68),PALETTE[absi(i+z)%6],0.24)
				box(scrap,pos+at(-0.263,0,0.357),Vector3(3.319,0.394,2.335),"50566a",0.175)
				for k in [-1,1]:
					post(scrap,pos+at(k*1.719,0,-0.174),0.365,2.791,INK).rotation.x = PI/2
			game.solid(ground,scrap.position+Vector3.UP*1.85,Vector3(6.427,3.71,3.628))
		var index := 0 if side<0 else 1
		var grade := mill(index)
		var tone: String = PALETTE[index]
		pad(grade,7.405,8.34,tone)
		var intake := group(grade)
		platforms.append(intake)
		for n in range(-5,6):
			box(intake,at(n*0.57,0,0.061),Vector3(0.334,0.098,6.937),IRON)
		marker(grade+at(side*4.465,0),CODES[index]+" 하역",tone,2.173)
		lights.append(orb(self,grade+at(side*4.465,0,2.936),Vector3.ONE*0.849,GOLD))
		for n in 5:
			box(land,grade+at(0,5.669+n*1.224,0.042),Vector3(4.481,0.026,0.513),tone,0)
		for n in 3:
			var p := at(31.1*side,19.04+n*8.913)
			shack(p,-side*PI/2,"a9957e",tone)
	pad(at(0,LOAD),3.72,7.237,"747b84")
	pad(at(4.29,LOAD),3.747,7.265,"897763")
	pad(at(-17.348,LOAD+1.435),26.277,3.736,"a49586")
	for i in range(9):
		var p := at(-14.617-1.271*i,LOAD+1.435,0.03)
		var drum := post(self,p,0.161,2.56,IRON)
		drum.rotation.x = PI/2
		teeth.append(drum)
	for i in range(13):
		box(land,at(-12.664-i*1.143,LOAD+3.249,0.111),Vector3(0.528,0.181,0.396),GOLD)
	for k in 2:
		var center := at(-24.18 if not k else 13.271,LOAD+7.47)
		pad(center,7.15,4.242,"aa835c")
		marker(center+at(0,2.714),"중고 엔진" if k==0 else "폐목재",IRON if not k else PLANK)
	for j in 2*PAIRS:
		if slice_until and await build_pause(): return
		var steel := j%2==0
		var shape := Vector3(1.858,0.828,1.152) if steel else Vector3(1.86,0.796,1.11)
		var n := item(hopper(j),shape,62 if steel else 47,"","",RACK if j<2 else STOWED)
		var tint: String = PALETTE[ticket(j/2)]
		start_pose[n] = goods[n].transform
		var model := group(Vector3.ZERO,skin[n])
		if not steel:
			model.rotation.y = -PI/2
		material(model,steel,tint)
		var offset := at(-25.701 if steel else 12.034,LOAD+6.743)
		var unit := group(offset+at(j/2%3*1.82,0,0.533+j/6*0.917))
		material(unit,steel,tint)
		batches.append(unit)
	if slice_until and await stage_model(Rig.TIPPER): return
	dump = spawn(Rig.TIPPER,at(0,LOAD))
	if slice_until and await stage_model(Rig.LOGGER): return
	picker = spawn(Rig.LOGGER,at(4.29,LOAD))
	if slice_until and await stage_model(Rig.LOADER): return
	loader = spawn(Rig.LOADER,at(-27.817,LOAD+1.435),-PI/2)
	marker(at(-4.18,LOAD-5.68),"검수대",SEA)
	pins.append([dump.position,"검수대",SEA])
	for i in 2:
		var p := at(-5.146+2.042*i,LOAD-5.68,2.27)
		scales.append(orb(self,p,Vector3.ONE*0.544,INK))
		sign_at(land,p+Vector3.UP*0.541,CODES[i])
	pair_start(at(-7.6,37.691),4.368)
	progress(0,PAIRS*4)

func can_grip(r: Rig,j: int) -> bool:
	return stage<=j/2 and j/2<=stage+1 and r in [loader,picker]

func fit_slot(r: Rig,j: int) -> int:
	if j/2!=stage:
		return -1
	return super.fit_slot(r,j)

func can_carry(pn: int,j: int) -> bool:
	return state[j]!=CARGO and super.can_carry(pn,j)

func recover(pn: int):
	var j := nearest(pn)
	if j>=0 and state[j]==LOOSE and not hand.has(j):
		return_item(j)
		latch(pn)
		return
	super.recover(pn)

func drive_delivery(j: int,dt: float):
	var b := goods[j]
	if state[j]==HOOK:
		amount[j] = 0.3
	elif state[j]==CARGO:
		amount[j] = 0.6
	elif state[j]==LOOSE:
		var arrival := mill(ticket(stage))
		var off := b.position-arrival
		if resting(j,dt,b.position.y<1.96 and absf(off.x)<3.86 and absf(off.z)<4.47):
			var target := arrival+at(signf(arrival.x)*(5.68+1.28*(stage%3)),(j%2-0.5)*3.11,0.464)
			target.y += 0.898*(stage/3)
			amount[j] = 1
			pin(j,FIXED,Transform3D(Basis(Vector3.UP,PI/2),target))
			latch()

func step(dt: float):
	if stage<PAIRS:
		drive_delivery(2*stage,dt)
		drive_delivery(2*stage+1,dt)
		# Stage the next pair while the other operator is on the road.
		if stage+1<PAIRS and amount[2*stage]>=0.5 and amount[2*stage+1]>=0.5:
			for i in range(stage*2+2,stage*2+4):
				if state[i]==STOWED:
					return_item(i)
		if state[2*stage]==FIXED and state[2*stage+1]==FIXED:
			stage += 1
	count = 0
	for j in goods.size():
		count += int(amount[j]>0.5)+int(state[j]==FIXED)
	progress(count,4*PAIRS)

func refresh():
	for i in 2:
		var lit := stage<PAIRS and ticket(stage)==i
		var shade_now = game.paint("ffec63" if lit else INK)
		lights[i].material_override = shade_now
		scales[i].material_override = shade_now
		platforms[i].position.y = 0.025*(1.0+sin(game.elapsed*4)) if lit else 0.0
	for j in goods.size():
		batches[j].visible = state[j]==STOWED
	for i in teeth.size():
		teeth[i].material_override = game.paint(GOLD if (int(game.elapsed*6)+i)%9==0 else IRON)

func tally(_pn: int) -> String:
	var name: String = CODES[ticket(stage)]+" 하역장" if stage<PAIRS else "반출 완료"
	return "%s    %d/%d쌍    적재 %d/2"%[name,stage,PAIRS,cargo_count(dump)]
