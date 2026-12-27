extends "res://village/chapter.gd"
## Small activities that can be played one at a time or in parallel. The
## host owns the score, while lamps, wind and the bell run locally.
const P = preload("res://home/beach_plan.gd")
const I = P.I
const H = preload("res://village/harbour_art.gd")
const Y := Vector3.UP
const Z := Vector3.BACK
const X := Vector3.RIGHT
const INK := "334360"
const GOLD := "ffbf4d"
const OAT := "fff4da"
const BLUE := "256c83"
const SEA := "5db7b0"
const CLAY := "d45d46"
const TEA := "9a613a"
const PALETTE := ["fc7d61","ffd052","61c0be"]
const BELL := [2,0,1,2,1]
const NAMES := ["산호","햇살","물결"]
const FRUIT := ["소금빵","생선","섬 귤"]
const WEIGHT := [2,3,5]
const PRICE := [17,21,19,26,23,18,22]
const MEMORY := ["바닷길 여행","등대 불빛","다섯 번의 종소리","노을 장바구니","소원등","우리 별장"]
const LOOK := ["북서쪽 모래톱","등대 곁 솔숲","동쪽 굽잇길","동쪽 낚시터","장터 뒤 귤밭","남쪽 소원 해변"]
const TOP := I.LIGHT+Vector2(0,5.6)
const SEASHELL := 10
const BEACON := 0
const CHIME := 1
const STALL := 4
const BASKET := 7
const WISH := 8
const PULL := 9
var basket := [0,0,0]
var notes := 0
var chime_cool := 0.
var glow := 0.
var flash := 0.
var day_number := 0
var fireworks := 0.
var serial := [0,0,0,0]
var present := 0
var vendors := []
var fruit := []
var sign: Label3D
var scales: Node3D
var arm: Node3D
var basket_side := []
var caps := []
var buoys := []
var line := []
var light: Node3D
var wishes := []
var shells := []
var spot := -1
var day_index := -1
var clock := 0.
var stamp := -1
var loaded := false
var keep := 0.
var update := 0.

func reset():
	basket = [0,0,0]
	notes = 0
	serial = [0,0,0,0]
	chime_cool = 0.
	glow = 0.
	flash = 0.
	fireworks = 0.
	day_number = 0
	present = 0
	clock = 0.
	keep = 0.
	update = 0.

func stop():
	loaded = false
	for a in [vendors,fruit,basket_side,caps,buoys,line,wishes,shells]: a.clear()
	super.stop()

func place_to(index: int) -> Vector2:
	if index==BEACON: return TOP
	if index>=CHIME and index<STALL: return I.SIGNAL+Vector2(2.56*(index-CHIME-1),2.14)
	if index>=STALL and index<BASKET: return I.MARKET+Vector2(7.34*(index-STALL-1),2.47)
	if index==BASKET: return I.MARKET-Vector2(0,3.54)
	if index==WISH: return I.COVE
	if index>=SEASHELL and index<SEASHELL+6: return I.SHELLS[index-SEASHELL]
	return Vector2.INF

func category(index: int) -> int:
	return 1 if index<STALL else 2 if index<=BASKET else 3 if index==WISH else 0

func choose(p: int) -> int:
	var at := here(p)
	if not I.SWEEP.has_point(at) or not can_walk(p): return -1
	var enabled: int = game.life.voyage.flags()
	var result := -1
	var score := INF
	for i in SEASHELL+6:
		if i==PULL or i>=SEASHELL and enabled&(1<<(P.FIRST+i-SEASHELL)): continue
		if i==BEACON and game.current(p).players[p].position.y<H.TOWER-1.01: continue
		var d := at.distance_squared_to(place_to(i))
		var limit := 2.87 if i>=SEASHELL or i in [BEACON,WISH] else 2.169
		if d<limit*limit and d<score:
			score = d
			result = i
	return result

func shell_count() -> int:
	var n := 0
	var flags: int = game.life.voyage.flags()
	for i in 6: n += (flags>>(P.FIRST+i))&1
	return n

func weight() -> int:
	return basket[0]*2+basket[1]*3+basket[2]*5

func order() -> int:
	return PRICE[posmod(day_number,PRICE.size())]

