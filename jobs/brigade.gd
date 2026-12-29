extends "res://jobs/field.gd"
## Both jets use ballistic contact points calculated on the host. The
## double-ring fire needs simultaneous hits, never a remembered second shot.
const Firelight = preload("res://jobs/firelight.gd")
var LOTS := 9
const HOT := 7
var FIRES := LOTS*HOT
const TANK := 5.54
var COUNT := FIRES*2
var vents := []
var cores := []
var rotors := []
var steam_jets := []
const SKYLINE := "494955"
const GOLDEN := "ffb733"
var ashes := []
var halos := []
var valves := []
var lamps := []
var hoses := []
var hand_jets := []
var hose_users := [-1,-1]
var flowing := 0
var hit_by := [-1,-1]
var spray_time := PackedFloat32Array()
var finished_count := 0
var supplies := 0
var active_count := 0
var glow: StandardMaterial3D

func dock(lot: int) -> float:
	return 53.94-13.478*lot

func park_at(lot: int,lane: int) -> Vector3:
	return at(TANK*(lane*2-1),dock(lot))

func pump(lot: int) -> Vector3:
	return at(2.981,dock(lot)+1.562)

func crate_spot(lot: int) -> Vector3:
	return at(0,dock(lot)-5.657)

func safe_at(lot: int) -> Vector3:
	return at(0,dock(lot)+3.14)

func hotspot(id: int) -> Vector3:
	var row := id/HOT
	var k := id%HOT
	if k==6:
		return at(0,dock(row)-8.287)
	var side := -1 if k<3 else 1
	var idx := k%3
	var off := 0.36*sin(row*4.633+k*0.7)
	var near_x := [2.936,9.846,12.327]
	var near_z := [5.731,8.663,4.516]
	var far_x := [3.426,8.449,outer_x(row)]
	var far_z := [8.736,5.296,7.145]
	var x: float = far_x[idx] if alt else near_x[idx]
	var z: float = far_z[idx] if alt else near_z[idx]
	return at(side*(x+off),dock(row)-z+0.432*cos(row+2.711*k))

func outer_x(row: int) -> float:
	return 12.447+0.963*sin(2.862*row)

func heat(id: int):
	var big := id%HOT==HOT-1
	var point := hotspot(id)
	var scale := 1.263 if big else 0.913
	var ring := group(point,land)
	post(ring,Vector3.UP*0.069,1.244*scale,0.111,SKYLINE)
	for k in 9:
		var a := k*TAU/9
		orb(ring,at(cos(a)*1.071*scale,sin(a)*1.071*scale,0.127),Vector3(0.486,0.29,0.437),IRON if (k+id)%2 else "867f70")
	var flame := Firelight.new()
	flame.ignite(self,point+Vector3.UP*.151,1.86*scale,2.18*scale,id+.47)
	if big:
		flame.illuminate(4.83,1.83)
	ashes.append(flame)
	if big:
		# Leave a low stack of blackened timber on the pad after it cools.
		for level in 2:
			for sign0 in [-1,1]:
				var angle := PI*.5*level+.08*cos(id*2.6+level)
				var along := Vector3.BACK.rotated(Vector3.UP,angle)
				var pos := Vector3(.39*sign0,.239+level*.214,0.).rotated(Vector3.UP,angle)
				var length := 1.95+.128*sin(id+level*3+sign0)
				post(ring,pos,.118,length,"443733").rotation = Vector3(PI/2,angle,0)
				for side in [-1.,1.]:
					post(ring,pos+along*side*length*.5,.097,.019,"91634b").rotation = Vector3(PI/2,angle,0)
		for x in [-1,1]:
			halos.append(orb(self,point+at(x*0.471,0,scale*2.69),Vector3.ONE*0.572,OAT))
	else:
		if alt:
			for k in 3:
				post(ring,at(0,0,0.231),0.126,1.967,PLANK).rotation = Vector3(PI/2,k*PI/3,0)
		else:
			for k in range(-1,2):
				post(ring,at(0.439*k,0,0.364),0.208,0.513,IRON)

