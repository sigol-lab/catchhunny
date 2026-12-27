extends "res://jobs/events.gd"
## Each cake has a turntable, a refillable flavour canister and a top tier.
## Delivery order is free. Escaped cream is renewable. Gravity and braking
## affect sliding toppers while the rigid box remains the only collision.
const COUNT := 12
const BERRY := ["c8485a","a46039","69a455","7051ab"]
const ICING := ["ffb7bd","d99462","b0cf82","bfa6e7"]
const FLAVOUR := ["딸기","초코","멜론","포도"]
const PIECE := ["시트","크림","윗단"]
const SIZES := [Vector3(2.38,1.08,2.38),Vector3(.79,1.06,.72),Vector3(1.39,1.05,1.39)]
const COLD := [Vector3(-13.2,0,2),Vector3(13.2,0,-2),Vector3(0,0,21.75),Vector3(0,0,-27.)]
var slant := PackedVector2Array()
var wobble := PackedVector2Array()
var previous := PackedVector3Array()
var caps := []
var cream := []
var edge_lights := []
var tops := []
var tips := []
var covered := [0.,0.,0.,0.]
var touch := [0.,0.,0.,0.]
var complete_bits := 0
var visible_bits := -1
var status_cache := ["","","",""]
var rollers := []

func stock_material(j: int) -> int:
	return Flotation.METAL if j%3==1 else Flotation.FOAM if j%3==2 else Flotation.TIMBER

func source(j: int) -> Vector3:
	return at((j/3-1.5)*8.7,31.3+8.51*(j%3))

func booth(i: int) -> Vector3:
	return at((i-1.5)*9.35,-41.7+(6. if i%2 else 0.))

func setup():
	await foundation("ecc89c","town")
	if discarded: return
	controls = "좌클릭  옮기기    Q  케이크 돌리기"
	placard(at(-6.,55.),"산딸기 제과점  ·  생일 배송",BERRY[0],6.19)
	slant.resize(COUNT)
	wobble.resize(COUNT)
	previous.resize(COUNT)
	for k in 3:
		var z := (k-1)*13.3
		if k==1:
			block(at(0,z,.599),Vector3(10.4,1.2,.96),"be826c")
			swag(land,at(-5.,z,1.42),at(5.,z,1.42),BERRY[0],18,.446)
		else:
			for side in [-1,1]:
				block(at(side*14.5,z,.673),Vector3(16.48,1.34,1.24),"bf8467")
				for m in 5: orb(land,at(side*(7.64+2.92*m),z,1.63),Vector3(1.82,1.08,1.42),"78a360")
	for spot in COLD:
		pad(spot,5.23,4.84,"79bbc2")
		for side in [-1,1]:
			post(land,spot+at(side*2.47,0,1.83),.111,3.66,SKY)
			orb(land,spot+at(side*2.47,0,3.64),Vector3.ONE*.276,OAT)
		swag(land,spot+at(-2.47,0,3.66),spot+at(2.47,0,3.66),OAT)
		sign_at(land,spot+Vector3.UP*3.12,"냉장 · 모양 수선",SEA,.007)
	for i in 4:
		var p := booth(i)
		var tone: String = BERRY[i]
		for side in [-1,1]:
			post(land,p+at(3.92*side,-3.5,2.423),.119,4.846,PLANK)
			post(land,p+at(3.92*side,1.33,2.423),.101,4.846,PLANK)
		for k in 11:
			var pos := p+at((k-5)*.761,-1.21,4.77)
			box(land,pos,Vector3(.766,.171,5.91),ICING[i] if k%2 else OAT).rotation.x = .068
			orb(land,pos+at(0,2.9,-.264),Vector3(.77,.534,.159),OAT if k%2 else ICING[i])
		var hint := sign_at(self,p+at(0,1.74,3.951),FLAVOUR[i],tone,.0073)
		tips.append(hint)
		switch_pad(p+Vector3.BACK*3.9,"돌림판",tone)
		var rim := post(self,p+Vector3.UP*.067,1.484,.103,tone)
		edge_lights.append(rim)
		var tray := group(p+Vector3.UP*1.167)
		rollers.append(tray)
		for j in 12:
			var a := j*PI/6.
			orb(tray,at(cos(a)*.873,sin(a)*.873,.037),Vector3(.472,.184,.463),ICING[i])
		tray.hide()
		var candles := group(p+Vector3.UP*2.11)
		tops.append(candles)
		for k in 5:
			var a := k*TAU/5.
			var loc := at(cos(a)*.284,sin(a)*.284,.081)
			post(candles,loc,.042,.339,ICING[i])
			orb(candles,loc+Vector3.UP*.24,Vector3(.088,.181,.088),GOLD).material_override = game.lens("ffc565",3.)
		candles.hide()
		for k in 3:
			if slice_until and await build_pause(): return
			var j := i*3+k
			item(source(j),SIZES[k],[47.,14.,21.][k],"",FLAVOUR[i]+" "+PIECE[k],RACK)
			amount[j] = 1.
			sensitive[j] = true
			goods[j].center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
			goods[j].center_of_mass = Vector3.DOWN*.084
			build_cake(j)
			var spot := p if not k else p+at(-2.54 if k==1 else 2.54,2.)
			pad(source(j),3.41,3.41,ICING[i],tone)
			slot_tag(spot,FLAVOUR[i]+" "+PIECE[k],tone,3.18 if not k else 2.05,3.12 if not k else 2.16,1.7 if not k else 1.5)
	progress(0,COUNT+4)