func cue(p: int) -> String:
	var i := choose(p)
	if i<0: return ""
	if i==BEACON: return "좌클릭   등대 렌즈 켜기"
	if i==WISH:
		return "소원등   ·   조개 %d/6"%shell_count() if shell_count()<6 else "좌클릭   바람에 소원등 띄우기"
	if i==BASKET: return "좌클릭   장바구니 비우기"
	if i>=SEASHELL: return "좌클릭   조개 줍기"
	if i<STALL: return "좌클릭   "+NAMES[i-1]+" 종   ·   %d / 5"%notes
	return "좌클릭   %s  +%d   ·   장바구니 %d / %d"%[FRUIT[i-STALL],WEIGHT[i-STALL],weight(),order()]

func token(p: int) -> String:
	var index := choose(p)
	if index<0: return ""
	return "shore/%d/%d"%[index,serial[category(index)]]

func ring(p: int,k: int):
	var chapter = game.life.voyage
	if notes==BELL.size(): notes = 0
	if k==BELL[notes]:
		notes += 1
	else:
		notes = 1 if k==BELL[0] else 0
		say(p,"종각 아래 등불이 차례를 기억해요.")
	chime_cool = .31
	present = k
	flash = 1.
	if notes==BELL.size():
		chapter.mark(p,P.BELL,MEMORY[P.BELL])
		chime_cool = 1.8

func trade(p: int,i: int):
	if i==BASKET:
		basket.fill(0)
		say(p,"장바구니를 비웠어요.")
		return
	if weight()>=order(): basket.fill(0)
	basket[i-STALL] += 1
	if weight()>order():
		say(p,"저울이 기울었어요. 새로 담아 볼까요?")
	elif weight()==order():
		game.life.voyage.mark(p,P.MARKET,MEMORY[P.MARKET])
		say(p,"두 사람 몫을 딱 맞게 담았어요!")

func act(p: int,a: PackedStringArray):
	if a.size()!=3 or a[0]!="shore" or not a[1].is_valid_int() or not a[2].is_valid_int(): return
	var i := int(a[1])
	if i<0 or i==PULL or i>=SEASHELL+6 or choose(p)!=i: return
	var group_id := category(i)
	if i<SEASHELL and serial[group_id]!=int(a[2]): return
	var chapter = game.life.voyage
	if i>=SEASHELL:
		chapter.mark(p,P.FIRST+i-SEASHELL,"조개  ·  "+LOOK[i-SEASHELL])
	elif i==WISH:
		if fireworks>0.: return
		if shell_count()<6:
			say(p,"여섯 조개를 모으면 두 사람의 소원등이 완성돼요.")
			return
		fireworks = 20.5
		chapter.mark(p,P.WISH,MEMORY[P.WISH])
	elif i==BEACON:
		if glow>49.: return
		glow = 54.
		chapter.mark(p,P.VIEW,MEMORY[P.VIEW])
		say(p,"아직 줍지 않은 조개가 빛나기 시작했어요.")
	elif i<STALL:
		if chime_cool>0.: return
		ring(p,i-1)
	else:
		trade(p,i)
	serial[group_id] += 1
	chapter.send()

func pack() -> Dictionary:
	return {"v":serial.duplicate(),"f":[notes,present,roundi(flash*1000.),roundi(glow*1000.),roundi(fireworks*1000.),day_number],"b":basket.duplicate()}

func read(d: Dictionary):
	if not ints(d.get("v"),4,0,9999999) or not ints(d.get("b"),3,0,17) or not ints(d.get("f"),6,0,3650000): return
	var a := to_ints(d.f)
	if a[0]>5 or a[1]>2 or a[2]>1000 or a[3]>54000 or a[4]>20500: return
	if 2*d.b[0]+3*d.b[1]+5*d.b[2]>31: return
	serial = to_ints(d.v)
	basket = to_ints(d.b)
	notes = a[0]
	present = a[1]
	flash = a[2]*.001
	glow = a[3]*.001
	fireworks = a[4]*.001
	day_number = a[5]

func mount(s):
	super.mount(s)
	area.name = "IslandDays"
	loaded = true
	stamp = -1
	day_index = -1
	spot = -1
	lanterns(s)
	stands(s)
	shell_art(s)
	refresh()

