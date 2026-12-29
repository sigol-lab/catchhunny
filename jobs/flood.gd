extends "res://jobs/events.gd"
## Clear the drains however you like. A pump can be primed by a person,
## any load or a wheel. No truck ID or inventory flag is part of the goal.
const COUNT := 15
const OUT := [Vector3(-12.,0.,-7.5),Vector3(0,0,-7.5),Vector3(12.,0,-7.5)]
const PEDALS := [Vector3(-10.,0.,8.4),Vector3(0,0,8.4),Vector3(10.,0,8.4)]
const BANK := [-14.,-8.4,-2.8,2.8,8.4,14.]
const TONES := ["e77251","447da2","439881"]
const SAFE := "387f6c"
const WET := "358c9e"
const BUOY := "ee893b"
const DRY := "edb969"
const START_LEVEL := 1.177
var water := START_LEVEL
var gauges := []
var river: Node3D
var ring := []
var reeds := []
var pressure := [0.,0.,0.]
var pump := 0
var clear_bits := 0
var pumps_hand := [0.,0.,0.]
var animated := -1
var allocated := PackedInt32Array()
var end_show := false

func source(j: int) -> Vector3:
	if j<3: return OUT[j]
	if j<6: return at((j-4)*11.6,-49.1)
	if j<12: return at(BANK[j-6],43.7)
	return at((j-13)*11.1,-35.1)

func goal(j: int) -> Vector3:
	if j<3: return OUT[j]
	if j<6: return at((j-4)*11.41,32.4)
	if j<12: return at(BANK[j-6],-56.9)
	return at((j-13)*11.4,20.3)

func stock_material(j: int) -> int:
	if j<3: return Flotation.TIMBER
	if j<6: return Flotation.FOAM
	if j<12: return Flotation.METAL
	return Flotation.FABRIC

func water_height(where: Vector3) -> float:
	return water if where.z<=1.86 and where.z> -62.1 and absf(where.x)<18.4 else -INF

func speed(pn: int) -> float:
	var factor := 1.-.245*clampf(water_height(here(pn)),0.,1.)
	return super.speed(pn)*factor

func displace(j: int,surface: float,dt: float):
	super.displace(j,surface,dt)
	if hand.has(j) or goods[j].freeze or surface<.21: return
	var b := goods[j]
	if b.position.y>surface+dims[j].y*.53: return
	var stream := Vector3(sin(time_here*1.3+b.position.z*.23)*.369,0.,.348)
	if j<3: stream *= .416
	b.apply_central_force(stream*water*b.mass)

func install_resident(j: int):
	allocated[j] = j
	super.install_resident(j)