func build_cake(j: int):
	var k := j%3
	var i := j/3
	var n: Node3D = skin[j]
	if k==1:
		post(n,Vector3.DOWN*.047,.36,.94,ICING[i])
		post(n,Vector3.UP*.411,.379,.115,IRON)
		post(n,Vector3.UP*.48,.097,.116,BERRY[i])
		for z in [-1,1]:
			box(n,at(0,.338*z,.012),Vector3(.329,.469,.054),OAT)
			orb(n,at(0,.391*z,.064),Vector3.ONE*.184,BERRY[i])
		caps.append(null)
		cream.append(null)
		return
	var r := 1.12 if not k else .659
	post(n,Vector3.DOWN*.463,r*1.056,.111,"b07e51")
	post(n,Vector3.DOWN*.126,r*.962,.619,"dc985d")
	post(n,Vector3.DOWN*.11,r,.193,ICING[i])
	for s in [-1,1]: post(n,Vector3.DOWN*.11+Vector3.UP*s*.109,r*.99,.064,OAT)
	var topping := group(Vector3.UP*.243,n)
	caps.append(topping)
	post(topping,Vector3.ZERO,r,.164,OAT)
	var berries := group(Vector3.ZERO,topping)
	cream.append(berries)
	for a in 14:
		var p := at(.78*r*cos(a*TAU/14.),.78*r*sin(a*TAU/14.),.111)
		orb(berries,p,Vector3(.239,.261,.239)*minf(r,1.),BERRY[i] if a%2 else ICING[i])
		if not a%2: orb(berries,p+Vector3.UP*.104,Vector3(.077,.065,.071),SEA)
	game.batch_props(berries)

func in_cold(j: int) -> bool:
	for spot in COLD:
		var delta: Vector3 = goods[j].position-spot
		if absf(delta.x)<2.68 and absf(delta.z)<2.46 and delta.y<2.96: return true
	return false

func shake(j: int,dt: float):
	var b := goods[j]
	var v := b.linear_velocity
	var force := (v-previous[j]).limit_length(8.4)
	previous[j] = v
	var aim: Vector3 = b.basis.transposed()*(Vector3.DOWN*9.81-force/maxf(dt,.008))
	var desired := (flat(aim)*.017).limit_length(.427)
	wobble[j] = (wobble[j]+(desired-slant[j])*dt*62.)*exp(-3.9*dt)
	slant[j] = (slant[j]+wobble[j]*dt).limit_length(.366)
	var strike := maxf(0.,force.length()-3.67)*.059
	var stress := maxf(.0,.723-b.basis.y.y)*.83+maxf(.0,slant[j].length()-.172)*2.99
	var condition: float = amount[j]-stress*dt-strike
	if in_cold(j) and v.length_squared()<3.42: condition += dt*.67
	# A correctly delivered cake can also be repaired on the turntable.
	# This is slower than preserving its shape but never forces a round trip.
	if inside(j,1.39,.74) and v.length_squared()<.18: condition += dt*.147
	amount[j] = clampf(condition,0.,1.)

func ready_cake(i: int) -> bool:
	for k in 3:
		if state[i*3+k]!=FIXED: return false
	return true

func custom(pn: int,key: String) -> bool:
	if key!="strap" or hand[pn]>=0: return false
	for i in 4:
		if complete_bits&(1<<i) or not ready_cake(i) or distance(here(pn),booth(i))>3.51: continue
		# One turn per squeeze. A hand crank and the slip plate both work.
		touch[i] = minf(1.5,touch[i]+.74)
		latch(pn)
		return true
	return false

