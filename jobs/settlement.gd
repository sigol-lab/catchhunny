extends "res://jobs/outdoor.gd"
## The landing and the homes share an unobstructed carriageway. Each goods
## type fits the same sockets on all three plots. Two reversible roller
## tables and six mechanical treadles are usable without a particular kit.
const NAMES := ["파란 집","밀물 빵집","남쪽 등대"]
const CARGO_TYPES := ["작은 냉장고","식탁","이불 꾸러미","조리대","축전기"]
const SIZES := [Vector3(1.44,1.92,1.18),Vector3(2.38,1.17,1.33),Vector3(1.67,.93,1.08),Vector3(2.26,1.26,1.29),Vector3(1.38,1.16,1.16)]
const WEIGHTS := [53.8,47.8,17.6,51.4,26.7]
const PAINT := ["58b6cc","f3bc4c","f17d66"]
const TONES := ["85c6ce","d3a36f","b189be","dc7d54","5d8f81"]
const LINES := [-11.6,0.,11.6]
const TURNS := [7,0,1]
const STEP_SIZE := PI*.25
const PLATE := -53.14
const BELT := [-5.8,5.8]
const LENGTH := 21.
var aims := [2,5,6]
var next_turn := [0.,0.,0.]
var phase := [0.,0.,0.]
var current := [2.,5.,6.]
var found := 0
var pressure := 0
var drives := [1,1]
var reverse_after := [0.,0.]
var latches := []
var racks := []
var needles := []
var lights := []
var beams := []
var homes := []
var readings := []
var tracks := []
var switches := []
var elapsed_belt := 0.
var started := -1

func source(j: int) -> Vector3:
	return at(LINES[j/5],25.4+6.29*(j%5))

func goal(j: int) -> Vector3:
	return at(LINES[j/5],-46.16+5.72*(j%5))

func lens_q(i: int) -> Vector3:
	return at(LINES[i],-56.5,3.26)

func buoy(i: int) -> Vector3:
	return lens_q(i)+Vector3.FORWARD.rotated(Vector3.UP,-STEP_SIZE*TURNS[i])*7.02

func selector(i: int) -> Vector3:
	return at(LINES[i],-55.28)

func treadle(i: int,side: int) -> Vector3:
	return at(LINES[i]+2.74*side,PLATE)

func lever(i: int) -> Vector3:
	return at(BELT[i]+(-1 if i==0 else 1)*2.17,18.9)

func setup():
	await foundation("e2c095","town")
	if discarded: return
	controls = "좌클릭  옮기기 · 신호등 · 이송 방향     R  바로 세우기"
	placard(at(-4.34,57.98),"달조개섬    첫 이사",SEA,5.6)
	for i in 3:
		make_beacon(i)
		placard(at(LINES[i]+3.48,-47.9),NAMES[i],PAINT[i],3.16)
		for n in 12:
			box(land,at(LINES[i],-43.+n*8.3,.012),Vector3(4.91,.018,8.281),"d4aa7e" if n%2 else "d7b68b",.008)
	for i in 2:
		make_table(i)
		var side := -1 if i==0 else 1
		for n in 5:
			game.tree(at(side*19.56,-24.+n*13.61),land)
			box(land,at(side*19.56,-24.+n*13.61,.19),Vector3(2.67,.38,2.67),OAK,.164)
		for z in [-43.56,-31.83,41.3]:
			shack(at(18.63*side,z),-side*PI*.5,OAT,PAINT[i])
	for j in COUNT:
		var k := j%5
		item(source(j),SIZES[k],WEIGHTS[k],"",CARGO_TYPES[k],RACK)
		furnish(skin[j],k)
		game.batch_props(skin[j])
		station(goal(j),k,CARGO_TYPES[k],TONES[k],1.645,4.036,3.38)
	progress(0,COUNT+3)
	refresh()

func furnish(n: Node3D,k: int):
	var t: String = TONES[k]
	match k:
		0:
			box(n,Vector3.ZERO,SIZES[0]*.979,INK,.2)
			for j in 2:
				box(n,at(0,.045,-.365 if not j else .599),Vector3(1.438,1.176 if not j else .681,1.096),t,.153)
				post(n,at(-.52,.621,.58 if j else -.06),.053,.447,OAT)
			box(n,at(.33,.603,.717),Vector3(.43,.062,.053),OAT)
		1:
			for x in [-1,1]:
				for z in [-1,1]:
					post(n,at(.885*x,.413*z,-.094),.09,.982,OAK)
					post(n,at(.885*x,.413*z,-.478),.098,.163,INK)
			box(n,Vector3.UP*.453,Vector3(2.375,.255,1.32),t,.117)
			box(n,Vector3.UP*.318,Vector3(2.101,.16,1.056),OAK)
		2:
			for y in 3:
				box(n,Vector3.UP*(y-1)*.279,Vector3(1.67,.341,1.069),OAT if y==1 else t,.16)
			for side in [-1,1]:
				box(n,Vector3.RIGHT*side*.435,Vector3(.131,.93,1.108),GOLD)
		3:
			box(n,Vector3.DOWN*.059,Vector3(2.22,1.101,1.25),t,.123)
			box(n,Vector3.UP*.506,Vector3(2.258,.155,1.284),OAT,.038)
			for x in [-1,1]:
				post(n,at(.454*x,0,.594),.42,.071,INK)
				box(n,at(x*.519,.624,-.181),Vector3(.949,.652,.055),OAK)
				orb(n,at(x*.228,.674,.03),Vector3.ONE*.117,GOLD)
		4:
			box(n,Vector3.DOWN*.085,Vector3(1.355,.932,1.116),t,.121)
			box(n,Vector3.UP*.358,Vector3(1.389,.163,1.142),INK,.067)
			for x in [-1,1]:
				post(n,at(x*.406,0,.457),.17,.226,RED if x>0 else SKY)
				box(n,at(x*.406,.561,.04),Vector3(.29,.071,.039),OAT)
			box(n,at(.406,.564,.04),Vector3(.074,.286,.041),OAT)

