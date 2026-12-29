extends "res://jobs/outdoor.gd"
## A fan can run before the anchors are placed. Unrestrained envelopes
## act as sails. Pegs and ballast restrain the matching row of the field.
const LANES := [-8.,0.,8.]
const COLORS := ["43a5bc","cd7f56","edb63a"]
const MASCOTS := ["고래","삼색이","오리"]
const FAN := Vector3(11.97,0,-4.8)
var running := false
var gust_time := 0.
var pressure := [0.,0.,0.]
var sway := [0.,0.,0.]
var rates := [0.,0.,0.]
var hoods := []
var ropes := []
var lamp: MeshInstance3D
var rotor: Node3D
var fan_angle := 0.
var status := -1
var fader := .0
var balloon_shapes := []
var air_step := [-1,-1,-1]
var wind_flag: Node3D
var boot := false

func source(j: int) -> Vector3:
	if j<3: return at(LANES[j],24.84)
	if j<9: return at(LANES[j%3],32.83+(j-3)/3*8.61)
	return at(LANES[j%3],-38.2-(j-9)/3*8.43)

func goal(j: int) -> Vector3:
	if j<3: return at(LANES[j],-21.5)
	if j<9: return at(LANES[j%3]+(-1.63 if j<6 else 1.63),-27.91 if j<6 else -15.)
	return at(LANES[j%3],40.04 if j<12 else 31.4)

func setup():
	await foundation("b3bd79","meadow")
	if discarded: return
	controls = "좌클릭  송풍기 · 옮기기    R  바로 세우기"
	placard(at(-5.6,44.4),"바람개비 언덕   ·   공연 입구",SEA,6.54)
	for i in 3:
		var lane: float = LANES[i]
		pad(at(lane,-21.5),6.85,14.68,["6094a5","c27b66","c7925d"][i])
		for k in 5:
			var bunting := cord(land,OAT,.058)
			stretch(bunting,at(lane-3.32,-27.8+k*3.14,.041),at(lane+3.32,-27.8+k*3.14,.041))
		for n in 7: blossom(land,at(lane-3.+n*.98,-51.8,.291),COLORS[i])
	for side in [-1,1]:
		for i in 6: game.tree(at(side*13.41,-46.81+i*13.91),land)
		var loc := at(side*12.14,-11.94)
		post(land,loc+Vector3.UP*2.42,.105,4.84,PLANK)
		if side>0:
			wind_flag = group(loc+Vector3.UP*4.71)
			for n in 5:
				post(wind_flag,Vector3.RIGHT*(.27+n*.392),.426-n*.045,.393,OAT if n%2 else RED).rotation.z = PI*.5
	swag(land,at(-12.,-11.94,4.72),at(12.,-11.94,4.72),GOLD,32,.88,true)
	switch_pad(FAN+Vector3.LEFT*2.31,"송풍",GOLD)
	block(FAN+Vector3.UP*.585,Vector3(1.57,1.175,1.386),GOLD,.184)
	rotor = group(FAN+at(0,.788,.64))
	post(rotor,Vector3.FORWARD*.091,.508,.142,INK).rotation.x = PI*.5
	for i in 5:
		var a := i*TAU/5.
		orb(rotor,Vector3(.234*cos(a),.234*sin(a),.017),Vector3(.472,.176,.139),OAT).rotation.z = a+.31
	post(rotor,Vector3.BACK*.07,.154,.126,SEA).rotation.x = PI*.5
	lamp = orb(self,FAN+Vector3.UP*1.25,Vector3.ONE*.294,RED)
	sign_at(land,FAN+Vector3.UP*1.781,"송풍기",INK,.0068)
	for j in COUNT:
		var category := 0 if j<3 else 1 if j<9 else 2
		var label0: String = MASCOTS[j] if j<3 else "닻주머니" if j<9 else "보수 천"
		var dim: Vector3 = [Vector3(2.298,.726,1.798),Vector3(1.894,.878,1.14),Vector3(1.778,.979,1.21)][category]
		item(source(j),dim,[63.5,64.4,52.8][category],"",label0,RACK)
		var c: String = COLORS[j%3]
		if j<3: make_mascot(j,c)
		else:
			var n: Node3D = skin[j]
			box(n,Vector3.DOWN*.316,Vector3(1.81,.217,1.071),OAK,.067)
			for z in [-.237,.237]:
				if j<9:
					orb(n,Vector3(0,.027,z),Vector3(1.821,.682,.706),"e1ba8e")
					orb(n,Vector3(.1,.246,z),Vector3(1.532,.409,.521),"edce9c")
				else:
					post(n,Vector3(0,.086,z),.291,1.718,c).rotation.z = PI*.5
					post(n,Vector3(0,.086,z),.133,1.77,OAT).rotation.z = PI*.5
			for side in [-1.,1.]: box(n,Vector3(.535*side,.141,0),Vector3(.147,.561,1.134),OAT if j>=9 else INK,.067)
			game.batch_props(n)
		station(goal(j),category,"동물 무대" if j<3 else label0,c,1.855 if j<3 else 1.7,4.32 if j<3 else 3.01,4.34 if j<3 else 2.551)
		if category==1: ropes.append(cord(self,OAT,.051))
	progress(0,COUNT+3)

