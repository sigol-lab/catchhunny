extends "res://jobs/outdoor.gd"
## A tethered mail flight. Balanced mail reduces roll and an extra gas
## bottle increases the lift margin. A thermostat vents at delivery height.
## Either person can board, run a valve, request descent or stay on shore.
const C := ["da6260","3c94ab","d58939"]
const X := [-22.,0.,22.]
const MARK := 10.5
const FIRE = preload("res://jobs/firelight.gd")
var riders := [-1,-1]
var burners := 0
var returning := 0
var received := 0
var delivered := 0
var rise := [0.,0.,0.]
var vy := [0.,0.,0.]
var heat := [0.,0.,0.]
var drift := [0.,0.,0.]
var vx := [0.,0.,0.]
var roll := [0.,0.,0.]
var brake_time := [0.,0.,0.]
var cooldown_knob := [0.,0.,0.]
var gondolas := []
var skins := []
var strings := []
var valves := []
var fire := []
var gauge := []
var sacks := []
var clock0 := 0.
var valve_mask := -1

func goal(j: int) -> Vector3:
	if j<3: return at(X[j],-18.6)
	if j<9: return at(X[j%3]+(-4.27 if j<6 else 4.27),18.46)
	return at(X[j%3]+(-4.27 if j<12 else 4.27),-26.69)

func source(j: int) -> Vector3:
	if j<3: return at(X[j],41.33)
	if j<9: return at(goal(j).x,-54.38)
	return at(goal(j).x,53.22)

func valve(i: int) -> Vector3:
	return goal(i)+at(5.18,4.65)

func tread(i: int) -> Vector3:
	return goal(i)+at(-5.66,4.77)

func setup():
	await foundation("94b66a","meadow")
	if discarded: return
	controls = "좌클릭  밸브 · 짐    F  바구니 승하차    R  하강"
	placard(at(6.7,76.7),"하늘 우체국   ·   정기 운항",SEA,5.67)
	for side in [-1.,1.]:
		for j in 14:
			game.tree(at(side*37.21,-79.+j*11.69),land)
	for i in 3:
		var where := goal(i)
		var tint: String = C[i]
		pad(where,17.12,20.48,"bda069",OAT)
		for k in 4:
			var a := TAU*k/4.+PI*.25
			var peg := where+at(cos(a)*5.83,sin(a)*5.83)
			post(land,peg+Vector3.UP*.31,.143,.632,IRON)
			post(land,peg+Vector3.UP*.65,.197,.134,OAT)
			strings.append(cord(self,INK,.055))
		var lever := valve(i)
		block(lever+Vector3.UP*.531,Vector3(.78,1.056,.713),tint,.081)
		post(land,lever+Vector3.UP*1.169,.36,.18,IRON)
		var rotor := group(lever+Vector3.UP*1.342)
		valves.append(rotor)
		box(rotor,Vector3.ZERO,Vector3(1.033,.124,.141),RED)
		post(rotor,Vector3.ZERO,.207,.22,OAT)
		gauge.append(orb(self,lever+at(0,.372,.794),Vector3.ONE*.29,GOLD))
		sign_at(land,lever+Vector3.UP*1.738,"버너",INK,.00576)
		switch_pad(tread(i),"점화",tint)
		# The signal ribbon gives both players the same altitude reference.
		var mast := where+at(-8.4,-5.9)
		post(land,mast+Vector3.UP*6.13,.115,12.29,PLANK)
		for h in 6:
			post(land,mast+Vector3.UP*(.5+2.*h),.141,.43,OAT)
		box(land,mast+Vector3(1.115,MARK,0),Vector3(2.255,1.244,.068),tint,.017)
		for facing in [-1,1]:
			var word := sign_at(land,mast+Vector3(1.115,MARK,.07*facing),"우편",tint,.012)
			word.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			word.double_sided = false
			if facing<0: word.rotation.y = PI
		shack(at(X[i],-74.),0.,OAT,tint)
		build_envelope(i,where,tint)
	for j in COUNT:
		var kind := 0 if j<3 else 1 if j<9 else 2
		var text: String = ["바구니","편지 가방","연료통"][kind]
		var dim: Vector3 = [Vector3(2.931,1.238,2.614),Vector3(1.95,1.114,1.249),Vector3(1.701,1.437,1.046)][kind]
		item(source(j),dim,[73.4,55.6,52.8][kind],"",text,RACK)
		var root: Node3D = skin[j]
		if kind==0: basket(root,j)
		elif kind==1: letter_bag(root,C[j%3])
		else:
			for side in [-1.,1.]:
				var base: Vector3 = Vector3.RIGHT*.374*side
				post(root,base,.351,1.282,"427e8c")
				post(root,base+Vector3.UP*.345,.355,.117,GOLD)
				post(root,base+Vector3.UP*.671,.136,.124,IRON)
				orb(root,base+Vector3.UP*.529,Vector3(.7,.293,.7),"427e8c")
			box(root,Vector3.DOWN*.611,Vector3(1.703,.207,1.013),OAK)
			box(root,Vector3.DOWN*.295,Vector3(1.622,.171,.838),OAT)
		game.batch_props(root)
		station(goal(j),kind,text,C[j%3],1.786,4.28 if j<3 else 3.47,3.826 if j<3 else 2.56)
	progress(0,COUNT+3)