func make_table(i: int):
	var x: float = BELT[i]
	box(land,at(x,0,.04),Vector3(2.89,.072,LENGTH*2),INK,.034)
	# The tread is almost flush so unsupported crates can slide onto it.
	for side in [-1.,1.]:
		box(land,at(x+side*1.351,0,.076),Vector3(.139,.054,LENGTH*2),GOLD)
	var tread := group(at(x,0))
	tracks.append(tread)
	for k in 26:
		var q := at(0,k*1.55-20.1,.087)
		for side in [-1.,1.]:
			var strip := box(tread,q+Vector3.RIGHT*side*.418,Vector3(.984,.039,.155),OAT,.017)
			strip.rotation.y = -.461*side
	game.batch_props(tread)
	var mount := lever(i)
	block(mount+Vector3.UP*.49,Vector3(.415,.976,.512),INK,.06)
	var handle := group(mount+Vector3.UP)
	box(handle,Vector3.UP*.196,Vector3(.125,.414,.129),STONE)
	post(handle,Vector3.UP*.439,.094,.627,RED).rotation.z = PI*.5
	switches.append(handle)
	sign_at(land,mount+Vector3.UP*1.84,"이송 방향",SEA,.0056)

func make_beacon(i: int):
	var q := lens_q(i)
	var paint: String = PAINT[i]
	var target := buoy(i)
	for base in [q,target]:
		game.solid(ground,base-Vector3.UP*1.276,Vector3(1.011,4.076,1.011))
		post(land,base-Vector3.UP*1.764,.436,3.082,OAT)
		post(land,base-Vector3.UP*3.013,.811,.5,STONE)
		for j in 3: post(land,base-Vector3.UP*(.667+j*.842),.45,.289,paint)
		post(land,base+Vector3.UP*.796,1.095,.175,paint)
		orb(land,base+Vector3.UP*.866,Vector3(1.683,.646,1.683),paint)
	post(land,q-Vector3.UP*.574,1.072,.258,INK)
	var motor := group(q)
	needles.append(motor)
	post(motor,Vector3.ZERO,.692,.998,INK)
	var eye := post(motor,Vector3.FORWARD*.654,.456,.688,GOLD)
	eye.rotation.x = PI*.5
	var bulb := orb(motor,Vector3.FORWARD*.982,Vector3(.779,.779,.269),OAT)
	lights.append(bulb)
	var receiver := orb(land,target,Vector3.ONE*1.351,OAT)
	homes.append(receiver)
	var beam := cord(self,GOLD,.129)
	beams.append(beam)
	var board := selector(i)
	block(board+Vector3.UP*.518,Vector3(1.452,1.036,.61),paint,.132)
	box(land,board+Vector3.UP*1.036,Vector3(1.469,.131,.644),INK)
	var dial := group(board+Vector3.UP*1.18)
	orb(dial,Vector3.FORWARD*.343,Vector3.ONE*.221,GOLD)
	box(dial,Vector3.ZERO,Vector3(.141,.121,.717),OAT)
	racks.append(dial)
	readings.append(sign_at(self,board+Vector3.UP*1.871,NAMES[i],INK,.00643))
	for side in [-1,1]:
		switch_pad(treadle(i,side),"왼쪽" if side<0 else "오른쪽",paint)
	var n := group(q)
	latches.append(n)
	for sign0 in [-1,1]:
		swag(n,at(.08*sign0,0,1.44),at(4.76*sign0,0,.41),GOLD,9,.54,true)
	game.batch_props(n)

func custom(p: int,key: String) -> bool:
	if hand[p]>=0 or key not in ["grab","strap"]: return false
	for i in 3:
		if distance(here(p),selector(i))<2.06:
			spin(i,1,p)
			return true
	for i in 2:
		if distance(here(p),lever(i))<1.71:
			if reverse_after[i]<=0.:
				drives[i] *= -1
				reverse_after[i] = .46
				latch(p)
			return true
	return false