func step(dt: float):
	for j in COUNT:
		if state[j]!=LOOSE:
			previous[j] = Vector3.ZERO
			continue
		if j%3!=1: shake(j,dt)
		if resting(j,dt,inside(j,1.49 if j%3==0 else 1.206,.73) and amount[j]>=.68,.37): fix(j)
	var count0 := count_fixed()
	for i in 4:
		if not ready_cake(i): continue
		if (complete_bits&(1<<i))==0:
			var speed0 := 0.
			for pn in 2:
				var d := distance(booth(i),here(pn))
				if d<3.91: speed0 += game.motion[pn].length()*1.34
			# A vehicle nudging the pedal or a package parked on the
			# pedal supplies steady rotation. Two people can go faster.
			if pressed_on(booth(i)+Vector3.BACK*3.9,1.47,.85): speed0 += 1.46
			if touch[i]>0.:
				speed0 += 2.02
				touch[i] = maxf(0.,touch[i]-dt)
			covered[i] = clampf(covered[i]+dt*minf(3.75,speed0)/5.42,0.,1.)
			if covered[i]>=1.:
				complete_bits |= 1<<i
				latch()
		var t: float = covered[i]
		var b := goods[3*i+2]
		var end0 := booth(i)+Vector3.UP*1.631
		b.position = center(3*i+2).lerp(end0,smoothstep(.21,1.,t))+Vector3.UP*sin(PI*t)*1.395
		b.rotation.y = t*TAU
		if complete_bits&(1<<i): count0 += 1
	progress(count0,COUNT+4)

func tally(pn: int) -> String:
	var j: int = hand[pn]
	if j>=0 and j%3!=1: return "%s  ·  모양 %d%%  ·  %d / %d"%[FLAVOUR[j/3],roundi(amount[j]*100.),completed,COUNT+4]
	for i in 4:
		if distance(here(pn),booth(i))<5.26 and ready_cake(i) and (complete_bits&(1<<i))==0: return "케이크 돌리기  %d%%   ·   Q   또는   발판"%roundi(covered[i]*100)
	return "생일 준비  %d / %d"%[completed,COUNT+4]

func refresh():
	super.refresh()
	if tops.size()!=4 or caps.size()!=COUNT: return
	for j in COUNT:
		if j%3==1: continue
		var q: Vector2 = slant[j] if state[j]==LOOSE else Vector2.ZERO
		caps[j].position = at(q.x,q.y,.231-.089*(1.-amount[j]))
		caps[j].rotation = Vector3(q.y*.54,0,-q.x*.54)
		cream[j].scale.y = .21+amount[j]*.79
	for i in 4:
		var done0 := bool(complete_bits&(1<<i))
		var t: float = covered[i]
		var msg: String = FLAVOUR[i]+"  ·  "+("생일 축하해!" if done0 else ("돌림판 %d%%"%roundi(t*100.)) if ready_cake(i) else "준비 중")
		if status_cache[i]!=msg:
			status_cache[i] = msg
			tips[i].text = msg
		if done0 and not tops[i].visible and visible_bits>=0: scatter(booth(i)+Vector3.UP*1.75,i)
		tops[i].visible = done0
		rollers[i].visible = t>0.
		if t>0.:
			rollers[i].rotation.y = t*TAU
			rollers[i].scale = Vector3.ONE*clampf(t*1.34,.01,1.)
		if visible_bits!=complete_bits:
			edge_lights[i].material_override = game.lens("62d397" if done0 else ICING[i],1.04)
	visible_bits = complete_bits

func pack_extra(f: PackedFloat32Array):
	for i in 4: f.append(covered[i])
	for j in COUNT:
		if j%3!=1:
			var q := slant[j]
			f.append((roundi(q.x*260)+128)|((roundi(q.y*260)+128)<<8))

func restore_extra(f: PackedFloat32Array,k: int):
	complete_bits = 0
	for i in 4:
		covered[i] = clampf(f[k+i],0.,1.) if ready_cake(i) else 0.
		if covered[i]>=1.: complete_bits |= 1<<i
	k += 4
	for j in COUNT:
		if j%3==1: continue
		slant[j] = Vector2((int(f[k])&255)-128,((int(f[k])>>8)&255)-128)/260.
		k += 1
	amount_guard()
	progress(count_fixed()+int(bool(complete_bits&1))+int(bool(complete_bits&2))+int(bool(complete_bits&4))+int(bool(complete_bits&8)),COUNT+4)

func amount_guard():
	for j in COUNT: amount[j] = clampf(amount[j],0.,1.)
