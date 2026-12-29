extends "res://jobs/events.gd"
## Build it in any order. The dais hoists the finished top rail from either
## a high lift or its ground cradle. Matching pairs can swap places.
const COUNT := 14
const ROSA := "cf5d78"
const PEARL := "fff3de"
const LOTUS := "ebaab4"
const GREEN := "508468"
const FEET := [Vector3(-12,0,-28),Vector3(12,0,-28)]
const NAMES := ["꽃기둥","꽃기둥","아치 가로대","버진 로드","손님 긴 의자","손님 긴 의자","손님 긴 의자","손님 긴 의자","부케 화병","부케 화병","왼쪽 전등","오른쪽 전등","축하 케이크","음향 장치"]
const SIZE := [Vector3(1.01,2.98,1.01),Vector3(1.01,2.98,1.01),Vector3(5.74,.59,.54),Vector3(2.95,.57,.6),
	Vector3(3.09,1.03,.86),Vector3(3.09,1.03,.86),Vector3(3.09,1.03,.86),Vector3(3.09,1.03,.86),Vector3(.884,1.28,.84),Vector3(.884,1.28,.84),
	Vector3(.95,2.59,.95),Vector3(.95,2.59,.95),Vector3(1.33,1.38,1.33),Vector3(1.08,1.29,.89)]
const POSES := [Vector2(-2.53,-37),Vector2(2.53,-37),Vector2(0,-37),Vector2(0,-27),Vector2(-5.5,-27),Vector2(5.5,-27),Vector2(-5.5,-21),Vector2(5.5,-21),
	Vector2(-3.,-17.),Vector2(3.,-17.),Vector2(-10.,-35.),Vector2(10.,-35.),Vector2(6.,-37.),Vector2(-6.,-37.)]
var circuit := 0
var charge := [0.,0.]
var scene_flags := -1
var top_y := 0.
var runner: Node3D
var lit := []
var allocated := PackedInt32Array()
var dancers := []
var confetti_seen := false

func source(j: int) -> Vector3:
	return at((j%5-2)*8.,21.4+9.77*(j/5))

func stock_material(j: int) -> int:
	if j in [10,11,13]: return Flotation.METAL
	if j in [2,3]: return Flotation.FABRIC
	if j in [8,9]: return Flotation.GLASS
	return Flotation.TIMBER

func family(j: int) -> int:
	if j<2: return 0
	if j in [4,5,6,7]: return 4
	if j in [8,9]: return 8
	return j

func color(j: int) -> String:
	return ROSA if j in [0,1,2,3,12] else PLANK if j in [4,5,6,7] else SKY if j in [10,11,13] else GREEN

func install_resident(j: int):
	allocated[j] = j
	super.install_resident(j)

