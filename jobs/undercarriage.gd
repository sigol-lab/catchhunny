extends RefCounted
## Only the host integrates the wheel loads and thermal state. Poses on both
## ends use the existing filtered chassis frame plus these six spring offsets.
## No extra bytes in the main motion packet. Wheels 0..5 are actual GLB axes.
const LEFT := 6
const RIGHT := 7
const BONNET := 8
const FRONT := 9
const REAR := 10
const CRANK := 11
const PART := ["왼쪽 문","오른쪽 문","보닛","앞 범퍼","뒤 범퍼","시동 모터"]
const HOT := 121.5
const CLEAR := 91.
const COLD := 22.
const MAX_WHEELS := 6
const TARMAC := 228
const LOW := 106
const HIGH := 345
const Shape = preload("res://valley/shape.gd")
var state_id := -1
var epoch := 0
var model := -1
var wheel_count := 0
var kpa := [228,228,228,228,228,228]
var leaks := 0
var missing := 0
var overheating := false
var temp := COLD
var water := 0.
var crank := false
var bog := 0.
var wet := 0.
var gravel := false
var wheel_load := [0.,0.,0.,0.,0.,0.]
var travel := [0.,0.,0.,0.,0.,0.]
var sink := [0.,0.,0.,0.,0.,0.]
var sample := 0.
var need := 0.
var imbalance := 0.
var roll_risk := 0.
var grip := 1.
var engine := 1.
var yaw_drag := .0
var service_rise := .0
var anchors := {}
var guards := []
var steam: Node3D
var life_time := .0
var dirty := false
var want_persist := false
var trailer := -1

func fit(r,key: int):
	state_id = key
	model = r.kind
	var c = r.controls_cab
	wheel_count = mini(MAX_WHEELS,r.springs.size())
	for j in wheel_count:
		anchors[j] = r.springs[j][0]
	for k in mini(2,c.doors.size()):
		anchors[LEFT+k] = c.doors[k]
	if c.hood: anchors[BONNET] = c.hood
	if r.pickup:
		anchors[FRONT] = r.pickup.part("bumper_front")
		anchors[REAR] = r.pickup.part("bumper_rear")
	elif not r.kind in [r.FORK,r.DIGGER,r.DOZER,r.LOADER,r.MOWER,r.ROLLER]:
		for k in [FRONT,REAR]:
			var g = r.site.game
			var n = g.group(r.shell,Vector3(0,.59,(1. if k==REAR else -1.)*(r.spec[1]*.5+.017)))
			anchors[k] = n
			var w: float = r.spec[0]*.91
			Shape.surface(g,g.box(n,Vector3.ZERO,Vector3(w,.159,.149),"414c51",.057),"596266",.52,.33)
			for x in [-1.,1.]:
				g.box(n,Vector3(x*w*.328,.001,0),Vector3(w*.104,.19,.183),"2e393f",.044)
				g.box(n,Vector3(x*w*.437,.002,.008),Vector3(.109,.069,.154),"f2b24d" if k==FRONT else "e26944",.018)
			g.detail_ranges(n)
	if r.pickup:
		guards = [r.pickup.door_shapes[0],r.pickup.door_shapes[1],r.pickup.hood_shape]
	if not c.jack and wheel_count>0:
		var g = r.site.game
		c.jack = g.group(r.under,Vector3(-r.spec[0]*.5-.094,0.,0.))
		g.box(c.jack,Vector3(.08,.059,0),Vector3(.54,.113,.67),"493f3c",.048)
		for sx in [-1.,1.]:
			g.box(c.jack,Vector3(.052,.327,0),Vector3(.126,.717,.119),"ebac46",.026).rotation.x = sx*.626
		g.box(c.jack,Vector3(.111,.614,0),Vector3(.61,.113,.43),"414042",.052)
		c.jack.hide()
	if c.flat and wheel_count: leak(0)
	sync_visual(r)

func part_name(r,k: int) -> String:
	if k>=LEFT: return PART[k-LEFT]
	if k<0 or k>=wheel_count: return "궤도"
	var pos: Vector3 = r.springs[k][1]
	var q := "앞" if pos.z<-.17 else ("뒤" if pos.z>.25 else "중간")
	return ("%d번 "%(k+1))+("좌" if pos.x<0. else "우")+q+" 타이어"

func label() -> String:
	if water>=45.: return "흡기 침수"
	if overheating: return "과열 · %.0f°C"%temp
	if crank: return "시동 불량"
	if missing&63: return "바퀴 탈락"
	if bog>.74: return "진흙에 빠짐"
	if temp>107.: return "고온 · %.0f°C"%temp
	return ""

func failed() -> bool:
	return crank or water>=45. or overheating