func lanterns(s):
	light = s.group(point(I.LIGHT,17.871),area)
	for i in 2:
		var cast = s.group(Vector3.ZERO,light)
		cast.rotation.y = PI*i
		for j in 13:
			var q := Vector3(0,-.038*j,2.27+j*.86)
			var ray = s.orb(cast,q,Vector3(.602-j*.034,.561-j*.031,1.351),"ffffbe")
			ray.material_override = game.lens("fff5bd",1.28)
			ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.hide()
	var plank = s.group(point(TOP,H.TOWER)+Vector3(-.81,.061,.28),area)
	s.post(plank,Y*.571,.196,1.139,TEA)
	s.box(plank,Y*1.158,Vector3(.712,.229,.561),BLUE,.103)
	s.post(plank,Y*1.329,.207,.149,CLAY)
	s.sign_at(plank,Y*1.89,"등대 렌즈",BLUE,.0057)
	var bell = s.group(point(I.SIGNAL),area)
	for j in 3:
		var q := point(place_to(CHIME+j))-point(I.SIGNAL)
		var color: String = PALETTE[j]
		s.post(bell,q+Y*.393,.39,.799,TEA)
		s.post(bell,q+Y*.792,.429,.217,OAT)
		var cap: Node3D = s.post(bell,q+Y*.968,.336,.213,color)
		caps.append(cap)
		s.sign_at(bell,q+Y*1.58,NAMES[j],BLUE,.0054)
	for j in BELL.size():
		var bulb = s.orb(bell,X*(j-2)*.591+Z*.453+Y*3.5,Vector3.ONE*.461,PALETTE[BELL[j]])
		line.append(bulb)
	var beach = s.group(point(I.COVE),area)
	for i in 6:
		var n = s.group(Vector3((i-2.5)*1.649,1.609+.134*absf(i-2.5),0),beach)
		wishes.append(n)
		s.post(n,Y*.482,.035,.597,TEA)
		s.post(n,Vector3.ZERO,.386,.508,I.COLOURS[i])
		s.post(n,Y*.24,.413,.083,TEA)
		s.post(n,-Y*.24,.413,.083,TEA)
		var spark = s.orb(n,Vector3.ZERO,Vector3(.822,.544,.821),I.COLOURS[i])
		spark.material_override = game.lens(I.COLOURS[i],1.47)
	for i in 14:
		var n = s.group(Vector3.ZERO,beach)
		buoys.append(n)
		s.post(n,Y*.014,.433,.264,"d7824b")
		s.post(n,Y*.328,.384,.542,OAT)
		var flame = s.orb(n,Y*.417,Vector3(.756,.801,.753),I.COLOURS[i%6])
		flame.material_override = game.lens(I.COLOURS[i%6],1.863)
		n.hide()

func stands(s):
	var n = s.group(point(I.MARKET),area)
	for i in 3:
		var person := preload("res://village/resident.gd").new()
		n.add_child(person)
		person.create(s,[12,5,1][i],[["밀리","달래","감귤"][i],"장터",Vector2((i-1)*7.34,5.432),[2,3,6][i],["bunny","otter","cat"][i],[],"market"])
		person.rotation.y = PI
		person.position.y = .163
		vendors.append(person)
		s.sign_at(n,Vector3((i-1)*7.34,1.67,2.87),FRUIT[i]+"  +"+str(WEIGHT[i]),"8d4f2c",.0058)
	# The two pans stay upright while the beam tips. Individual grocery
	# tokens visibly accumulate, then clear together on the next order.
	scales = s.group(Vector3(0,0,-3.526),n)
	s.box(scales,Y*.233,Vector3(2.743,.489,.831),TEA,.107)
	s.post(scales,Y*.859,.116,1.622,BLUE)
	s.orb(scales,Y*1.55,Vector3(.479,.479,.461),GOLD)
	arm = s.group(Y*1.55,scales)
	s.box(arm,Vector3.ZERO,Vector3(3.839,.144,.151),BLUE)
	for j in 2:
		var pan = s.group(X*(j*2.-1.)*1.763,arm)
		basket_side.append(pan)
		for side in [-1.,1.]:
			for a in [-1.,1.]:
				var rod = s.cord(pan,TEA,.034)
				s.stretch(rod,Vector3.ZERO,Vector3(side*.547,-.686,a*.415))
		s.post(pan,-Y*.664,.745,.152,GOLD)
		if j==0:
			s.post(pan,-Y*.374,.292,.443,INK)
			s.orb(pan,-Y*.145,Vector3(.138,.114,.149),GOLD)
		else:
			for i in 14:
				var item = s.orb(pan,Vector3((i%3-1)*.31,-.458+.267*(i/6),-.159+.318*((i/3)%2)),Vector3(.309,.312,.297),CLAY)
				fruit.append(item)
	sign = s.sign_at(scales,Y*2.303,"",BLUE,.0077)

