extends "res://jobs/events.gd"
## Shots are stage cues. They create no album entries and never capture
## a player's screen. Either a person or a weight can hold a cue down.
const COUNT := 12
const SCENES := ["달맞이","보물섬","눈의 나라"]
const PARTS := ["배경","주연 소품","영사등","카메라"]
const HUES := ["7c80c6","208b97","5289b0"]
const SIZES := [Vector3(5.07,2.69,.48),Vector3(2.39,1.54,1.54),Vector3(1.14,1.86,1.11),Vector3(1.1,1.62,1.1)]
const OFF := [Vector2(0,-38.4),Vector2(0,-34.78),Vector2(4.21,-32.17),Vector2(0,-23.67)]
const SHOT := 7.7
var exposed := 0
var cycle := [0.,0.,0.]
var tones := []
var effect := []
var monitor := []
var last_stamp := [-1,-1,-1]
var poll := 0.
var development := [0.,0.,0.]

func stock_material(j: int) -> int:
	return Flotation.METAL if j%4>=2 else Flotation.TIMBER

func origin(i: int) -> float:
	return (i-1)*14.25

func source(j: int) -> Vector3:
	return at((j%4-1.5)*9.57,19.52+9.19*(((j/4)+j%4)%3))

func switch_at(i: int,camera: bool) -> Vector3:
	return at(origin(i)+(3.63 if camera else -3.63),-22.)

func install_resident(j: int):
	pin(j,FIXED,Transform3D(Basis(Vector3.UP,-2.024),center(j)))

func setup():
	await foundation("aba59b","town")
	if discarded: return
	controls = "좌클릭  운반 · 스위치   Q  큐 신호"
	placard(at(-8.,44.2),"달빛 극장 야외 촬영부",INK,6.05)
	for z in [-12.,9.]:
		for side in [-1,1]:
			var x: float = side*15.+signf(z)*4.
			block(at(x,z,.724),Vector3(16.78,1.455,.771),IRON,.11)
			for j in 8:
				box(land,at(x-7.4+2.11*j,z,1.01),Vector3(.71,.26,.84),GOLD).rotation.z = -.39
	# A rolling backdrop, focus light, prop, and tripod for each independent stage.
	for i in 3:
		var x := origin(i)
		var tone: String = HUES[i]
		for side in [-1,1]:
			post(land,at(x+side*5.99,-39.87,2.65),.153,5.31,IRON)
			for k in 7:
				box(land,at(x+side*5.8,-39.4+.252*k,2.21),Vector3(.461,.223,1.2),INK).rotation.x = k*.135
		box(land,at(x,-39.84,5.14),Vector3(12.29,.412,.34),IRON)
		for k in 5:
			var lamp := post(land,at(x+(k-2)*2.36,-39.42,4.88),.219,.523,INK)
			lamp.rotation.x = 1.02
			orb(land,at(x+(k-2)*2.36,-39.223,4.737),Vector3(.329,.32,.237),GOLD)
		pad(at(x,-34.5,.003),11.37,11.03,"5c635e",tone)
		placard(at(x,-43.46),SCENES[i],tone)
		for k in 4:
			var j := i*4+k
			if slice_until and await build_pause(): return
			item(source(j),SIZES[k],[53.,33.,19.,14.][k],"",SCENES[i]+" "+PARTS[k],RACK)
			if k in [0,2,3]:
				goods[j].center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
				goods[j].center_of_mass = Vector3.DOWN*.27
			prop(j,skin[j],tone)
			game.batch_props(skin[j])
			slot_tag(at(x+OFF[k].x,OFF[k].y),SCENES[i]+" · "+PARTS[k],tone,6.14 if not k else 3.26,2.48,1.63 if k else 3.4)
			pad(source(j),6.04 if not k else 3.46,2.87,"958a80",tone)
		for camera in [false,true]:
			var control := switch_at(i,camera)
			switch_pad(control,"촬영" if camera else ["유성","물결","눈발"][i],tone)
		var m := sign_at(self,at(x,-23.47,2.79),"준비",tone,.0064)
		monitor.append(m)
		var ring := group(at(x,-35.24))
		effect.append(ring)
		ring.hide()
		for j in 21:
			var glow := orb(ring,Vector3.ZERO,Vector3.ONE*(.163 if i==0 else .316 if i==1 else .126),[GOLD,SKY,OAT][i])
			glow.material_override = game.lens(["ffdf7b","80d5e8","eee9ff"][i],1.36)
			glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lamp := group(at(x+4.21,-32.17,1.43))
		tones.append(lamp)
		post(lamp,Vector3.ZERO,.247,.159,OAT).material_override = game.lens("fff9b9",2.)
		lamp.hide()
	progress(0,COUNT+3)