func basket(root: Node3D,j: int):
	box(root,Vector3.DOWN*.531,Vector3(2.888,.204,2.578),OAK,.08)
	for d in [-1.,1.]:
		for h in 7:
			var y := -.44+h*.163
			var c := "e9b864" if h%2 else "bd8055"
			box(root,Vector3(1.394*d,y,0),Vector3(.138,.188,2.413),c,.048)
			box(root,Vector3(0,y,1.225*d),Vector3(2.872,.188,.138),c,.048)
		for m in [-1.,1.]:
			post(root,Vector3(1.304*d,.043,1.177*m),.106,1.301,INK)
		box(root,Vector3(0,.59,1.226*d),Vector3(2.901,.175,.178),C[j],.057)
		box(root,Vector3(1.401*d,.59,0),Vector3(.181,.175,2.58),C[j],.057)

func letter_bag(root: Node3D,color: String):
	box(root,Vector3.DOWN*.067,Vector3(1.874,.954,1.148),color,.244)
	box(root,Vector3(0,.201,.032),Vector3(1.903,.486,1.161),OAT,.176)
	for side in [-1.,1.]:
		box(root,Vector3(0,.093,.602*side),Vector3(1.034,.643,.091),"f7ebc3")
		for x in [-1.,1.]:
			box(root,Vector3(x*.218,.117,.661*side),Vector3(.611,.054,.041),color).rotation.z = x*.61
		box(root,Vector3(.674*side,0,0),Vector3(.149,1.074,1.183),INK,.043)

func build_envelope(i: int,q: Vector3,color: String):
	var deck := group(q)
	gondolas.append(deck)
	var env := group(at(0,0,3.62),deck)
	skins.append(env)
	for n in 16:
		var a := TAU*n/16.
		var rib := group(Vector3.ZERO,env)
		rib.rotation.y = a
		var c := OAT if n%4==1 else color
		orb(rib,Vector3(0,5.762,2.21),Vector3(2.128,9.87,4.812),c)
		orb(rib,Vector3(0,2.072,1.311),Vector3(1.241,4.77,2.477),c).rotation.x = .384
	post(env,Vector3.UP*.051,1.276,.411,INK)
	post(env,Vector3.UP*10.524,.962,.274,color)
	orb(env,Vector3.UP*5.693,Vector3(7.776,8.702,7.776),color)
	game.batch_props(env)
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			var wire := cord(deck,INK,.063)
			stretch(wire,Vector3(1.334*sx,1.153,1.19*sz),Vector3(.84*sx,3.793,.841*sz))
		var bag := group(Vector3(sx*1.413,.738,0),deck)
		letter_bag(bag,C[i])
		bag.scale = Vector3.ONE*.532
		bag.rotation.y = PI*.5
		sacks.append(bag)
		game.batch_props(bag)
	post(deck,Vector3.UP*2.411,.51,.191,IRON)
	var burner := FIRE.new()
	burner.ignite(deck,Vector3.UP*2.493,.85,1.62,i+.49,true)
	fire.append(burner)
	deck.hide()

func load_count(i: int,first: int) -> int:
	return int(occupant[i+first]>=0)+int(occupant[i+first+3]>=0)

func armed(i: int) -> bool:
	return occupant[i]>=0 and load_count(i,3)==2 and load_count(i,9)==2