func shell_art(s):
	for k in 6:
		var at = s.group(point(I.SHELLS[k]),area)
		var mark = s.group(Vector3.ZERO,at)
		mark.rotation.y = k*2.346
		for j in 9:
			var rib = s.group(Vector3.ZERO,mark)
			rib.rotation.y = (j-4)*.308
			var shell = s.orb(rib,Vector3(0,.256,-.38),Vector3(.291,.216,.884),OAT if j%3==0 else I.COLOURS[k])
			shell.rotation.x = .324
		s.orb(mark,Y*.279,Vector3.ONE*.453,OAT)
		s.game.batch_props(mark)
		var arrow = s.group(Y*1.391,at)
		var star = s.orb(arrow,Vector3.ZERO,Vector3.ONE*.448,I.COLOURS[k])
		star.material_override = game.lens(I.COLOURS[k],1.763)
		s.post(arrow,Y*.321,.073,1.394,OAT)
		s.post(arrow,Y*3.501,.033,5.475,OAT)
		for i in 4: s.orb(arrow,X.rotated(Y,i*PI*.5)*.311+Y*1.16,Vector3(.138,.271,.134),GOLD)
		shells.append([at,arrow])

func refresh():
	if not loaded: return
	var mask: int = game.life.voyage.flags()
	var value := mask+notes*4096+weight()*65536
	if stamp==value and day_index==day_number: return
	day_index = day_number
	stamp = value
	for j in BELL.size():
		line[j].material_override = game.lens("e8ffdf" if j<notes else PALETTE[BELL[j]],1.9 if j<notes else .756)
	for i in 6:
		var have := bool(mask&(1<<(P.FIRST+i)))
		shells[i][0].visible = not have
		wishes[i].visible = have
	var weight0 := weight()
	var note := "딱 맞아요!" if weight0==order() else "다시 담기" if weight0>order() else "노을 장바구니"
	sign.text = "%s   ·   %d / %d"%[note,weight0,order()]
	var amount := 0
	for j in 3: amount += basket[j]
	for j in fruit.size(): fruit[j].visible = j<amount
	spot = weight0

func advance(dt: float):
	clock = fposmod(clock+dt,1200.)
	flash = maxf(.0,flash-dt)
	glow = maxf(.0,glow-dt)
	fireworks = maxf(.0,fireworks-dt)
	chime_cool = maxf(.0,chime_cool-dt)
	var host := authority()
	if host:
		var day: int = floori(game.calendar.seconds/2400.)
		if day_number!=day:
			day_number = day
			basket.fill(0)
			serial[2] += 1
			game.life.voyage.send()
	keep -= dt
	if keep<=0.:
		keep = .61
		var at := here(game.my)
		var active := I.SWEEP.grow(71.).has_point(at)
		if active and not loaded and game.street(): mount(game.street())
		if loaded: area.visible = active
	if not loaded or not is_instance_valid(area) or not area.visible: return
	update -= dt
	if update>0.: return
	update = .042
	refresh()
	var viewpoint := here(game.my)
	for j in 3:
		var actor: Node3D = vendors[j]
		var gap := viewpoint.distance_to(place_to(STALL+j))
		actor.visible = gap<64.
		if actor.visible: actor.pose(clock*1.5+j,gap)
		caps[j].position.y = .968-(.126*flash if j==present else 0.)
	var tilt := clampf(float(order()-spot)*.027,-.293,.293)
	arm.rotation.z = lerpf(arm.rotation.z,tilt,.224)
	for pan in basket_side: pan.rotation.z = -arm.rotation.z
	var lit: bool = glow>0. or game.calendar.offset()>1800.
	light.visible = lit
	if lit: light.rotation.y = clock*1.49
	for i in shells.size():
		var tip: Node3D = shells[i][1]
		tip.visible = glow>0.
		if glow>0.:
			tip.position.y = 1.176+.216*sin(clock*3.+i)
			tip.rotation.y = clock*2.6
	for i in buoys.size():
		var n: Node3D = buoys[i]
		var seconds: float = 20.5-fireworks-i*.389
		n.visible = fireworks>0. and seconds>=0. and seconds<15.
		if not n.visible: continue
		var f := seconds/15.
		n.position = Vector3((i%5-2)*2.516+sin(seconds+i),.631+sin(f*PI)*.438+.44*f+6.9*f*f,4.+seconds*2.8)
		n.scale = Vector3.ONE*(1.-smoothstep(.81,1.,f))
