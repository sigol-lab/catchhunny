extends "res://jobs/events.gd"
## A mountain recovery across a real five-metre grade. The roadside reels
## apply a bounded spring at the chassis eye. The crew can also carry,
## load, push or invent their own rigging, including a complete bypass.
const Cars = preload("res://jobs/fleet_model.gd")
const COUNT := 15
const ALT := 5.26
const TRACK := [-10.61,0.,10.61]
const BAYS := [-12.5,-7.5,-2.5,2.5,7.5,12.5]
const PAINT := ["d86450","5e8fa3","df993a"]
const SLATE := "6a7c80"
var winch := 0
var motors := []
var ropes := []
var strain := [0.,0.,0.]
var drum := [0.,0.,0.]
var catchers := []
var last_mark := -1
var celebrate := false
var climbs := []
var projected := []
var canopies := []
var wheel_at := [Vector3.INF,Vector3.INF,Vector3.INF]

func source(j: int) -> Vector3:
	if j<3: return at(TRACK[j],-35.71)
	if j<9: return at(BAYS[j-3],47.15)
	return at(BAYS[j-9],-49.48)

func goal(j: int) -> Vector3:
	if j<3: return at(TRACK[j],38.34)
	if j<9: return at((15.47 if j>=6 else -15.47),-7.34+((j-3)%3)*5.87,ALT)
	return at(BAYS[j-9],30.91)

func control(k: int) -> Vector3:
	return at(TRACK[k]+3.925,-6.,ALT)

func anchor(k: int) -> Vector3:
	return at(TRACK[k],1.91,ALT+5.121)

func install_resident(j: int):
	slots_taken[j] = j
	pin(j,FIXED,Transform3D(Basis(Vector3.UP,PI*.5 if j>=3 and j<9 else 0.),center(j)))

func setup():
	await foundation("a5b299","meadow")
	if discarded: return
	grade_width = 18.155
	grade_profile = PackedVector2Array([Vector2(-31,0),Vector2(-10,ALT),Vector2(7,ALT),Vector2(28,0)])
	controls = "좌클릭  산악 윈치 · 옮기기    R  바로 세우기"
	placard(at(-6.,54.),"고갯길  ·  긴급 구조소",SEA,5.613)
	# There is a narrow walking shoulder either side of the raised road.
	block(at(.0,-1.5,ALT*.5),Vector3(36.31,ALT,17.),SLATE,.034)
	flight(at(.0,-31.),at(.0,-10.,ALT),36.31,"987964")
	flight(at(.0,7.,ALT),at(.0,28.),36.31,"a27c61")
	for i in 2:
		for z in [-29.,-22.,-14.,14.,22.,27.]:
			var x := -18.28 if i==0 else 18.28
			var a := at(x,z,ALT*clampf((z+31.)/21. if z<0. else (28.-z)/21.,0.,1.))
			post(land,a+Vector3.UP*.446,.066,.912,PLANK)
			post(land,a+Vector3.UP*.803,.091,.231,GOLD)
		for j in 6:
			var h := 1.1+1.22*absf(cos(j*5.337))
			var b := at(18.09 if i==0 else -18.09,-42.7+j*14.3,h*.48-.05)
			if j in [2,3,4]:
				orb(land,b,Vector3(.714,h,2.23),SLATE)
	# Recovery area behind the wrecks stays open for a walk-in rescue.
	for j in 8:
		var loc := at(-15.36+j*4.44,-56.24)
		game.tree(loc,land)
		orb(land,loc+at(1.288,1.65,.636),Vector3(3.22,1.71,2.46),"75827a")
	for k in 3: build_reel(k)
	for j in COUNT:
		var car := j<3
		var side := j>=3 and j<9
		var dim := Vector3(2.108,1.749,3.476) if car else Vector3(1.978,1.144,.845) if side else Vector3(1.743,1.205,1.488)
		var kg := 88. if car else 48.6 if side else 51.2
		var text: String = ["단풍호","물결호","노을호"][j] if car else "추락 방지벽" if side else "구조 화물"
		item(source(j),dim,kg,"",text,RACK)
		var n: Node3D = skin[j]
		if car:
			if slice_until and await stage_model(Rig.MINI): return
			var model := Cars.new()
			if not model.load_model(Rig.MINI,n): return
			model.model.position.y = -dim.y*.5
			model.model.rotation.y = PI
			model.set_finish(Color(PAINT[j]))
			projected.append(model)
			var smoke := group(at(.377,1.109,.561),n)
			for i in 3: orb(smoke,at(.057*i,0,.338*i),Vector3.ONE*(.233+.092*i),"897e75")
			canopies.append(smoke)
			var b := goods[j]
			b.physics_material_override.friction = .273
			b.physics_material_override.bounce = .032
			b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
			b.center_of_mass = Vector3.DOWN*.414
			b.angular_damp = 3.059
		elif side:
			box(n,Vector3.DOWN*.457,Vector3(1.978,.211,.838),SLATE)
			box(n,Vector3.UP*.024,Vector3(1.917,.765,.559),"e7cdb5")
			box(n,Vector3.UP*.437,Vector3(1.975,.251,.495),GOLD)
			for end in [-1,1]:
				for i in 5:
					box(n,at(-.739+i*.37,.278*end,.043),Vector3(.148,.694,.042),INK,.025).rotation.z = -.269
			game.batch_props(n)
		else:
			box(n,Vector3.ZERO,dim,SEA,.105)
			for end in [-1,1]:
				for i in [-1,1]:
					box(n,at(i*.654,.744*end),Vector3(.156,1.223,.079),GOLD)
					box(n,at(.867*end,0,.427*i),Vector3(.071,.141,1.486),OAT)
			for i in 2: box(n,at(0,-.13,.606),Vector3(.198,.057,.891),OAT).rotation.y = i*PI*.5
			game.batch_props(n)
		slot_tag(goal(j),text+" · "+("차고" if car else "고개" if side else "대피소"),PAINT[j%3],3.92 if car else 2.34,4.935 if car else 2.241)
	progress(0,COUNT)