func setup():
	await foundation("a7c77b","meadow")
	if discarded: return
	controls = "좌클릭  옮기기     장식 발판  ·  두 회로"
	placard(at(-7.,48.),"들꽃마당  ·  예식 준비",ROSA,5.98)
	allocated.resize(COUNT)
	allocated.fill(-1)
	for side in [-1,1]:
		for j in 9:
			var pos := at(side*24.8,j*10.04-42.3)
			if j%3==0: game.tree(pos,land)
			else: orb(land,pos+Vector3.UP*.79,Vector3(2.78,1.94,2.41),GREEN)
		for j in 4:
			var pos := at(side*18.7,18.5-j*17.)
			post(land,pos+Vector3.UP*1.99,.123,4.,PLANK)
			if j: swag(land,pos+Vector3.UP*3.8,pos+at(0,17.,3.8),ROSA,24,1.1)
		for gap_side in [-1,1]:
			var z: float = gap_side*8.
			var x: float = side*13.1-gap_side*4.68
			var width: float = 22.4 if gap_side==side else 12.6
			block(at(x,z,.49),Vector3(width,.98,1.34),GREEN,.23)
			for k in int(width*.7):
				var site := at(x-width*.5+.83+k*1.42,z,.91)
				orb(land,site,Vector3(1.57,.65,1.39),"679c4e")
				blossom(land,site+at(0,.64,.14),ROSA if k%2==0 else PEARL,.075)
		switch_pad(FEET[(side+1)/2],"축등  "+("왼쪽" if side<0 else "오른쪽"),ROSA)
		var strand := group()
		lit.append(strand)
		swag(strand,at(side*10.,-35.,2.57),at(side*2.53,-37.,3.18),GOLD,18,.68,true)
		for j in 9:
			var x: float = side*(2.57+.91*j)
			orb(strand,at(x,-36.95+j*.24,3.04-.067*j-.69*sin(PI*j/8.)),Vector3.ONE*.189,OAT).material_override = game.lens("ffe491",2.8)
		strand.hide()
	# A central aisle through the hedge has to fit the span of the arch.
	# The two side gaps alternate. Long pieces can always go around the edge.
	runner = group(at(0,-24.4,.035))
	box(runner,Vector3.ZERO,Vector3(3.24,.042,20.),"cd6282")
	for side in [-1,1]: box(runner,at(1.48*side,0,.029),Vector3(.064,.027,19.89),GOLD)
	runner.hide()
	for j in COUNT:
		if slice_until and await build_pause(): return
		var size: Vector3 = SIZE[j]
		var mass := 54. if j==2 else 42. if j in [0,1,4,5,6,7] else 32. if j in [3,12] else 16.
		var src := source(j)
		item(src,size,mass,"",NAMES[j],RACK)
		if j in [0,1,8,9,10,11,12]:
			goods[j].center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
			goods[j].center_of_mass = Vector3.DOWN*size.y*.21
		decorate(j,skin[j])
		game.batch_props(skin[j])
		var spot := at(POSES[j].x,POSES[j].y)
		slot_tag(spot,NAMES[j],color(j),maxf(2.55,size.x+.91),2.83,1.53 if j!=2 else 3.97)
		pad(src,maxf(3.,size.x+.65),2.44,"adbd89",color(j))
	for side in [-1,1]:
		var doll := group(at(.58*side,-34.8))
		dancers.append(doll)
		post(doll,Vector3.UP*.47,.329,.716,PEARL if side==1 else INK)
		orb(doll,Vector3.UP*1.16,Vector3(.853,.848,.86),OAT)
		for k in [-1,1]:
			orb(doll,at(k*.236,0,1.49),Vector3(.261,.359,.256),OAT)
			orb(doll,at(k*.127,.395,1.16),Vector3(.058,.107,.054),INK)
		orb(doll,at(0,.406,1.079),Vector3(.089,.065,.063),"874b43")
		for k in [-1,1]:
			orb(doll,at(k*.21,.346,1.086),Vector3(.126,.068,.078),LOTUS)
			orb(doll,at(k*.337,.131,.558),Vector3(.199,.41,.225),PEARL if side==1 else INK).rotation.z = k*.331
			orb(doll,at(k*.304,.229,.446),Vector3(.201,.24,.202),OAT)
			orb(doll,at(k*.172,.12,.116),Vector3(.311,.209,.42),ROSA if side==1 else INK)
		if side==1:
			orb(doll,at(0,-.019,.34),Vector3(1.016,.56,.82),PEARL)
			for h in 4: blossom(doll,at(-.246+h*.157,.229,1.457-.046*cos(h*1.213)),ROSA if h%2 else LOTUS,.059)
		else:
			box(doll,at(0,.33,.68),Vector3(.316,.153,.122),ROSA,.065)
			post(doll,Vector3.UP*1.485,.409,.088,INK)
			post(doll,Vector3.UP*1.639,.302,.314,INK)
			post(doll,Vector3.UP*1.54,.307,.081,GOLD)
		blossom(doll,at(.179,.354,.79),ROSA,.061)
		doll.hide()
	progress(0,COUNT+2)

func decorate(j: int,n: Node3D):
	if j<2 or j in [10,11]:
		var h: float = SIZE[j].y
		post(n,Vector3.ZERO,.154 if j<2 else .072,h*.98,PEARL if j<2 else INK)
		for side in [-1,1]:
			post(n,Vector3.UP*side*(h*.5-.08),.39 if side<0 else .24,.161,GOLD)
		if j<2:
			for k in 6:
				var y := -.97+k*.39
				orb(n,at(.196*cos(k*3.),.102,y),Vector3(.37,.43,.35),GREEN)
				blossom(n,at(.197*sin(k*4.),.281,y),[LOTUS,ROSA,PEARL][k%3],.127)
		else:
			orb(n,Vector3.UP*(h*.5-.348),Vector3(.69,.61,.69),OAT)
			post(n,Vector3.UP*(h*.5-.071),.391,.091,IRON)
	elif j==2:
		box(n,Vector3.ZERO,SIZE[j]*Vector3(1,.4,.97),OAK)
		for k in 14:
			var x := -2.58+k*.395
			orb(n,at(x,0,.097),Vector3(.53,.414,.554),GREEN)
			blossom(n,at(x,.23,.056*sin(k*1.1)),[ROSA,PEARL,LOTUS][k%3],.126)
	elif j==3:
		post(n,Vector3.ZERO,.291,2.91,ROSA).rotation.z = PI*.5
		for side in [-1,1]: post(n,Vector3.RIGHT*1.22*side,.303,.162,PEARL).rotation.z = PI*.5
	elif j<=7:
		box(n,Vector3.DOWN*.053,Vector3(3.,.166,.83),OAK)
		box(n,at(0,.071,.059),Vector3(2.97,.159,.642),PEARL,.067)
		box(n,at(0,-.356,.29),Vector3(3.,.439,.112),PLANK)
		for side in [-1,1]:
			for axis in [-1,1]: post(n,at(side*1.24,axis*.27,-.31),.068,.419,PLANK)
	elif j<=9:
		post(n,Vector3.DOWN*.238,.29,.816,PEARL)
		orb(n,Vector3.UP*.19,Vector3(.72,.59,.73),GREEN)
		for k in 5: blossom(n,at(.276*cos(k*1.25),.216,.26+.18*sin(k*1.25)),[LOTUS,ROSA,PEARL][k%3],.112)
	elif j==12:
		post(n,Vector3.DOWN*.46,.641,.461,PEARL)
		post(n,Vector3.ZERO,.47,.471,PEARL)
		post(n,Vector3.UP*.395,.322,.344,PEARL)
		for k in 9: blossom(n,at(.486*cos(k*.721),.485*sin(k*.721),-.191),ROSA,.064)
		blossom(n,Vector3.UP*.614,ROSA)
	else:
		box(n,Vector3.ZERO,SIZE[j],INK,.086)
		for y in [-.256,.29]:
			post(n,at(0,.451,y),.242,.047,IRON).rotation.x = PI*.5
			post(n,at(0,.48,y),.095,.054,GOLD).rotation.x = PI*.5