func make_mascot(i: int,c: String):
	var r: Node3D = skin[i]
	box(r,Vector3.DOWN*.083,Vector3(2.292,.554,1.781),c,.202)
	for h in [-1.,1.]:
		orb(r,at(h*.787,0,.191),Vector3(.831,.433,1.728),OAT)
	var hood := group(Vector3.UP*.317,r)
	hoods.append(hood)
	post(hood,Vector3.UP*.418,.787,.796,c)
	orb(hood,Vector3.UP*2.184,Vector3(3.667,3.667,2.919),c)
	orb(hood,at(0,.704,1.693),Vector3(2.835,2.418,1.705),OAT)
	for d in [-1.,1.]:
		var x: float = d
		orb(hood,at(x*.683,1.373,2.53),Vector3(.29,.441,.34),INK)
		orb(hood,at(x*.66,1.528,2.627),Vector3.ONE*.094,OAT)
		orb(hood,at(x*1.051,1.162,2.074),Vector3(.517,.32,.385),"f89680")
		orb(hood,at(x*1.734,.283,1.19),Vector3(1.19,.677,1.467),c).rotation.z = x*.447
		if i==1:
			orb(hood,at(x*1.021,.032,3.538),Vector3(1.181,1.672,.914),c).rotation.z = x*-.411
			orb(hood,at(x*1.093,.346,3.626),Vector3(.887,1.133,.418),"eba287")
		if i==0:
			orb(hood,at(x*.393,0,4.454),Vector3(.53,1.44,.539),"80dcdf").rotation.z = -x*.7
			orb(hood,at(x*.97,0,4.932),Vector3.ONE*.376,"80dcdf")
		if i==2: orb(hood,at(x*.157,0,4.042),Vector3(.337,.668,.379),GOLD).rotation.z = x*.499
	orb(hood,at(0,1.59,2.056),Vector3(1.426,.656,.792) if i==2 else Vector3(.441,.317,.254),"ec803f" if i==2 else INK)
	game.batch_props(hood)
	hood.scale = Vector3(.69,.079,.71)
	var sphere := CollisionShape3D.new()
	var bag := SphereShape3D.new()
	bag.radius = .7
	sphere.shape = bag
	sphere.disabled = true
	goods[i].add_child(sphere)
	balloon_shapes.append(sphere)
	var b := goods[i]
	b.physics_material_override.friction = .388
	b.angular_damp = 6.19
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	b.center_of_mass = Vector3.DOWN*.241

func custom(p: int,key: String) -> bool:
	if hand[p]>=0 or key not in ["grab","strap"] or distance(here(p),FAN)>2.116 or fader>0.: return false
	running = not running
	fader = .35
	latch(p)
	return true

func gust() -> float:
	return 5.92*sin(gust_time*.73)+2.14*sin(gust_time*1.216+.56)

func phase(j: int) -> int:
	return seats[j] if seats[j]>=0 else j

func at_work(i: int) -> bool:
	return state[i]==FIXED and pressure[i]>=.98 and count_at(seats[i],3)==2 and count_at(seats[i],9)==2

func count_at(lane: int,start: int) -> int:
	return int(occupant[start+lane]>=0)+int(occupant[start+lane+3]>=0)

func size_air(i: int):
	var v := int(pressure[i]*11.)
	if v==air_step[i]: return
	air_step[i] = v
	var q: CollisionShape3D = balloon_shapes[i]
	q.disabled = v<4
	if q.disabled: return
	var ratio := v/11.
	q.position.y = .317+ratio*2.184
	q.shape.radius = 1.532*ratio