func vent_pos(id: int) -> Vector3:
	var lot := id/HOT
	var num := id%HOT
	var k := num%3
	var s := -1 if num<3 else 1
	var drift := sin(lot*1.47+k*2.619)*0.33
	if num==6:
		return at(0,dock(lot)-5.782,4.687+drift)
	match k:
		0:
			return at(s*(1.856+drift),dock(lot)-6.553,4.56+(0.39 if alt else 0.0))
		1:
			return at(s*(6.296+drift),dock(lot)-8.121,3.767+(0.42 if alt else 0.0)+drift)
	return at(s*(11.446+drift),dock(lot)-5.162,4.229+(0.47 if alt else 0.0)-drift)

func overpass(lot: int):
	var z := dock(lot)-5.79
	for side in [-1,1]:
		var p := at(14.36*side,z)
		post(land,p+Vector3.UP*2.88,0.135,5.761,IRON)
		post(land,p+Vector3.UP*0.79,0.241,1.583,RED)
		game.solid(ground,p+Vector3.UP*2.791,Vector3(0.38,5.625,0.38))
	var last := at(-14.36,z,5.64)
	for k in [2,1,0,6,3,4,5]:
		var next := vent_pos(lot*HOT+k)+Vector3.UP*1.355
		stretch(cord(land,IRON,0.113),last,next)
		last = next
	stretch(cord(land,IRON,0.113),last,at(14.36,z,5.64))
	for k in HOT:
		var center := vent_pos(lot*HOT+k)
		var pin := group(center)
		vents.append(pin)
		post(pin,Vector3.UP*0.868,0.054,0.967,IRON)
		var axle := group(Vector3.ZERO,pin)
		rotors.append(axle)
		var yaw := 0.0 if k==6 else atan2(TANK*(-1 if k<3 else 1)-center.x,z+5.79-center.z)
		pin.rotation.y = yaw
		for j in 6:
			var a := TAU*j/6
			var blade := box(axle,at(0.498*cos(a),0,0.498*sin(a)),Vector3(0.632,0.292,0.175),RED if j%2 else GOLD)
			blade.rotation.z = a+0.374
		post(pin,Vector3.FORWARD*0.153,0.356,0.506,IRON).rotation.x = PI/2
		var cap := orb(pin,at(0,0.114),Vector3.ONE*0.697,GOLD)
		cap.material_override = glow
		cores.append(cap)
		var puff := Firelight.new()
		puff.ignite(pin,Vector3.ZERO,.925,.994,lot*HOT+k+.15,false,true)
		steam_jets.append(puff)
		if k==6:
			for side in [-1,1]:
				orb(pin,at(0.311*side,0.12,0.866),Vector3.ONE*0.371,SKY)

