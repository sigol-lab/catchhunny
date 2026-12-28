extends RefCounted
## Host moves the animals in permanent town coordinates, independent of job origins.
const B = preload("res://village/backroads.gd")
const Woods = preload("res://village/woodland.gd")
const Pet = preload("res://village/pet.gd")
const HOMES := [Vector2(2,8),Vector2(-3,10),Vector2(5,12),Vector2(-32,33),Vector2(-84,70),Vector2(-114,-50),Vector2(83,25),Vector2(135,-63),Vector2(-48,-90),Vector2(19,57),Vector2(128,102),Vector2(-140,96),Vector2(-15,-25),Vector2(96,-28),Vector2(-86,12),Vector2(-23,19),Vector2(38,44)]
var animals := []
var rng := RandomNumberGenerator.new()
var blocked := {}
var ready := false
var family
var settings
var ticks_done := 0
var ticks_saved := 0
var carried := [-1,-1]
var stroking := [-1,-1]
var affection := [0.0,0.0]
const NAMES := ["강아지","고양이","너구리","토끼","오리"]

static func species(i: int) -> int:
	return i%3 if i<15 else i-12

func point(s,p: int) -> Vector2:
	return s.flat(s.game.current(p).players[p].global_position-s.scenery.global_position)

const REACH := 1.68
# Store the unobstructed jump-off point on the path. An unused part of
# the existing activity byte lets both PCs recover the same vertical arc.
const LEDGE := Vector2(11.,9.47)
const HEIGHT := 1.29
static func jump(progress: float) -> Vector3:
	if progress<=0.: return Vector3.ZERO
	var across := smoothstep(.54,.98,progress)
	return Vector3(0.,smoothstep(.0,.587,progress)*HEIGHT+.19*sin(progress*PI),-.812*across)

static func anchor(a: Dictionary) -> Vector3:
	return Vector3(a.pos.x,B.elevation(a.pos)+.043,a.pos.y)+jump(a.get("rise",0.))

func reach_point(a: Dictionary) -> Vector2:
	return a.pos+Vector2(0,jump(a.get("rise",0.)).z)

func reachable(s,p: int,a: Dictionary) -> bool:
	if float(a.get("rise",0.))<.1: return visible_from(s,p,a.pos)
	var actor: Vector3 = s.game.to_local(s.game.current(p).players[p].global_position)
	var step: Vector3 = anchor(a)-s.datum
	if absf(actor.y-step.y)>1.73: return false
	return s.game.in_reach(actor,step-Vector3.UP*.606)



func visible_from(s,p: int,dest: Vector2) -> bool:
	var actor: Vector3 = s.game.to_local(s.game.current(p).players[p].global_position)
	var where: Vector3 = Vector3(dest.x,B.elevation(dest),dest.y)-s.datum
	return absf(actor.y-where.y)<0.65 and s.game.in_reach(actor,where)

func nearest(s,p: int) -> int:
	var best := REACH
	var found := -1
	var origin := point(s,p)
	for i in animals.size():
		if i in carried or i in stroking:
			continue
		var gap := origin.distance_to(reach_point(animals[i]))
		if gap>=best:
			continue
		if reachable(s,p,animals[i]):
			best = gap
			found = i
	return found

func hint(s,p: int) -> String:
	var unit = s.game.current(p)
	if unit.seat[p]:
		return ""
	if carried[p]>=0:
		return NAMES[species(carried[p])]+" 안는 중    L 내려놓기    E 함께 타기"
	if stroking[p]>=0:
		return NAMES[species(stroking[p])]+" 쓰다듬는 중"
	var i := nearest(s,p)
	if i>=0 and not unit.holding_work(p) and unit.playtime.free_hands(unit,p):
		return NAMES[species(i)]+"    K 쓰다듬기    L 안아 들기"
	return ""