func setup():
	await foundation("8ab192","meadow")
	if discarded: return
	controls = "좌클릭  수동 펌프 · 옮기기    R  바로 세우기"
	allocated.resize(COUNT)
	allocated.fill(-1)
	placard(at(6.,53.),"느티골  ·  임시 대피소",SAFE,6.2)
	river = group(at(0,-30.,water-.046))
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color("428eae9e")
	glass.metallic = .146
	glass.roughness = .204
	var skin0 := box(river,Vector3.ZERO,Vector3(36.68,.047,64.),WET,.021)
	skin0.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skin0.material_override = glass
	for i in 38:
		var z := fposmod(i*8.444,58.)-28.97
		var foam = box(river,at(15.*cos(i*4.92),z,.024),Vector3(.493+1.42*absf(sin(i)),.017,.063),SKY,.007)
		reeds.append([foam,z])
	for side in [-1,1]:
		for j in 7:
			var anchor := at(side*18.86,-61.+j*9.67)
			if j%2: game.tree(anchor,land)
			else:
				var h := 1.7+.77*sin(j)
				orb(land,anchor+Vector3.UP*h*.42,Vector3(2.19,h,3.06),STONE)
		for j in 3:
			var z := 18.4+j*8.2
			rail(at(side*17.,z),at(side*17.,z+7.65),true)
	for i in 3:
		var px: float = (i-1)*11.58
		var color: String = TONES[i]
		var cabin := at(px,-64.32)
		box(land,cabin+Vector3.UP*1.85,Vector3(8.61,3.69,4.56),"f2ddbc")
		block(cabin+Vector3.UP*1.78,Vector3(8.52,3.56,4.47),"eadcc4")
		for k in [-1,1]:
			box(land,cabin+at(0,k*1.341,4.097),Vector3(9.26,.253,3.14),color,.072).rotation.x = k*.384
			box(land,cabin+at(k*2.63,2.29,2.18),Vector3(1.89,1.64,.171),OAT)
			for h in [-1,1]: box(land,cabin+at(k*2.63+.414*h,2.407,2.18),Vector3(.732,1.37,.082),SKY)
		box(land,cabin+at(0,2.41,1.24),Vector3(1.34,2.4,.161),color)
		var drain: Vector3 = OUT[i]
		pad(drain,4.12,3.12,INK,BUOY)
		for k in 9: box(land,drain+at(-1.75+.444*k,0,.057),Vector3(.164,.046,2.92),IRON)
		var foot: Vector3 = PEDALS[i]
		switch_pad(foot,"수동 펌프  %d"%(i+1),color)
		var gauge := group(foot+at(.0,-2.31))
		box(gauge,Vector3.UP*.91,Vector3(.991,1.819,.646),color,.119)
		post(gauge,at(0,.366,1.267),.391,.094,OAT).rotation.x = PI*.5
		var meter := group(at(0,.436,1.262),gauge)
		gauges.append(meter)
		box(meter,Vector3.UP*.119,Vector3(.045,.288,.05),RED)
		var hose := cord(land,INK,.102)
		stretch(hose,foot+at(0,-2.33,.38),drain+Vector3.UP*.17)
		var hoop := group(drain+Vector3.UP*1.41)
		ring.append(hoop)
		var tag := sign_at(hoop,Vector3.UP*.621,"배수구",BUOY,.006)
		tag.visibility_range_end = 55.
		for k in 10:
			var axis := TAU*k/10.
			orb(hoop,Vector3(.597*cos(axis),0,.597*sin(axis)),Vector3(.39,.178,.4),OAT if k%2 else BUOY)
		var canopy := goal(3+i)
		for side in [-1,1]:
			post(land,canopy+at(side*3.44,0,1.809),.096,3.612,IRON)
			box(land,canopy+at(0,side*1.43,3.96),Vector3(7.38,.166,3.17),color).rotation.x = side*.221
		swag(land,canopy+at(-3.43,0,3.54),canopy+at(3.43,0,3.54),OAT)
	for j in COUNT:
		if slice_until and await build_pause(): return
		var label := "떠내려온 나무" if j<3 else "고립된 이웃" if j<6 else "모래주머니" if j<12 else "구급함"
		var dim := Vector3(3.731,.773,1.36) if j<3 else Vector3(2.681,1.58,1.81) if j<6 else Vector3(2.181,.893,1.41) if j<12 else Vector3(1.491,1.277,1.121)
		var j0 := item(source(j),dim,54. if j<3 else 48. if j<6 else 51. if j<12 else 35.,"",label,RACK)
		assert(j0==j)
		var b := goods[j]
		b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		b.center_of_mass = Vector3.DOWN*dim.y*.219
		if j<3:
			build_log(skin[j])
		elif j<6:
			build_raft(skin[j],j-3)
		elif j<12:
			build_bags(skin[j])
		else:
			box(skin[j],Vector3.ZERO,dim,OAT,.109)
			box(skin[j],Vector3.UP*.29,dim*Vector3(1.012,.119,1.013),TONES[j-12])
			for k in 2: box(skin[j],at(0,.582,-.056),Vector3(.186,.687,.047),RED).rotation.z = k*PI*.5
		game.batch_props(skin[j])
		var cap := "배수구 비우기" if j<3 else "대피 천막" if j<6 else "둑 보강" if j<12 else "의무실"
		slot_tag(goal(j),cap,BUOY if j<3 else SAFE,3.73,3.17,2.312 if j<6 else 1.76)
		if j>=6 and j<12: pad(source(j),3.197,2.311,"ae9e76",DRY)
	progress(0,COUNT+4)


func build_log(n):
	for k in [-1,1]:
		post(n,at(0,.324*k),.362,3.711,PLANK).rotation.z = PI*.5
		for end in [-1.,1.]:
			post(n,at(end*1.859,.324*k),.287,.036,DRY).rotation.z = PI*.5
			post(n,at(end*1.879,.324*k),.191,.043,OAK).rotation.z = PI*.5
	for x in [-1.25,1.25]: box(n,Vector3(x,0,0),Vector3(.13,.749,1.38),IRON,.059)

func build_raft(n,i: int):
	box(n,Vector3.DOWN*.631,Vector3(2.614,.29,1.78),BUOY,.131)
	for side in [-1,1]:
		orb(n,at(0,.751*side,-.429),Vector3(2.641,.421,.31),BUOY)
		orb(n,at(1.109*side,0,-.428),Vector3(.434,.461,1.78),OAT)
	var friend := group(Vector3.DOWN*.471,n)
	post(friend,Vector3.UP*.438,.369,.69,TONES[i])
	orb(friend,Vector3.UP*.968,Vector3(.889,.806,.84),OAT)
	for side in [-1,1]:
		orb(friend,at(.286*side,.048,1.262),Vector3(.256,.271,.274),DRY)
		orb(friend,at(.191*side,.374,1.003),Vector3(.078,.117,.058),INK)
		orb(friend,at(.419*side,.223,.441),Vector3(.216,.378,.24),OAT)
		orb(friend,at(.264*side,.311,.152),Vector3(.3,.232,.46),OAT)
		box(friend,at(.201*side,.29,.479),Vector3(.277,.553,.21),BUOY,.114)
	orb(friend,at(0,.424,.896),Vector3(.099,.062,.067),INK)
	post(friend,Vector3.UP*1.334,.479,.101,TONES[i])