func setup():
	if game.light_order:
		LOTS = 5
		FIRES = LOTS*HOT
		COUNT = FIRES*2
	await build_land(24.83,68.33,"82ac6e" if alt else "ab947c","meadow" if alt else "pier")
	if discarded: return
	controls = "E 탑승    좌클릭 밸브·짐    Q 장치    G 급수    N 지도"
	glow = game.paint(GOLDEN).duplicate()
	glow.emission_enabled = true
	glow.emission = Color("ff9636")
	glow.emission_energy_multiplier = 1.253
	spray_time.resize(COUNT)
	game.field_art.pave(box(land,at(0,0,0.009),Vector3(29.17,0.015,135),"787073" if not alt else "aa936f"),game.field_art.TAR if not alt else Scenery.DIRT,"70676b" if not alt else "aa936f")
	for lot in LOTS:
		if slice_until and await build_pause(): return
		for k in HOT:
			heat(lot*HOT+k)
		overpass(lot)
		for lane in 2:
			var p := park_at(lot,lane)
			pad(p,4.123,7.391,"896b66" if alt else "566876",OAT)
			for i in 3:
				box(land,p+at((i-1)*1.121,3.03,0.039),Vector3(0.464,0.051,0.841),OAT)
			var side := lane*2-1
			var hut := at(side*19.136,dock(lot)-2.623)
			if alt:
				var tent := group(hut,land)
				game.field_art.stamp(tent,"shore","tent",Scenery.pose(Vector3.ZERO,0.,Vector3(1.201,1.23,1.518)),137.)
				game.solid(ground,hut+Vector3.UP*1.113,Vector3(4.125,2.23,5.35))
				game.tree(hut+at(2.168,4.662),land)
			else:
				shack(hut,-side*PI/2,"c2976e",PALETTE[(lot+lane)%6])
				for i in 4:
					var p2 := hut+at((i%2-0.5)*1.967,4.147,0.627+1.217*(i/2))
					box(land,p2,Vector3(1.827,1.184,1.332),PLANK,0.15)
					box(land,p2,Vector3(0.292,1.209,1.359),IRON)
				game.solid(ground,hut+at(0,4.147,1.27),Vector3(3.841,2.54,1.337))
		var h := pump(lot)
		post(land,h+Vector3.UP*0.542,0.24,1.036,RED)
		post(land,h+Vector3.UP*0.213,0.384,0.226,IRON)
		post(land,h+Vector3.UP*0.763,0.167,1.093,RED).rotation.z = PI/2
		var wheel := group(h+Vector3.UP*1.171)
		for i in 3:
			box(wheel,Vector3.ZERO,Vector3(0.865,0.115,0.121),GOLD).rotation.y = PI*i/3
		valves.append(wheel)
		lamps.append(orb(self,h+Vector3.UP*1.459,Vector3.ONE*0.40,RED))
		pad(safe_at(lot),4.345,2.517,SEA)
		var j := item(crate_spot(lot),Vector3(2.719,1.088,1.11),34,PLANK,"",STOWED)
		var n: Node3D = skin[j]
		box(n,Vector3.UP*0.498,Vector3(2.752,0.193,1.137),SEA)
		for x in [-1,1]:
			box(n,Vector3.RIGHT*0.924*x,Vector3(0.172,1.133,1.192),GOLD)
		pins.append([safe_at(lot),"쉼터 "+str(lot+1),SEA])
	for lane in 2:
		if slice_until and await stage_model(Rig.FIRE): return
		spawn(Rig.FIRE,park_at(0,lane))
		hoses.append(cord(self,SKY,0.096))
		var jet := preload("res://jobs/water_jet.gd").new()
		add_child(jet)
		hand_jets.append(jet)
	for j in range(-9,10):
		box(land,at(-14.125,j*6.314,0.053),Vector3(0.189,0.026,4.371),GOLD)
		box(land,at(14.125,j*6.314,0.053),Vector3(0.189,0.026,4.371),GOLD)
	marker(at(-2.99,dock(0)+3.022),"보관함",SEA)
	marker(at(2.71,dock(0)+4.503),"급수전",RED)
	pair_start(at(0,dock(0)+5.177),1.374)
	progress(0,COUNT+2*LOTS)

func supply(r: Rig) -> int:
	for k in LOTS:
		if flowing&(1<<k) and distance(r.position,pump(k))<9.931:
			return k
	return -1

func can_refill(r: Rig) -> bool:
	return supply(r)>=0

func custom(pn: int,key: String) -> bool:
	if hand[pn]>=0 or key!="grab":
		return false
	for lot in LOTS:
		if not flowing&(1<<lot) and distance(here(pn),pump(lot))<2.117:
			flowing |= 1<<lot
			latch(pn)
			return true
	return false

func stream_span(r: Rig,t: float) -> float:
	var i := vent_hit(r)
	if i<0:
		return t
	var v := -r.bucket.global_basis.z*r.reach
	var d: Vector3 = vents[i-FIRES].position-Space.point(self,r.bucket)
	return flat(d).dot(flat(v))/maxf(0.0001,flat(v).length_squared())