func prop(j: int,n: Node3D,col: String):
	var i := j/4
	match j%4:
		0:
			box(n,Vector3.ZERO,SIZES[0]*Vector3(1.,1.,.59),col,.119)
			orb(n,at(1.37,.151,.618),Vector3(.811,.811,.104),OAT)
			for k in 8:
				var x := -2.148+k*.617
				var h := .51+.28*cos(k*1.83)
				orb(n,at(x,.158,-1.1+h*.31),Vector3(1.067,1.04+h,.147),"344871" if i==0 else "70ad5b" if i==1 else "c5dcea")
			for side in [-1,1]:
				post(n,at(side*2.38,.169),.09,2.69,OAK)
		1:
			if i==0:
				post(n,Vector3.ZERO,.44,1.43,OAT).rotation.z = PI*.5
				orb(n,Vector3.RIGHT*.716,Vector3(.857,.875,.875),RED)
				for side in [-1,1]: box(n,at(-.729,0,side*.42),Vector3(.654,.514,.457),RED).rotation.z = side*.41
				orb(n,at(.246,.415,0),Vector3(.432,.186,.432),SKY)
			elif i==1:
				box(n,Vector3.DOWN*.438,Vector3(2.27,.47,1.39),PLANK,.187)
				box(n,Vector3.DOWN*.312,Vector3(2.38,.13,1.53),OAK)
				post(n,Vector3.UP*.224,.068,1.02,PLANK)
				box(n,at(.364,.01,.319),Vector3(.79,.651,.084),OAT).rotation.y = .27
				box(n,at(.352,.13,.335),Vector3(.24,.167,.093),RED).rotation.y = .27
			else:
				orb(n,Vector3.DOWN*.269,Vector3(1.26,1.,1.096),OAT)
				orb(n,Vector3.UP*.395,Vector3(.789,.787,.735),OAT)
				for side in [-1,1]:
					orb(n,at(.124*side,.355,.477),Vector3.ONE*.09,INK)
					post(n,at(.72*side,0,.14),.06,.861,PLANK).rotation.z = side*1.1
				post(n,Vector3.UP*.124,.51,.136,RED)
				orb(n,at(0,.418,.354),Vector3(.112,.234,.112),"e07f42")
		2,3:
			var light := j%4==2
			for k in 3:
				var a := k*TAU/3.
				var line := cord(n,IRON,.084)
				stretch(line,at(.499*sin(a),.497*cos(a),-.92 if light else -.799),Vector3.UP*.133)
			post(n,Vector3.UP*.146,.222,.196,IRON)
			box(n,Vector3.UP*.495,Vector3(.657,.563,.62),INK)
			post(n,at(0,-.376,.489),.251,.271,IRON).rotation.x = PI*.5
			post(n,at(0,-.535,.489),.19,.061,OAT if light else SKY).rotation.x = PI*.5
			if not light:
				for x in [-.157,.126]: post(n,at(x,0,.8),.157,.19,INK).rotation.x = PI*.5
				box(n,at(0,.319,.472),Vector3(.482,.31,.055),SKY)

func ready_set(i: int) -> bool:
	for k in 4:
		if state[i*4+k]!=FIXED: return false
	return true