func fire_up(i: int,p: int):
	if cooldown_knob[i]>0. or delivered&(1<<i): return
	cooldown_knob[i] = .42
	if burners&(1<<i) or rise[i]>.27:
		descend(i)
	elif occupant[i]>=0:
		returning &= ~(1<<i)
		burners |= 1<<i
	latch(p)

func descend(i: int):
	returning |= 1<<i
	burners &= ~(1<<i)

func board(p: int,i: int):
	riders[p] = i
	game.footing[p].reset()
	actor(p).velocity = Vector3.ZERO
	latch(p)

func disembark(p: int):
	var i: int = riders[p]
	if i<0: return
	var t := goal(i)+at(-.695 if p==0 else .695,2.763,.108)
	actor(p).position = t
	actor(p).velocity = Vector3.ZERO
	actor(p).reset_physics_interpolation()
	riders[p] = -1

func custom(p: int,key: String) -> bool:
	if riders[p]>=0:
		var i: int = riders[p]
		if key=="ride":
			if rise[i]<.24: disembark(p)
			else: descend(i)
		if key=="grab": fire_up(i,p)
		return true
	if hand[p]>=0: return false
	for i in 3:
		if key in ["grab","strap"] and distance(here(p),valve(i))<2.24:
			fire_up(i,p)
			return true
		if key=="ride" and occupant[i]>=0 and rise[i]<.27 and not delivered&(1<<i) and distance(here(p),goal(i))<3.138:
			board(p,i)
			return true
	return false

func recover(p: int):
	if riders[p]<0:
		super.recover(p)
		return
	var i: int = riders[p]
	if rise[i]<.214: disembark(p)
	else: descend(i)

func fixed_view(p: int) -> bool:
	return riders[p]>=0

func walk_override(p: int,dt: float) -> bool:
	if riders[p]<0: return false
	game.hit[p] = maxf(0.,game.hit[p]-dt)
	game.punch[p] = maxf(0.,game.punch[p]-dt)
	actor(p).velocity = Vector3.ZERO
	return true

func move_craft(i: int,dt: float):
	var index := 1<<i
	cooldown_knob[i] = maxf(0.,cooldown_knob[i]-dt)
	if occupant[i]<0 or delivered&index: return
	var mail := load_count(i,3)
	var fuel := load_count(i,9)
	var left := int(occupant[i+3]>=0)+int(occupant[i+9]>=0)
	var unbalanced := left*2-mail-fuel
	var lift := (burners&index)!=0 or (pressed_on(tread(i)) and not returning&index)
	brake_time[i] = maxf(0.,brake_time[i]-dt)
	lift = lift and brake_time[i]<=0.
	var max_heat := .614+fuel*.198
	heat[i] = move_toward(heat[i],max_heat if lift else 0.,dt*(.52 if lift else 1.032))
	var kg := 192.+mail*14.+fuel*12.+riders.count(i)*26.
	var pressure: float = 3920.*heat[i]
	var ay: float = pressure/kg-9.81-vy[i]*absf(vy[i])*.341
	vy[i] = clampf(vy[i]+ay*dt,-3.39,4.172)
	rise[i] = clampf(rise[i]+dt*vy[i],0.,13.51)
	var wind := sin(clock0*.844+1.51*i)*1.57+.84*cos(clock0*1.219)
	var strength := smoothstep(0.,3.77,rise[i])
	vx[i] += dt*(wind*strength-drift[i]*1.23-vx[i]*.97)
	drift[i] = clampf(drift[i]+dt*vx[i],-3.6,3.6)
	roll[i] = lerpf(roll[i],(unbalanced*.105-vx[i]*.042)*strength,1.-exp(-dt*4.7))
	if rise[i]>=MARK:
		if not received&index and armed(i) and absf(roll[i])<.201:
			received |= index
			scatter(goal(i)+Vector3.UP*(MARK+4.76),i)
		descend(i)
	if rise[i]<=.001:
		vy[i] = 0.
		if returning&index and heat[i]<.069:
			returning &= ~index
			brake_time[i] = 1.3
			vx[i] = 0.
			drift[i] = 0.
			roll[i] = 0.
			if received&index:
				delivered |= index
				latch(last_actor)
			for p in 2:
				if riders[p]==i: disembark(p)
	var q := goal(i)+Vector3(drift[i],rise[i],0.)
	var basis0 := Basis(Vector3.BACK,roll[i])
	goods[occupant[i]].transform = Transform3D(basis0,q+basis0.y*(dims[occupant[i]].y*.5+.057))
	for p in 2:
		if riders[p]==i:
			actor(p).position = q+basis0*Vector3(.538 if p else -.538,.24,.13)
			actor(p).velocity = Vector3.ZERO
			actor(p).rotation.y = 0.