func release_pet(s,p: int,forced:=false):
	var i: int = carried[p]
	if i<0:
		return
	var a: Dictionary = animals[i]
	var unit = s.game.current(p)
	var facing: float = unit.players[p].rotation.y
	# A waist-high sight ray can pass above a case, and ignores people.
	# Test the actual animal capsule before enabling its collisions again.
	var origin := point(s,p)
	var actor: Vector3 = s.game.to_local(unit.players[p].global_position)
	var body: CharacterBody3D = s.contacts.users[s.traffic.N+i]
	for j in (64 if forced else 30):
		var angle := facing+j*2.4
		var dest := origin+Vector2(sin(angle),cos(angle))*(1.05+j*0.05)
		var foot: Vector3 = Vector3(dest.x,B.elevation(dest)+.043,dest.y)-s.datum
		if clear_at(s,dest) and s.game.in_reach(actor,foot) and s.game.clear_pose(body,Transform3D(Basis.IDENTITY,foot)):
			a.pos = dest
			a.home = dest
			a.yaw = angle+PI
			a.dir = Vector2.ZERO
			a.left = 1.4
			carried[p] = -1
			return
	if forced:
		carried[p] = -1

# A delayed second press must never put down a pet just lifted or target
# a different animal that crossed the guest's hand on the way to the host.
func gesture(s,key: String,i: int) -> String:
	var unit = s.game.current(1)
	return "paw/%s/%d/%d/%d/%d/%d"%[key,unit.job,unit.round_id,int(unit.on_road(1)),carried[1],i]

func intent(s,key: String) -> String:
	if s.game.current(1).seat[1]: return "paw/none"
	var i: int = carried[1] if carried[1]>=0 else stroking[1]
	if i<0: i = nearest(s,1)
	return gesture(s,key,i)

# Return false only while a specific moving animal can still enter reach.
# Re-check the original radius, height, wall and both hands on every attempt.
func resolve(s,tag: String,wait: bool) -> bool:
	if tag.length()>70: return true
	var parts := tag.split("/")
	if parts.size()!=7 or parts[1] not in ["pet","liftpet"] or not parts[6].is_valid_int(): return true
	var i := int(parts[6])
	if i<0 or i>=animals.size() or tag!=gesture(s,parts[1],i): return true
	return interact(s,1,parts[1],i,wait)

func interact(s,p: int,key: String,selected: int=-1,wait:=false) -> bool:
	var unit = s.game.current(p)
	if unit.seat[p] or unit.hit[p]>0.1 or unit.playtime.kind[p]:
		return true
	if carried[p]>=0:
		if key=="liftpet" and selected in [-1,carried[p]]:
			release_pet(s,p)
		return true
	if unit.holding_work(p) or not unit.playtime.free_hands(unit,p):
		return true
	var i := selected
	if selected<0:
		i = stroking[p] if stroking[p]>=0 else nearest(s,p)
		if i<0: return true
	else:
		if i>=animals.size() or i in carried or stroking[1-p]==i or (stroking[p]>=0 and stroking[p]!=i): return true
		var dest: Vector2 = reach_point(animals[i])
		var gap := point(s,p).distance_to(dest)
		if gap>2.6 or not reachable(s,p,animals[i]):
			s.game.village.offer(p,"가까이 다가가 다시 손을 내밀어 주세요")
			return true
		if gap>=REACH:
			if wait: return false
			s.game.village.offer(p,"조금 멀어졌어요. 가까이서 다시 시도해 보세요")
			return true
	var a: Dictionary = animals[i]
	var delta: Vector2 = reach_point(a)-point(s,p)
	if delta.length()>1.7:
		return true
	unit.players[p].rotation.y = atan2(delta.x,delta.y)
	a.yaw = unit.players[p].rotation.y+PI
	a.pace = 0.0
	a.dir = Vector2.ZERO
	a.left = 1.46
	a.rise = 0.
	a.racing = false
	a.rest_after = s.town_time()+12.
	if key=="liftpet":
		carried[p] = i
		s.contacts.users[s.traffic.N+i].retire()
		stroking[p] = -1
		affection[p] = 0.0
	else:
		stroking[p] = i
		affection[p] = 1.32
	return true