func pulse_scene(i: int,shutter: bool,pn: int):
	if exposed&(1<<i) or not ready_set(i): return
	if shutter:
		if cycle[i]>.15 and cycle[i]<SHOT-.61:
			exposed |= 1<<i
			cycle[i] = 0.
			latch(pn)
	else:
		if cycle[i]<=0.:
			cycle[i] = SHOT
			latch(pn)

func custom(pn: int,key: String) -> bool:
	if hand[pn]>=0 or key not in ["grab","strap"]: return false
	for i in 3:
		for k in 2:
			if distance(here(pn),switch_at(i,k==1))>1.975: continue
			if key=="grab" and nearest(pn)>=0: return false
			pulse_scene(i,k==1,pn)
			return true
	return false

func step(dt: float):
	for j in COUNT:
		if state[j]==LOOSE and resting(j,dt,rest_zone(j,1.66 if j%4==0 else 1.435),.34): fix(j,-2.024 if j%4==2 else 0.)
	for i in 3: cycle[i] = maxf(0.,cycle[i]-dt)
	poll -= dt
	if poll<=0.:
		poll = .1
		for i in 3:
			if not ready_set(i) or exposed&(1<<i): continue
			if pressed_on(switch_at(i,false)): pulse_scene(i,false,last_actor)
			if pressed_on(switch_at(i,true)):
				development[i] += .1
				if development[i]>=.33: pulse_scene(i,true,last_actor)
			else: development[i] = 0.
	progress(count_fixed()+pins_done(),COUNT+3)

func pins_done() -> int:
	return (exposed&1)+((exposed>>1)&1)+((exposed>>2)&1)

func tally(pn: int) -> String:
	for i in 3:
		if cycle[i]>.0 and absf(here(pn).x-origin(i))<8.: return SCENES[i]+"  ·  촬영  %.1f초"%cycle[i]
	return "소품 %d / %d    ·    촬영 %d / 3"%[net_fixed_count(),needed(),pins_done()]

func refresh():
	super.refresh()
	if monitor.size()!=3: return
	var b := 0
	for i in 3:
		var done0 := bool(exposed&(1<<i))
		var on: bool = cycle[i]>0.
		var mode := 3 if done0 else 2 if on else 1 if ready_set(i) else 0
		if mode!=last_stamp[i]:
			tones[i].visible = ready_set(i) and not done0
			monitor[i].text = ["소품 준비","효과 대기","촬영 중","좋았어!"][mode]
			if done0 and last_stamp[i]>=0: scatter(at(origin(i),-35.,1.4),i)
			last_stamp[i] = mode
		b |= (3 if done0 else 1 if on else 0)<<(2*i)
		effect[i].visible = on
		if not on: continue
		var elapsed0: float = SHOT-cycle[i]
		for k in 21:
			var n: Node3D = effect[i].get_child(k)
			var t := fposmod(.534*k+elapsed0*(.61 if i==0 else .37),1.)
			if i==0:
				n.position = at(-4.+8.*t,-1.26+sin(k*1.4)*1.34,4.35-t*1.87+sin(k*.92))
				n.visible = k%3==0
				n.scale = Vector3(.782,.055,.077)*(1.-t*.57)
				n.rotation.z = -.49
			elif i==1:
				n.position = at((k%7-3)*.97,k/7-.64,.39+.23*sin(k*1.97+elapsed0*4.41))
				n.scale = Vector3(1.318,.378,1.18)
			else: n.position = at(sin(k*2.147)*4.,sin(k*4.3)*2.,(1.-t)*4.1)
	display_switches(b)

func pack_extra(f: PackedFloat32Array):
	f.append_array([exposed,cycle[0],cycle[1],cycle[2]])

func restore_extra(f: PackedFloat32Array,k: int):
	exposed = int(f[k])&7
	for i in 3:
		if not ready_set(i): exposed &= ~(1<<i)
		cycle[i] = clampf(f[k+i+1],0.,SHOT)
	progress(count_fixed()+pins_done(),COUNT+3)