func recount():
	var done := 0
	for i in 3: done += (delivered>>i)&1
	progress(placements+done,COUNT+3)

func step(dt: float):
	clock0 = fposmod(clock0+dt,600.)
	settle(dt)
	for i in 3: move_craft(i,dt)
	recount()

func tally(p: int) -> String:
	if riders[p]>=0:
		var i: int = riders[p]
		var world = game.hub if game.hub else game
		var key: String = world.binds.label("ride") if world.get("binds") else "F"
		return "%.1f m    열기 %d%%   ·   좌클릭 버너    %s 하강 · 내리기"%[rise[i],roundi(heat[i]*100.),key]
	return "짐 %d/%d   우편 %d/3    ·    %s"%[carried(),needed(),completed-carried(),"귀환 중" if returning else "운항 중" if burners else "점화 대기"]

func refresh():
	super.refresh()
	if occupant.size()!=COUNT: return
	var mask := burners
	for i in 3:
		var j: int = occupant[i]
		var deck: Node3D = gondolas[i]
		deck.visible = j>=0
		if j>=0:
			var q := goal(i)+Vector3(drift[i],rise[i],0.)
			deck.transform = Transform3D(Basis(Vector3.BACK,roll[i]),q)
			var fraction := .315+.685*smoothstep(0.,.56,heat[i])
			skins[i].scale = Vector3(.625+.375*fraction,fraction,.625+.375*fraction)
			skins[i].rotation.z = -.58*roll[i]
			for h in 2: sacks[i*2+h].visible = occupant[3+i+3*h]>=0
			for h in 4:
				var a := TAU*h/4.+PI*.25
				var peg := goal(i)+at(cos(a)*5.83,sin(a)*5.83,.682)
				var at0 := deck.transform*Vector3(signf(cos(a))*1.31,1.176,signf(sin(a))*1.18)
				stretch(strings[i*4+h],peg,at0)
			if heat[i]>.1 and not returning&(1<<i): mask |= 1<<i
			fire[i].flow(clampf(heat[i]*1.43,0.,1.),false,clock0)
		else:
			for h in 4: strings[i*4+h].hide()
	display_switches(mask)
	var signature := mask+delivered*8
	if valve_mask==signature: return
	valve_mask = signature
	for i in 3:
		valves[i].rotation.y = PI*.5 if mask&(1<<i) else .0
		gauge[i].material_override = game.lens("61db96" if delivered&(1<<i) else "ffa632" if mask&(1<<i) else "dc6464",1.17)

func pack_extra(f: PackedFloat32Array):
	super.pack_extra(f)
	f.append_array([burners,returning,received,delivered,riders[0],riders[1],clock0])
	for i in 3: f.append_array([rise[i],vy[i],heat[i],drift[i],vx[i],roll[i],brake_time[i],cooldown_knob[i]])

func restore_extra(f: PackedFloat32Array,k: int):
	super.restore_extra(f,k)
	burners = int(f[k+4])&7
	returning = int(f[k+5])&7
	received = int(f[k+6])&7
	delivered = int(f[k+7])&received
	for p in 2:
		var basket := clampi(int(f[k+8+p]),-1,2)
		riders[p] = basket if basket>=0 and occupant[basket]>=0 and not (delivered&(1<<basket)) else -1
	clock0 = clampf(f[k+10],0.,600.)
	for i in 3:
		var off := k+11+i*8
		rise[i] = clampf(f[off],0.,13.51)
		vy[i] = clampf(f[off+1],-3.39,4.172)
		heat[i] = clampf(f[off+2],.0,1.01)
		drift[i] = clampf(f[off+3],-3.6,3.6)
		vx[i] = clampf(f[off+4],-9.,9.)
		roll[i] = clampf(f[off+5],-.5,.5)
		brake_time[i] = clampf(f[off+6],0.,1.3)
		cooldown_knob[i] = clampf(f[off+7],0.,.42)
	recount()