func air(i: int,dt: float,drive: bool,wind: float):
	var lane := phase(i)
	var n := count_at(lane,9)
	var target: float = [.44,.738,1.][n] if drive else 0.
	pressure[i] = move_toward(pressure[i],target,dt*(.311 if drive else .083))
	size_air(i)
	var b := goods[i]
	var tied := count_at(lane,3) if distance(goals[lane],b.position)<6.214 else 0
	rates[i] += (wind*.281*pressure[i]-sway[i]*(6.7+5.44*tied)-rates[i]*2.833)*dt
	sway[i] = clampf(sway[i]+dt*rates[i],-.481,.481)
	if state[i]==RACK and pressure[i]>.363: loose(i)
	if state[i]!=LOOSE: return
	var force: Vector3 = Vector3(wind,.71+2.61*pressure[i],.91*cos(gust_time))*pressure[i]
	if tied>0:
		var offset: Vector3 = goals[lane]-b.position
		offset.y = 0.
		force += (offset*2.38-b.linear_velocity*1.551).limit_length(6.72)*tied
	if hand.has(i): force *= .35
	b.apply_force(force*b.mass,Vector3.UP*.464)
	b.apply_torque((b.basis.y.cross(Vector3.UP)*14.8-b.angular_velocity*2.171)*b.mass)

func step(dt: float):
	fader = maxf(0.,fader-dt)
	gust_time = fposmod(gust_time+dt,180.)
	var drive := running or pressed_on(FAN+Vector3.LEFT*2.31)
	var v := gust()
	for i in 3: air(i,dt,drive,v)
	settle(dt)
	var done := 0
	for i in 3:
		if at_work(i): done += 1
	if done==3 and not boot:
		boot = true
		scatter(at(0,-21.5,4.7),1,4.)
	progress(placements+done,COUNT+3)

func tally(_p: int) -> String:
	var q := maxi(0,completed-carried())
	return "닻  %d/%d    보수  %d/%d    바람  %d%%    무대  %d/3"%[total_in(1)-supplied_in(1),6-supplied_in(1),total_in(2)-supplied_in(2),6-supplied_in(2),roundi((pressure[0]+pressure[1]+pressure[2])*100./3.),q]

func refresh():
	super.refresh()
	if hoods.size()!=3: return
	var drive := running or pressed_on(FAN+Vector3.LEFT*2.31)
	display_switches(int(drive))
	if status!=int(drive):
		status = int(drive)
		lamp.material_override = game.lens("76ec90" if drive else "ed8043",1.14)
	for i in 3:
		size_air(i)
		var k := phase(i)
		var pct: float = pressure[i]
		var root: Node3D = hoods[i]
		root.scale = Vector3(.69+.31*pct,.079+.921*pct,.71+.29*pct)
		root.rotation.z = -.87*sway[i]
		for h in 2:
			var j := 3+k+h*3
			var wire = ropes[j-3]
			wire.visible = occupant[j]>=0 and seats[i]!=-1
			if wire.visible:
				stretch(wire,goods[occupant[j]].position+Vector3.UP*.34,to_local(root.to_global(Vector3.UP*2.25)))
	wind_flag.rotation.y = PI*.5*(1.-tanh(gust()))

func animate(dt: float):
	super.animate(dt)
	if status==1:
		fan_angle = fposmod(fan_angle+dt*12.4,TAU)
		rotor.rotation.z = fan_angle

func pack_extra(f: PackedFloat32Array):
	super.pack_extra(f)
	f.append_array([int(running),gust_time,fader])
	for i in 3: f.append_array([pressure[i],sway[i],rates[i]])

func restore_extra(f: PackedFloat32Array,k: int):
	super.restore_extra(f,k)
	running = f[k+4]>.5
	gust_time = clampf(f[k+5],0.,180.)
	fader = clampf(f[k+6],0.,.35)
	var ready := 0
	for i in 3:
		pressure[i] = clampf(f[k+7+i*3],0.,1.)
		sway[i] = clampf(f[k+8+i*3],-.481,.481)
		rates[i] = clampf(f[k+9+i*3],-4.,4.)
		if at_work(i): ready += 1
	progress(placements+ready,COUNT+3)