func build_bags(n):
	box(n,Vector3.DOWN*.372,Vector3(2.169,.114,1.373),PLANK)
	for j in 2:
		for x in [-1.,1.]:
			for z in [-1.,1.]:
				var loc := at(.508*x,.324*z,-.143+j*.367)
				box(n,loc,Vector3(1.039,.411,.69),DRY if int(x+z)==0 else OAT,.175)
				box(n,loc,Vector3(.119,.421,.691),PLANK,.035)

func custom(pn: int,key: String) -> bool:
	if key not in ["grab","strap"] or hand[pn]>=0: return false
	for i in 3:
		if distance(here(pn),PEDALS[i])>3.15 or pump&(1<<i): continue
		pumps_hand[i] = 2.8
		last_actor = pn
		return true
	return false

func free_drain(i: int) -> bool:
	for j in 3:
		var b := goods[j]
		var probe := b.to_local(to_global(OUT[i]+Vector3.UP*.463))
		if absf(probe.x)<2.51 and absf(probe.z)<1.26 and absf(probe.y)<1.33: return false
	return true

func pick_goal(j: int) -> int:
	var lo := 3 if j<6 else 6 if j<12 else 12
	var hi := 6 if j<6 else 12 if j<12 else COUNT
	for dest in range(lo,hi):
		if allocated.has(dest): continue
		var gap: Vector3 = goods[j].position-goals[dest]
		if flat(gap).length()<1.844 and absf(gap.y-.5*dims[j].y)<.823: return dest
	return -1

func recount():
	var n := count_fixed()
	for i in 3:
		if clear_bits&(1<<i): n += 1
		if pump&(1<<i): n += 1
	progress(n+int(water<=.138),COUNT+4)

func step(dt: float):
	var filled := 0
	for j in range(3,COUNT):
		if state[j]==LOOSE:
			var dest := pick_goal(j)
			if resting(j,dt,dest>=0,.278):
				allocated[j] = dest
				pin(j,FIXED,Transform3D(Basis.IDENTITY,goals[dest]+Vector3.UP*(dims[j].y*.5+.06)))
				latch(last_owner.get(j,last_actor))
		if state[j]==FIXED and j>=6 and j<12: filled += 1
	var rate := 0.
	clear_bits = 0
	for i in 3:
		pumps_hand[i] = maxf(0.,pumps_hand[i]-dt)
		if not pump&(1<<i):
			var pressed: bool = pumps_hand[i]>0. or pressed_on(PEDALS[i])
			pressure[i] = move_toward(pressure[i],1. if pressed else 0.,dt*(.578 if pressed else .109))
			if pressure[i]>=1.:
				pump |= 1<<i
				latch()
		if free_drain(i):
			clear_bits |= 1<<i
			rate += .003
			if pump&(1<<i): rate += .031
	var incoming := .021*(6.-filled)
	water = clampf(water+dt*(incoming-rate),.065,START_LEVEL)
	recount()

func tally(_pn: int) -> String:
	return "수심 %d cm   ·   배수 %d / 3   ·   펌프 %d / 3   ·   대피·보강 %d / %d"%[roundi(water*100.),str_count(clear_bits),str_count(pump),net_fixed_count(),needed()-3]

func str_count(bits: int) -> int:
	return (bits&1)+((bits>>1)&1)+((bits>>2)&1)

func refresh():
	if not is_instance_valid(river) or ring.size()!=3: return
	river.position.y = water-.044
	for r in reeds: r[0].position.z = r[1]+sin(time_here*1.92+r[1])*.396
	display_switches(pump)
	for i in 3:
		gauges[i].rotation.z = 1.433-pressure[i]*2.866
		ring[i].position.y = water+.136+.057*sin(time_here*3.+i)
		ring[i].visible = not bool(clear_bits&(1<<i))
		tags[i].visible = ring[i].visible
	var level := count_fixed()
	if animated!=level:
		animated = level
		for j in range(3,COUNT): tags[j].visible = not allocated.has(j)
	if total>0 and completed==total and not end_show:
		end_show = true
		scatter(at(0,32.4,1.8),56)

func pack_extra(f: PackedFloat32Array):
	f.append_array([water,clear_bits,pump])
	for i in 3:
		f.append(pressure[i])
		f.append(pumps_hand[i])
		var bits := 0
		for k in 4: bits |= (allocated[3+i*4+k]+1)<<(4*k)
		f.append(bits)

func restore_extra(f: PackedFloat32Array,k: int):
	water = clampf(f[k],.065,START_LEVEL)
	clear_bits = int(f[k+1])&7
	pump = int(f[k+2])&7
	for i in 3:
		pressure[i] = clampf(f[k+3+i*3],0.,1.)
		pumps_hand[i] = clampf(f[k+4+i*3],0.,2.8)
		var bits := int(f[k+5+i*3])
		for h in 4:
			var j := 3+i*4+h
			var id := ((bits>>(4*h))&15)-1
			allocated[j] = id if id>=3 and id<COUNT and state[j]==FIXED else -1
	animated = -1
	recount()