func base() -> bool:
	return missing==0 and leaks==0 and not overheating and not crank and water<=.001 and temp<24. and kpa==[228,228,228,228,228,228]

func row() -> Array:
	return [state_id,model,epoch,missing,leaks,roundi(temp*10.),roundi(water*10.),int(overheating)+int(crank)*2]+kpa

func read(r,v: Array):
	epoch = int(v[2])
	missing = int(v[3])
	leaks = int(v[4])
	temp = int(v[5])*.1
	water = int(v[6])*.1
	overheating = (int(v[7])&1)!=0
	crank = (int(v[7])&2)!=0
	for j in MAX_WHEELS: kpa[j] = int(v[8+j])
	if failed(): r.controls_cab.ignition = false
	sync_visual(r)
	sample = 0.

func touch(r):
	epoch = (epoch+1)%2000000001
	if failed(): r.controls_cab.ignition = false
	sync_visual(r)
	dirty = true
	want_persist = true
	sample = 0.
	r.busy = maxf(r.busy,.58)
	r.idle = 0.

func sync_visual(r):
	var c = r.controls_cab
	for j in anchors:
		var n = anchors[j]
		if not is_instance_valid(n): continue
		n.visible = not missing&(1<<j)
		if j<wheel_count: n.scale.y = tire_height(j)
		elif j in [LEFT,RIGHT] and missing&(1<<j): c.hinge &= ~(1<<(j-LEFT))
	if wheel_count: c.flat = leaks!=0 or (missing&63)!=0
	for j in guards.size():
		var gone: bool = (missing&(1<<(j+LEFT)))!=0
		if is_instance_valid(guards[j]) and guards[j].disabled!=gone: guards[j].set_deferred("disabled",gone)
	if c.jack: c.jack.visible = c.raised
	r.parked_time = 0.

func tire_height(j: int) -> float:
	return clampf(.68+float(kpa[j])*.32/TARMAC,.68,1.027)

func nearest(r,world: Vector3,damaged_only:=false) -> int:
	var k := -1
	var best := INF
	for n in wheel_count:
		if damaged_only and not ((leaks|missing)&(1<<n)): continue
		var d: float = anchors[n].global_position.distance_squared_to(world)
		if d<best:
			best = d
			k = n
	return k

func leak(j: int):
	if j<0 or j>=wheel_count or missing&(1<<j): return
	leaks |= 1<<j
	kpa[j] = 0

func unbolt(r,j: int,velocity: Vector3) -> bool:
	if not anchors.has(j) or missing&(1<<j) or not is_instance_valid(anchors[j]): return false
	var garage = r.site.game.life.motor
	garage.drop(r,j,velocity)
	missing |= 1<<j
	if j<wheel_count:
		leaks &= ~(1<<j)
		kpa[j] = 0
	touch(r)
	return true

func refit(r,k: int):
	if k<0: return
	missing &= ~(1<<k)
	if k<wheel_count:
		kpa[k] = TARMAC
		leaks &= ~(1<<k)
	elif k==CRANK: crank = false
	touch(r)

func crash(r,speed: float,hit: Vector3):
	# Impact is resolved by the same solver as the car, crane and winch.
	# No random draw: local contact and normal speed select the actual corner.
	if absf(speed)<7.52 or not r.is_inside_tree(): return
	var dir := -signf(speed)
	var at = Vector3(.0,.59,dir*float(r.spec[1])*.5) if not hit.is_finite() else r.to_local(hit)
	var lateral: bool = absf(at.x)>.33*r.spec[0] and absf(at.z)<.41*r.spec[1]
	var severity := absf(speed)
	var k := nearest(r,r.to_global(at))
	var force: Vector3 = (-r.global_basis.z*r.speed*.29+r.global_basis.x*signf(at.x)*1.92+Vector3.UP*1.73).limit_length(13.)
	if k>=0: leak(k)
	if severity>11.65:
		if lateral:
			var side := LEFT if at.x<0. else RIGHT
			if not unbolt(r,side,force) and k>=0: unbolt(r,k,force)
		else:
			unbolt(r,REAR if at.z>0. else FRONT,force)
	if severity>15.7 and at.z<-.17:
		unbolt(r,BONNET,force+Vector3.UP*2.5)
	if severity>18.74 and k>=0: unbolt(r,k,force-r.global_basis.z*dir*1.9)
	if severity>19.9 and at.z<.2: crank = true
	touch(r)

func adjust(r,k: int,delta: int) -> bool:
	if k>=wheel_count or k<0 or (missing|leaks)&(1<<k): return false
	var new_value := clampi(kpa[k]+delta,LOW,HIGH) if delta else TARMAC
	if kpa[k]==new_value: return false
	kpa[k] = new_value
	touch(r)
	return true