func vent_hit(r: Rig) -> int:
	var nozzle_pos := Space.point(self,r.bucket)
	var v := -r.bucket.global_basis.z*r.reach
	var length := flat(v).length_squared()
	var flight: float = r.tool.range_time()
	# Compare the actual stream height at each rotor plane to the hub.
	var hit := -1
	for i in FIRES:
		if spray_time[FIRES+i]>=1:
			continue
		var gap: Vector3 = vents[i].position-nozzle_pos
		if gap.length_squared()>270.0:
			continue
		var t := flat(gap).dot(flat(v))/maxf(0.0001,length)
		if t<0.01 or t>flight:
			continue
		var point: Vector3 = r.tool.liquid_point(t)
		if point.distance_to(vents[i].position)<(0.786 if alt else 0.898):
			hit = FIRES+i
			flight = t
	return hit

func nozzle(r: Rig) -> int:
	if not r.blade_down or not r.operating:
		return -1
	var high := vent_hit(r)
	if high>=0:
		return high
	var p: Vector3 = r.tool.contact
	var best := 1.171 if alt else 1.338
	var found := -1
	for i in FIRES:
		if spray_time[i]>=1 or absf(ashes[i].position.z-p.z)>1.44:
			continue
		var gap := distance(ashes[i].position,p)
		if gap<best:
			best = gap
			found = i
	return found

func collect(j: int) -> bool:
	if state[j]!=LOOSE or goods[j].position.y>2.839 or distance(goods[j].position,safe_at(j))>1.796:
		return false
	pin(j,FIXED,Transform3D(Basis.IDENTITY,safe_at(j)+Vector3.UP*0.565))
	latch()
	return true

func drop(_pn: int,j: int) -> bool:
	return collect(j)

func recount():
	finished_count = 0
	supplies = 0
	active_count = 0
	for k in LOTS:
		active_count += int(bool(flowing&(1<<k)))
		supplies += int(state[k]==FIXED)
		for n in HOT:
			finished_count += int(spray_time[k*HOT+n]>=1)+int(spray_time[FIRES+k*HOT+n]>=1)

func hose_target(pn: int) -> int:
	var best := 3.66
	var found := -1
	for i in FIRES:
		if not flowing&(1<<(i/HOT)) or absf(here(pn).z-dock(i/HOT))>13.0:
			continue
		for j in [i,i+FIRES]:
			if spray_time[j]>=1:
				continue
			var point := hotspot(i) if j<FIRES else vent_pos(i)
			var gap := distance(here(pn),point)
			if gap<best:
				best = gap
				found = j
	return found

func step(dt: float):
	var operators := [-1,-1]
	hose_users = [-1,-1]
	for k in 2:
		hit_by[k] = nozzle(rigs[k]) if rigs[k].available else -1
		if hit_by[k]>=0:
			operators[k] = rigs[k].pilot
	for pn in 2:
		if by_hand(pn):
			var lane := hit_by.find(-1)
			if lane>=0:
				hit_by[lane] = hose_target(pn)
				operators[lane] = pn
				if hit_by[lane]>=0:
					hose_users[lane] = pn
	for k in 2:
		var j: int = hit_by[k]
		if j<0:
			continue
		var pair := j%HOT==HOT-1
		if pair and hit_by[1-k]!=j:
			continue
		if pair and k==1:
			continue
		var speed := 0.177 if pair else 0.191 if j>=FIRES else 0.212 if alt else 0.258
		spray_time[j] = minf(1,spray_time[j]+dt*speed)
		if spray_time[j]>=1:
			latch(operators[k])
	for lot in LOTS:
		if state[lot]==STOWED:
			var ready := true
			for i in range(lot*HOT,lot*HOT+HOT):
				if spray_time[i]<1.0 or spray_time[i+FIRES]<1.0:
					ready = false
					break
			if ready:
				return_item(lot)
		elif state[lot]==LOOSE and resting(lot,dt,distance(goods[lot].position,safe_at(lot))<=1.796):
			collect(lot)
	recount()
	progress(finished_count+active_count+supplies,COUNT+2*LOTS)