func cuddle(s):
	for p in 2:
		if carried[p]<0:
			continue
		var pet: Node3D = animals[carried[p]].node
		var unit = s.game.current(p)
		var root: Node3D = unit.dolls[p].root
		var seated: bool = unit.seat[p]
		var driver: bool = seated and unit.mounted_driver(p)
		var seat := root.global_transform
		var offset := Vector3(0,0.375,0.572)
		var size := 0.81
		var yaw := 1.24
		if seated:
			var car = unit.mounted_body(p)
			var truck: bool = car==unit.truck
			var spare: bool = driver and (not unit.seat[1-p] if truck else car.two_seats() and car.rider<0)
			if spare:
				# The pet never reserves the human passenger slot.
				seat = car.global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3(0.59,0.86,unit.seat_z())) if truck else car.seat_frame(1-p)
				offset = Vector3(0,0.26,0.09)
				if not truck and car.pickup:
					seat = car.pickup.part("pet_seat").global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
					offset = Vector3.ZERO
				yaw = 0.16
				size = 0.92
			else:
				offset = Vector3(-0.35 if driver else 0.35,0.53,0.46)
				size = 0.52
				yaw = -0.38 if driver else 0.38
		pet.global_transform = seat*Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size*pet.natural),offset)
		pet.visible = root.is_visible_in_tree()


func build(s):
	rng.seed = 3378
	for row in s.game.village.index.fixed:
		if row[3]:
			continue
		var rect := Rect2(row[0]-row[1],row[1]*2).grow(0.47)
		for x in range(floori(rect.position.x/8),floori(rect.end.x/8)+1):
			for z in range(floori(rect.position.y/8),floori(rect.end.y/8)+1):
				var key := Vector2i(x,z)
				if not blocked.has(key):
					blocked[key] = []
				blocked[key].append(rect)
	for i in HOMES.size():
		var pet := Pet.new()
		s.scenery.add_child(pet)
		pet.build(s.game,species(i))
		var p: Vector2 = HOMES[i]
		for j in 200:
			if clear_at(s,p):
				break
			p = HOMES[i]+Vector2.RIGHT.rotated(j*2.4)*sqrt(j)*2
		pet.position = Vector3(p.x,0.043,p.y)
		animals.append({node=pet,pos=p,home=p,yaw=0.0,pace=0.0,left=0.0,dir=Vector2.ZERO,idle=0.,pose_wait=0.,rise=0.,racing=false,rest_after=0.})
		pet.hide()
	ready = s.game.my==0

func clear_at(s,p: Vector2) -> bool:
	if absf(p.x)>687 or absf(p.y)>465:
		if B.level(p)<.005 or Woods.obstructs(p,.48):
			return false
	elif absf(p.x-62)<9:
		return false
	for rect in blocked.get(Vector2i((p/8).floor()),[]):
		if rect.has_point(p):
			return false
	return s.game.village.index.cells.is_empty() or not s.game.village.index.covered(p,0.45)

func escape(s,p: Vector2,away: Vector2) -> Vector2:
	# Reversing every tick near a fence leaves the animal and the entire
	# lane stuck. Prefer the clearest heading away from the approaching car.
	var dir := away.normalized()
	for angle in [0.,.54,-.54,1.23,-1.23,1.61,-1.61,2.17,-2.17,PI]:
		var trial := dir.rotated(angle)
		if clear_at(s,p+trial*.095) and clear_at(s,p+trial*.19) and clear_at(s,p+trial*.28) and clear_at(s,p+trial*.86):
			return trial
	return -dir

func perch(s,a: Dictionary,dt: float,allowed: bool) -> bool:
	var cal = s.game.calendar
	var p: Vector2 = a.pos
	var stop := Vector2(-LEDGE.x if p.x<0 else LEDGE.x,LEDGE.y)
	var waiting: bool = cal.offset()>72. and cal.offset()<1770. and fposmod(cal.offset(),147.)<58. and cal.weather() not in [cal.RAIN,cal.SNOW]
	var want: bool = allowed and waiting and a.rest_after<s.town_time() and p.distance_squared_to(stop)<272. and clear_at(s,stop)
	if not want:
		if a.rise<=0.: return false
		a.rise = maxf(0.,a.rise-dt*1.86)
		return true
	if p.distance_squared_to(stop)<.041:
		a.pos = p.move_toward(stop,dt*1.3)
		a.rise = minf(1.,a.rise+dt*1.89)
		a.dir = Vector2.ZERO
		a.pace = 0.
		a.left = 1.
		a.yaw = lerp_angle(a.yaw,.04,1.-exp(-4.*dt))
		return true
	if a.rise>0.:
		a.rise = maxf(0.,a.rise-dt*1.86)
		return true
	var to_stop := p.direction_to(stop)
	if clear_at(s,p+to_stop*.6):
		a.dir = to_stop
		a.left = .27
	return false