func hot(r,dt: float,effort: float,depth: float):
	var c = r.controls_cab
	var prev := failed()
	var road_speed := absf(r.speed)
	var air := minf(1.,road_speed*.044)
	var radiator := 1.45 if c.service or missing&(1<<BONNET) else 1.
	var heat := 0.
	if r.pilot>=0 and c.running():
		# Long, boosted uphill hauls, blocked wheels and a hot tune can
		# overwhelm passive cooling. Coasting restores the margin.
		var ratio := minf(2.6,r.dynamics.load_kg/maxf(1.,r.dynamics.KG[r.kind]))
		var heavy := float(r.site.game.sprinting[r.pilot] and r.can_boost())
		# An unloaded pickup must be able to cruise at normal throttle for
		# hours. Slow wheelspin, boost under torque and overload build heat
		# more rapidly than a freely rolling vehicle with radiator airflow.
		var strain := (1.-smoothstep(.62,5.73,road_speed))*(.57+heavy*1.111+bog*.91)
		strain += heavy*(1.-smoothstep(7.93,13.1,road_speed))*.97
		heat = 1.81+effort*(1.69+1.021*ratio+heavy*1.974+bog*2.371+strain)*r.tuning.power
		if depth>.62+r.tuning.height: water += (depth-.48-r.tuning.height)*dt*63.
		elif depth>.31 and road_speed>8.: water += dt*14.*depth
	if depth<=.16 and water>0. and water<45.: water = maxf(0.,water-dt*2.2)
	water = clampf(water,0.,100.)
	var cool := (temp-COLD)*(.048+.021*air)*radiator
	if c.service or not c.ignition: cool += (temp-COLD)*.064
	temp = clampf(temp+(heat-cool)*dt,COLD,144.)
	if temp>=HOT: overheating = true
	if temp<CLEAR: overheating = false
	if prev!=failed():
		touch(r)
		if failed():
			r.controls_cab.ignition = false
			r.site.game.life.broadcast(r.NAMES[r.kind]+"  ·  "+label())

func ground(r,controls: Vector2,dt: float):
	var garage = r.site.game.life.motor
	sample -= dt
	if sample<=0.:
		sample = .083 if absf(r.speed)>3. else .16
		var at: Vector2 = r.site.map_point(r.position)
		var mud: float = garage.soil(at)
		wet = garage.depth(at)
		gravel = r.site.road_surface(r.position)!=0
		var road_sum := 0.
		var diff := 0.
		var sunken := 0.
		for j in wheel_count:
			var x: Vector3 = r.springs[j][1]
			var side := signf(x.x)
			var point0: Vector2 = r.site.map_point(r.transform*x)
			var tire: float = kpa[j]/float(TARMAC)
			var footprint := clampf(1.18-.44*tire,.45,1.04)
			var local: float = garage.soil(point0) if mud>0. or gravel or absf(wet)>.02 else 0.
			sink[j] = clampf(local*(1.26-footprint*.69),0.,1.)
			if local>.075: garage.track(point0,r,j,local)
			sunken += sink[j]
			var tread: float = (1.-absf(tire-(.79 if gravel else 1.))*.38) if tire>0. else .2
			if tire>1. and wet>.15: tread -= (tire-1.)*.47
			if missing&(1<<j): tread = .02
			diff += side*(1.-tread+sink[j])
			road_sum += maxf(.018,tread)
		wet = clampf(wet,0.,3.)
		var n := maxi(1,wheel_count)
		var avg := sunken/n if wheel_count else maxf(0.,mud)*.26
		if r.tuning.spec[1]==1: avg *= .68
		bog = move_toward(bog,clampf(avg,0.,1.),.19)
		grip = clampf(((road_sum/n) if wheel_count else 1.)*(1.-bog*.73)*(1.-minf(.38,wet*.42)),.076,1.)
		yaw_drag = clampf(diff/n,-.55,.55)
		if bog>.62 and r.pilot>=0 and absf(controls.y)>.5 and absf(r.speed)<.84:
			need += sample
		else: need = maxf(0.,need-sample*2.)
		if need>1.3: bog = minf(1.,bog+.17)
		if bog<.01: bog = 0.
	var load := absf(controls.y) if not r.operating else controls.length()
	hot(r,dt,load,wet)
	var lost := (missing&63)!=0
	engine = minf(1.,1.-.52*maxf(0.,(temp-100.)/23.))
	engine *= (1.-.86*bog)*(1.-minf(.57,wet*.42))
	if lost: engine *= .16
	if need>1.3 and bog>.62: engine = minf(.027,engine)
	if trailer>=0: engine *= .94
	# Extreme air pressure wears shoulders faster. A sidewall strike is
	# repeatable, even if one peer has far fewer rendered frames.
	if gravel and absf(r.speed)>10.7:
		for j in wheel_count:
			if kpa[j]>318 and absf(r.surge)>9. and not leaks&(1<<j):
				leak(j)
				touch(r)
				break