func seated_at_slot(j: int) -> int:
	for k in COUNT:
		if family(j)!=family(k) or allocated.has(k): continue
		var gap: Vector3 = goods[j].position-goals[k]
		var radius := 1.23 if j!=2 else 1.91
		if flat(gap).length_squared()>radius*radius: continue
		if absf(gap.y-.5*dims[j].y)<.55 or (j==2 and absf(gap.y-3.374)<.68): return k
	return -1

func step(dt: float):
	for j in COUNT:
		if state[j]!=LOOSE: continue
		var dest := seated_at_slot(j)
		if not resting(j,dt,dest>=0,.29): continue
		allocated[j] = dest
		var height := dims[j].y*.5+.052
		pin(j,FIXED,Transform3D(Basis.IDENTITY,goals[dest]+Vector3.UP*height))
		latch(last_owner.get(j,last_actor))
	if state[2]==FIXED and state[0]==FIXED and state[1]==FIXED:
		top_y = move_toward(top_y,3.06,dt*1.61)
		goods[2].position.y = top_y+.34
	for i in 2:
		if circuit&(1<<i) or state[10+i]!=FIXED or top_y<3.: continue
		charge[i] = move_toward(charge[i],1. if pressed_on(FEET[i]) else 0.,dt*1.49)
		if charge[i]>=1.:
			circuit |= 1<<i
			latch()
	progress(count_fixed()+(circuit&1)+((circuit>>1)&1),COUNT+2)

func tally(_pn: int) -> String:
	if top_y<3.: return "들꽃마당  %d / %d    ·    기둥과 아치"%[net_fixed_count(),needed()]
	return "예식장  %d / %d    ·    축등 %d / 2"%[net_fixed_count(),needed(),(circuit&1)+(circuit>>1)]

func refresh():
	if not runner or not is_instance_valid(runner) or goods.size()!=COUNT: return
	var n := count_fixed()
	if n!=marked_done:
		marked_done = n
		for i in COUNT: tags[i].visible = not allocated.has(i)
		runner.visible = state[3]==FIXED
		skin[3].visible = not runner.visible
	if scene_flags!=circuit:
		display_switches(circuit)
		for k in 2: lit[k].visible = (circuit&(1<<k))!=0
		scene_flags = circuit
	if n==COUNT and circuit==3:
		if not confetti_seen:
			scatter(at(0,-35.,1.5),21)
			confetti_seen = true
		for k in 2:
			dancers[k].show()
			dancers[k].rotation.y = .41*sin(time_here*2.4+k*PI)
			dancers[k].position.y = absf(.114*sin(time_here*4.1+k*1.57))

func pack_extra(f: PackedFloat32Array):
	f.append_array([circuit,top_y,charge[0],charge[1]])
	for i in 4:
		var word := 0
		for k in 4:
			if i*4+k<COUNT: word |= (allocated[i*4+k]+1)<<(4*k)
		f.append(word)

func restore_extra(f: PackedFloat32Array,k: int):
	circuit = int(f[k])&3
	top_y = clampf(f[k+1],0.,3.06)
	for i in 2: charge[i] = clampf(f[k+i+2],0.,1.)
	for i in COUNT:
		var token := ((int(f[k+4+i/4])>>(4*(i%4)))&15)-1
		allocated[i] = token if token>=0 and token<COUNT and family(token)==family(i) and state[i]==FIXED else -1
	marked_done = -1
	progress(count_fixed()+(circuit&1)+((circuit>>1)&1),COUNT+2)