func move(s,dt: float):
	var focus0 := point(s,0)
	var focus1 := point(s,1)
	for p in 2:
		var unit = s.game.current(p)
		if unit.hit[p]>0.1 or unit.pulling[1-p] or unit.holding_work(p) and not unit.seat[p]:
			release_pet(s,p,true)
		if stroking[p]>=0:
			affection[p] = maxf(0,affection[p]-dt)
			if affection[p]<=0 or unit.seat[p] or unit.hit[p]>0 or point(s,p).distance_to(animals[stroking[p]].pos)>1.72:
				stroking[p] = -1
				affection[p] = 0.0
	for i in animals.size():
		var a: Dictionary = animals[i]
		if i in carried or i in stroking:
			continue
		var p: Vector2 = a.pos
		# Neither camera determines physical accuracy. Keep full 60 Hz near
		# either player, every approaching car and any pet in a shared game.
		var fleeing: Vector2 = s.traffic.shoo[i] if i<s.traffic.shoo.size() else Vector2.ZERO
		a.idle += dt
		if p.distance_squared_to(focus0)>60.*60. and p.distance_squared_to(focus1)>60.*60. and fleeing==Vector2.ZERO and not (family and i in family.owners):
			if a.idle<.095:
				ticks_saved += 1
				continue
		var step: float = minf(.14,a.idle)
		a.idle = 0.
		ticks_done += 1
		# A new player-built object can cover an animal while it rests.
		if not clear_at(s,p):
			for j in 96:
				var safe := p+Vector2.RIGHT.rotated(j*2.4)*sqrt(j+1)*1.25
				if clear_at(s,safe):
					p = safe
					a.pos = p
					break
		var away: Vector2 = fleeing
		for other in animals:
			if other.node!=a.node and p.distance_squared_to(other.pos)<0.83:
				away += (p-other.pos).normalized()*0.28
		for pos in s.traffic.vehicles:
			if p.distance_squared_to(pos)<10:
				away += (p-pos).normalized()
		var guide: float = family.lead(s,i) if family and (i in family.owners) else -1.
		var unowned: bool = guide<0. and not (family and i in family.owners)
		if i==1 and perch(s,a,step,unowned and away.length_squared()<=.01): continue
		a.racing = false
		if unowned and species(i)==0 and i<s.traffic.parallel.size() and away.length_squared()<=.01 and p.distance_squared_to(a.home)<361.:
			var forward: Vector2 = s.traffic.parallel[i]
			if forward!=Vector2.ZERO and clear_at(s,p+forward*1.06):
				a.dir = forward
				a.racing = true
				a.left = .36
		a.left -= step
		if away.length_squared()>0.01:
			a.dir = escape(s,p,away)
			a.left = 0.7
		elif guide<0. and a.left<=0:
			if a.dir!=Vector2.ZERO and rng.randf()<0.65:
				a.dir = Vector2.ZERO
				a.left = rng.randf_range(1.1,4.2)
			else:
				var home: Vector2 = a.home-p
				a.dir = home.normalized().rotated(rng.randf_range(-0.8,0.8)) if home.length()>24 else Vector2.RIGHT.rotated(rng.randf()*TAU)
				a.left = rng.randf_range(2.5,7.4)
		var speed := 2.62 if away.length_squared()>0.4 else 1.07+0.14*(i%3)
		if a.racing: speed = 2.35
		if guide>=0. and away.length_squared()<=.01: speed = guide
		if a.dir!=Vector2.ZERO:
			a.yaw = lerp_angle(a.yaw,atan2(a.dir.x,a.dir.y),1-exp(-7*step))
		a.pace = move_toward(a.pace,speed if a.dir!=Vector2.ZERO else 0.0,step*5)
		var dir := Vector2(sin(a.yaw),cos(a.yaw))
		var dest: Vector2 = p+dir*a.pace*step
		if clear_at(s,dest+dir*0.19) and clear_at(s,dest):
			a.pos = dest
		elif away.length_squared()>.01:
			# Turn on the spot first, keeping the chosen escape direction.
			a.pace = 0.
		else:
			a.dir = -dir.rotated(rng.randf_range(-0.91,0.91))
			a.left = 2.1
			a.pace = 0.0
			a.yaw = atan2(a.dir.x,a.dir.y)