func spin(i: int,sign0: int,actor_id: int):
	if (found&(1<<i)) or next_turn[i]>0.: return
	next_turn[i] = .48
	aims[i] = posmod(aims[i]+sign0,8)
	latch(actor_id)

func transport(j: int):
	if state[j]!=LOOSE or hand.has(j): return
	var b := goods[j]
	var pos := b.position
	if absf(pos.z)>LENGTH or pos.y>dims[j].y*.5+.234 or pos.y<0.: return
	for i in 2:
		var off: float = BELT[i]-pos.x
		if absf(off)>1.28: continue
		var vel := b.linear_velocity
		var drag := Vector3(off*4.6-vel.x*2.6,0,(-drives[i]*4.39-vel.z)*4.76)
		b.apply_central_force(drag.limit_length(11.15)*b.mass)

func amount_home(i: int) -> int:
	var count := 0
	for j in 5:
		if occupant[i*5+j]>=0: count += 1
	return count

func run_lens(i: int,dt: float):
	next_turn[i] = maxf(0.,next_turn[i]-dt)
	var direction := 0
	for side in 2:
		var bit := 1<<(2*i+side)
		var offset := 2*side-1
		if pressed_on(treadle(i,offset)):
			if not pressure&bit: direction += offset
			pressure |= bit
		else: pressure &= ~bit
	if direction!=0: spin(i,direction,last_actor)
	var delta := wrapf(aims[i]-current[i],-4.,4.)
	current[i] = fposmod(current[i]+clampf(delta,-dt*3.15,dt*3.15),8.)
	if found&(1<<i): return
	var connected := amount_home(i)==5 and absf(wrapf(current[i]-TURNS[i],-4.,4.))<.067
	phase[i] = clampf(phase[i]+dt*(1. if connected else -2.33),0.,1.2)
	if phase[i]>=1.2:
		found |= 1<<i
		scatter(buoy(i),i)
		latch(last_actor)

func recount():
	progress(placements+(found&1)+((found>>1)&1)+((found>>2)&1),COUNT+3)

func step(dt: float):
	for i in 2: reverse_after[i] = maxf(0.,reverse_after[i]-dt)
	for j in COUNT: transport(j)
	settle(dt)
	for i in 3: run_lens(i,dt)
	recount()

func refresh():
	super.refresh()
	if occupant.size()!=COUNT: return
	display_switches(pressure)
	var status := found
	for i in 3:
		if amount_home(i)==5: status |= 1<<(3+i)
	for i in 3:
		var on := bool(found&(1<<i))
		var count := amount_home(i)
		var angle: float = -STEP_SIZE*current[i]
		needles[i].rotation.y = angle
		racks[i].rotation.y = angle
		latches[i].visible = on
		var caption: String = NAMES[i]+("  ·  입주" if on else "  ·  신호" if count==5 else "  %d/5"%count)
		if readings[i].text!=caption: readings[i].text = caption
		if started!=status:
			lights[i].material_override = game.lens("fff1bb" if count==5 else "867c6c",2.1 if count==5 else .04)
			homes[i].material_override = game.lens("7dffc9" if on else PAINT[i],1.98 if on else .47)
		beams[i].visible = count==5
		if count==5:
			var v := Vector3.FORWARD.rotated(Vector3.UP,angle)
			stretch(beams[i],lens_q(i)+v,lens_q(i)+v*6.53)
	for i in 2: switches[i].rotation.x = -.614*drives[i]
	started = status

func animate(dt: float):
	super.animate(dt)
	elapsed_belt = fposmod(elapsed_belt+dt*2.58,1.55)
	for i in tracks.size():
		tracks[i].rotation.y = PI if drives[i]<0 else 0.
		tracks[i].position.z = (.65-elapsed_belt)*drives[i]

func tally(_p: int) -> String:
	return "살림 %d/%d   ·   뱃길 신호 %d/3"%[carried(),needed(),completed-carried()]

func pack_extra(f: PackedFloat32Array):
	super.pack_extra(f)
	f.append_array([found,pressure,drives[0],drives[1],reverse_after[0],reverse_after[1]])
	for i in 3: f.append_array([aims[i],current[i],phase[i],next_turn[i]])

func restore_extra(f: PackedFloat32Array,k: int):
	super.restore_extra(f,k)
	found = int(f[k+4])&7
	pressure = int(f[k+5])&63
	for i in 2:
		drives[i] = 1 if f[k+6+i]>=0. else -1
		reverse_after[i] = clampf(f[k+8+i],.0,.46)
	for i in 3:
		var off := k+10+4*i
		aims[i] = int(f[off])&7
		current[i] = clampf(f[off+1],.0,8.)
		phase[i] = clampf(f[off+2],0.,1.201)
		next_turn[i] = clampf(f[off+3],0.,.481)
		if amount_home(i)<5: found &= ~(1<<i)
	recount()