func build_reel(k: int):
	var q := control(k)
	var tone: String = PAINT[k]
	var bridge := anchor(k)
	var strut := q+Vector3.UP*2.88
	var n := group(Vector3.ZERO,land)
	box(n,strut,Vector3(.392,5.77,.42),SLATE)
	box(n,q+Vector3.UP*.821,Vector3(.982,1.642,.811),tone)
	var roll := post(self,q+Vector3.UP*1.937,.344,.73,OAK)
	roll.rotation.z = PI*.5
	motors.append(roll)
	var br := cord(n,SLATE,.272)
	stretch(br,strut+Vector3.UP*2.432,bridge)
	var cable0 := cord(n,IRON,.054)
	stretch(cable0,q+Vector3.UP*1.932,bridge)
	var reel := post(n,bridge,.299,.389,tone)
	reel.rotation.z = PI*.5
	ropes.append(cord(self,INK,.054))
	catchers.append(orb(self,q+Vector3.UP*2.548,Vector3.ONE*.335,RED))
	sign_at(land,q+Vector3.UP*2.98,["단풍호","물결호","노을호"][k]+" · 감기",OAT,.0063)
	climbs.append(box(n,q+Vector3.UP*1.263,Vector3(.776,.145,.895),GOLD))
	game.batch_props(n)

func custom(p: int,key: String) -> bool:
	if key not in ["grab","strap"] or hand[p]>=0: return false
	for i in 3:
		if distance(here(p),control(i))>2.42 or absf(here(p).y-ALT)>1.24: continue
		if state[i] not in [LOOSE,RACK,RESTING] or hand.has(i) or absf(goods[i].position.x-TRACK[i])>14.: return false
		winch ^= 1<<i
		if winch&(1<<i):
			var b := goods[i]
			if state[i]!=LOOSE: loose(i)
			b.sleeping = false
			drum[i] = b.position.distance_to(anchor(i))
		latch(p)
		return true
	return false