func springs(r,dt: float):
	var c = r.controls_cab
	service_rise = move_toward(service_rise,.314 if c.raised else 0.,minf(dt,.081)*.63)
	if not wheel_count: return
	var ratio: float = r.dynamics.spring_load(r)
	var center: Vector3 = r.dynamics.moment/maxf(1.,r.dynamics.load_kg)
	var weight_delta := .0
	var whole := .0
	for j in wheel_count:
		var rest: Vector3 = r.springs[j][1]
		var sx := signf(rest.x)
		var sz := signf(rest.z)
		var side := sx*(center.x*ratio*.69+clampf(-r.turn_rate()*r.speed*.039,-.54,.54))
		var axle := sz*(center.z*ratio*.27+clampf(r.surge*.023,-.36,.36))
		var amount := clampf(1.+side+axle,.03,2.93)
		if missing&(1<<j): amount = 0.
		wheel_load[j] = amount
		whole += amount
		weight_delta += sx*(1.-tire_height(j)+sink[j]*.45)
		if missing&(1<<j): weight_delta += sx*.43
		var footprint := (tire_height(j)-1.)*minf(.77,rest.y)
		var d: float = footprint-(amount-1.)*.039/maxf(.56,r.tuning.stiffness)-ratio*.046-sink[j]*.18
		travel[j] = lerpf(travel[j],clampf(d,-.27,.14),1.-exp(-16.*dt))
	var mass: float = r.dynamics.mass(r)
	for j in wheel_count: wheel_load[j] *= mass/maxf(.1,whole)
	imbalance = lerpf(imbalance,clampf(-weight_delta*.109,-.17,.17),1.-exp(-9.*dt))

func upset(r,shift: float,dt: float):
	if r.dynamics.load_kg<150. or r.operating or r.dynamics.engaged() or r.pinned or r.attached or r.kind in [r.BOAT,r.DIGGER,r.DOZER,r.ROLLER]:
		roll_risk = 0.
		return
	var angular := absf(shift)+absf(imbalance)*.49
	var guard := 1.18+float(r.tuning.stiffness-1.)*.22+.13*bog
	var moving := absf(r.speed)>5.4 or absf(shift)>1.43
	if moving and angular>guard:
		roll_risk += (angular-guard)*dt*3.86
	else: roll_risk = maxf(0.,roll_risk-dt*1.92)
	if roll_risk<.69: return
	roll_risk = 0.
	var side := signf(shift)
	var strength := 6.32*sqrt(r.dynamics.mass(r)/1070.)
	var point: Vector3 = r.to_global(Vector3(.0,r.dynamics.roof(r)+.94,.0))
	if r.dynamics.tip(r,r.global_basis.x*side*strength,point,strength):
		r.site.game.life.broadcast("짐이 쏠려 넘어졌어요. 낮고 넓게 싣거나 줄을 써 보세요.")

func awake(r) -> bool:
	if r.controls_cab.raised: return service_rise<.314
	return service_rise>.0001 or bog>.002

func visual_tick(r,dt: float):
	if temp<100. and not is_instance_valid(steam): return
	var g = r.site.game
	var actor = g.players[g.my]
	var d: float = actor.global_position.distance_squared_to(r.global_position)
	var show := d<3025. and temp>100.
	if not show:
		if is_instance_valid(steam): steam.hide()
		return
	if not is_instance_valid(steam):
		steam = g.group(r.shell,Vector3(0,r.spec[6]+.76,-r.spec[1]*.369))
		var key := "warm32"
		if not g.mats.has(key):
			var m := StandardMaterial3D.new()
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(.92,.93,.96,.24)
			g.mats[key] = m
		for j in 9:
			var particle = g.ball(steam,Vector3.ZERO,Vector3.ONE*.084,"e5d5c6",10)
			particle.material_override = g.mats[key]
			particle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	steam.show()
	life_time += dt
	for k in steam.get_child_count():
		var t := fposmod(life_time*.75+float(k)*.269,1.)
		var cloud: Node3D = steam.get_child(k)
		cloud.position = Vector3(.33*sin(k+t),t*1.73,.063*r.speed*t+.109*cos(k*7))
		cloud.scale = Vector3(.75,1.,.75)*maxf(.013,sin(t*PI)*(.2+t)*clampf(.25+(temp-106.)*.028,.15,.96))

func on_jack() -> bool:
	return service_rise>.256