func draw(s,dt: float):
	if not ready:
		return
	var observer := point(s,s.game.my)
	var time: float = s.town_time()
	var ease := 1.-exp(-16*dt)
	var radius: float = settings.PETS[settings.distance] if settings else 52.
	var interval: float = [.094,.051,.024][settings.detail] if settings else .051
	for i in animals.size():
		var a: Dictionary = animals[i]
		var pet: Node3D = a.node
		if i in carried:
			pet.pose(dt,time+i,0.0,0.0)
			pet.love(0)
			pet.held = true
			continue
		if pet.held:
			pet.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*pet.natural),Vector3(a.pos.x,B.elevation(a.pos)+0.043,a.pos.y))
			pet.held = false
		var delta: Vector2 = observer-a.pos
		var gap := delta.length_squared()
		if gap>=radius*radius:
			if pet.visible: pet.hide()
			continue
		var snap := not pet.visible or Vector2(pet.position.x,pet.position.z).distance_squared_to(a.pos)>81.
		if not pet.visible: pet.show()
		var blend := 1.0 if snap or s.game.my==0 else ease
		pet.position = pet.position.lerp(anchor(a),blend)
		pet.rotation.y = lerp_angle(pet.rotation.y,a.yaw,blend)
		var look := angle_difference(a.yaw,atan2(delta.x,delta.y)) if gap<4.2*4.2 else 0.0
		a.pose_wait += dt
		if not snap and a.pose_wait<interval and gap>20.*20. and not (family and i in family.owners): continue
		pet.pose(minf(.12,a.pose_wait),time+i*1.97,a.pace,clampf(look,-0.73,0.73))
		a.pose_wait = 0.
		if a.rise>.91:
			pet.nap(time+i)
		var tilt: Vector2 = s.contacts.users[s.traffic.N+i].lean.rotated(pet.rotation.y)
		pet.body.rotation.z = -tilt.x*.36
		pet.body.rotation.x += tilt.y*.28
		pet.body.position.y += tilt.length()*.13
		var who := stroking.find(i)
		pet.love(affection[who] if who>=0 else 0.0)
	if family: family.render(s)

func packet() -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(animals.size()*12)
	for i in animals.size():
		var a: Dictionary = animals[i]
		data.encode_float(i*12,a.pos.x)
		data.encode_float(i*12+4,a.pos.y)
		data.encode_s16(i*12+8,roundi(wrapf(a.yaw,-PI,PI)*10000))
		data[i*12+10] = mini(255,roundi(a.pace*80))
		if i in carried:
			data[i*12+11] = carried.find(i)+1
		elif i in stroking:
			var p := stroking.find(i)
			data[i*12+11] = 3+p*100+roundi(affection[p]*60)
		elif i==1 and a.rise>0.:
			data[i*12+11] = 203+roundi(a.rise*51.)
	return data

func receive(data: PackedByteArray):
	if data.size()!=animals.size()*12:
		return
	carried.fill(-1)
	stroking.fill(-1)
	affection.fill(0.0)
	for i in animals.size():
		var state := data[i*12+11]
		if state in [1,2]:
			carried[state-1] = i
		elif state>=3 and state<203:
			var p := (state-3)/100
			stroking[p] = i
			affection[p] = ((state-3)%100)/60.0
		var a: Dictionary = animals[i]
		a.rise = float(state-203)/51. if i==1 and state>=203 and state<=254 else 0.
		var location := Vector2(data.decode_float(i*12),data.decode_float(i*12+4))
		if location.is_finite() and preload("res://village/coast.gd").contains(location):
			a.pos = location
		a.yaw = data.decode_s16(i*12+8)*0.0001
		a.pace = data[i*12+10]/80.0
	ready = true