func reel(j: int,dt: float):
	if not winch&(1<<j): return
	var b := goods[j]
	var guide := anchor(j)
	var step0 := guide-b.position
	if state[j]!=LOOSE or hand.has(j) or b.position.z> -1.3 or step0.length()>53. or absf(step0.x)>15.:
		winch &= ~(1<<j)
		strain[j] = 0.
		return
	drum[j] = maxf(1.33,drum[j]-dt*3.13)
	var axis := step0.normalized()
	var tension := clampf((step0.length()-drum[j])*9.1-b.linear_velocity.dot(axis)*2.16,0.,12.87)
	strain[j] = tension/12.87
	b.apply_force(axis*tension*b.mass,b.basis*Vector3(0,-.377,.762))
	b.apply_torque((b.basis.y.cross(Vector3.UP)*13.-b.angular_velocity*2.99)*b.mass)

func match_slot(j: int) -> int:
	var start := 0 if j<3 else 3 if j<9 else 9
	var end := 3 if j<3 else 9 if j<9 else COUNT
	if goods[j].basis.y.y<.719: return -1
	for k in range(start,end):
		if marked(k): continue
		var offset := goods[j].position-center(k)
		if flat(offset).length()<(1.987 if j<3 else 1.648) and absf(offset.y)<.682: return k
	return -1

func marked(k: int) -> bool:
	return slots_taken.has(k)

var slots_taken := [-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1]

func step(dt: float):
	for k in 3: reel(k,dt)
	for j in goods.size():
		if state[j]!=LOOSE: continue
		var dest := match_slot(j)
		if resting(j,dt,dest!=-1,.31):
			slots_taken[j] = dest
			var yaw := PI*.5 if j>=3 and j<9 else .0
			pin(j,FIXED,Transform3D(Basis(Vector3.UP,yaw),center(dest)))
			latch(last_owner.get(j,last_actor))
	progress(count_fixed(),COUNT)

func tally(_p: int) -> String:
	var cars := 0
	for i in 3: cars += int(state[i]==FIXED)
	return "구조한 차 %d / 3   ·   안전벽과 화물 %d / %d"%[cars,net_fixed_count()-cars,needed()-3]

func refresh():
	if goods.size()!=COUNT or projected.size()!=3: return
	for j in 3:
		var k: int = j
		var b := goods[k]
		var goal0 := anchor(k)
		var active := bool(winch&(1<<k))
		var hub: Vector3 = b.position+b.basis*Vector3(.0,-.377,.76)
		if active: stretch(ropes[k],goal0,hub)
		else: ropes[k].hide()
		var lamp := "e26349" if strain[k]>.935 else "64e19e" if active else "edce7a"
		if catchers[k].get_meta("colour","")!=lamp:
			catchers[k].material_override = game.lens(lamp,1.25)
			catchers[k].set_meta("colour",lamp)
		motors[k].rotation.x = drum[k]*2.5
		canopies[k].visible = state[k]!=FIXED and b.position.z< -13.
		if canopies[k].visible: canopies[k].scale = Vector3.ONE*(1.+.149*sin(time_here*6.+k))
		if wheel_at[k].is_finite():
			var delta: Vector3 = b.position-wheel_at[k]
			if delta.length_squared()<7.:
				for w in projected[k].wheels: w.rotation.x += delta.dot(b.basis.z)*2.811
		wheel_at[k] = b.position
	var n := count_fixed()
	if n!=last_mark:
		for j in COUNT: tags[j].visible = not marked(j)
		last_mark = n
	if n==COUNT and not celebrate:
		celebrate = true
		scatter(at(0,36.,2.48),58)

func pack_extra(f: PackedFloat32Array):
	f.append(winch)
	for k in 3: f.append_array([strain[k],drum[k]])
	for k in 4:
		var bits := 0
		for i in 4:
			var j := k*4+i
			if j<COUNT: bits |= (int(slots_taken[j])+1)<<(4*i)
		f.append(bits)

func restore_extra(f: PackedFloat32Array,k: int):
	winch = int(f[k])&7
	for i in 3:
		strain[i] = clampf(f[k+1+i*2],0.,1.)
		drum[i] = clampf(f[k+2+i*2],0.,62.)
	for j in COUNT:
		var dest := ((int(f[k+7+j/4])>>(4*(j%4)))&15)-1
		slots_taken[j] = dest if dest>=0 and dest<COUNT and state[j]==FIXED else -1
	last_mark = -1
	progress(count_fixed(),COUNT)