func refresh():
	for lot in LOTS:
		var opened := bool(flowing&(1<<lot))
		lamps[lot].material_override = game.paint(SKY if opened else RED)
		valves[lot].rotation.y = 0.798 if opened else 0.0
		var id := lot*HOT+HOT-1
		for k in 2:
			halos[2*lot+k].visible = spray_time[id]<1
			halos[2*lot+k].material_override = game.paint(SKY if hit_by[k]==id else OAT)
	for k in 2:
		var r := rigs[k]
		var jet = hand_jets[k]
		var id: int = hit_by[k]
		if id>=0 and hose_users[k]>=0:
			var target := hotspot(id)+Vector3.UP*.37 if id<FIRES else vent_pos(id-FIRES)
			var pn: int = hose_users[k]
			var start := here(pn)+Vector3.UP*1.1
			jet.direct(start,target,Vector3.UP,0.12,game.elapsed,false)
			hoses[k].show()
			stretch(hoses[k],pump((id%FIRES)/HOT)+Vector3.UP*.746,start)
			continue
		jet.hide()
		var source := supply(r)
		hoses[k].visible = source>=0 and r.operating
		if hoses[k].visible:
			stretch(hoses[k],pump(source)+Vector3.UP*0.746,Space.point(self,r,at(0,1.837,1.178)))
	for j in FIRES:
		var fan: Node3D = rotors[j]
		var cooled := spray_time[j+FIRES]>=1
		if fan.visible==cooled:
			fan.visible = not cooled
			cores[j].material_override = game.paint(SKY) if cooled else glow
		steam_jets[j].flow(0.,hit_by.has(j+FIRES),game.elapsed)
		if not cooled:
			var heat := spray_time[j+FIRES]
			fan.basis = Basis(Vector3.BACK,game.elapsed*1.374+heat*18.25).scaled(Vector3.ONE*(1.-.631*heat))
		var jet := hit_by.find(j)
		var push := Vector2.ZERO
		if jet>=0:
			push = flat(-rigs[jet].bucket.global_basis.z)
			if hit_by[1-jet]==j:
				push = (push+flat(-rigs[1-jet].bucket.global_basis.z))*.5
		ashes[j].flow(1.-spray_time[j],jet>=0,game.elapsed,push)

func keys(pn: int) -> String:
	var r := vehicle(pn)
	if r and r.operating:
		return "Q 주행    WASD 물대포    좌클릭 방수·회전판 냉각    G 급수    E 하차"
	return super.keys(pn)

func tally(pn: int) -> String:
	var r := vehicle(pn)
	var suffix := ""
	if r:
		var j: int = hit_by[r.machine_id]
		if j>=0 and j%HOT==HOT-1 and hit_by[0]!=hit_by[1]:
			suffix = "   물줄기 1/2"
		elif j>=0:
			suffix = ("   회전판 " if j>=FIRES else "   불씨 ")+"%d%%"%roundi(spray_time[j]*100)
		elif r.sway.x<0.209:
			suffix = "   G 급수" if can_refill(r) else "   급수전 잠김"
	return "진화·냉각 %d/%d    밸브 %d/%d    보관함 %d/%d"%[finished_count,COUNT,active_count,LOTS,supplies,LOTS]+suffix

func encoded_progress(value: float) -> int:
	# Reserve the last code for a target actually finished by the crew.
	return 511 if value>=1. else clampi(roundi(value*511.),0,510)

func pack_extra(f: PackedFloat32Array):
	# Pair a ground and an elevated target in one exact 18-bit integer.
	for i in FIRES:
		f.append(encoded_progress(spray_time[i])+512*encoded_progress(spray_time[i+FIRES]))
	f.append_array([flowing+512*(hose_users[0]+1)+2048*(hose_users[1]+1),hit_by[0],hit_by[1]])

func restore_extra(f: PackedFloat32Array,k: int):
	for i in FIRES:
		spray_time[i] = (int(f[k+i])&511)/511.0
		spray_time[i+FIRES] = ((int(f[k+i])>>9)&511)/511.0
	flowing = int(f[k+FIRES])&511
	for lane in 2:
		hose_users[lane] = clampi(((int(f[k+FIRES])>>(9+lane*2))&3)-1,-1,1)
	hit_by = [clampi(int(f[k+FIRES+1]),-1,COUNT-1),clampi(int(f[k+FIRES+2]),-1,COUNT-1)]
	recount()
