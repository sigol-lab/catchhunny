extends RefCounted
## The controls belong to a vehicle. The shared dashboard never owns the game.
## 19 bits fit in the existing full-precision numeric snapshot slot.
enum { AUTO, PARK, REVERSE, NEUTRAL, DRIVE }
const GEARS := ["자동","P","R","N","D"]
const TRACKS := ["기본 음악","아침 산책","오솔길","반딧불"]
const WIPERS := ["끔","간헐","연속"]
var vehicle: Node3D
var unit
var rig
var doors := []
var windows := []
var wipers := []
var hood: Node3D
var jack: Node3D
var beam: SpotLight3D
var beam_right: SpotLight3D
var calendar
var hinge := 0
var down := 0
var ignition := true
var brake := false
var gear := AUTO
var lights := true
var wipe := 0
var channel := 0
var level := 2
var service := false
var raised := false
var flat := false
const Fuel = preload("res://village/fuel.gd")
var pump := Fuel.new()
var tag := ""
var book
var fuel := 100.0
var timer := 0.0
var motorized := true
# Three exact fraction bits in the existing cabin word survive compact,
# long, legacy, tractor and town-to-site paths without stealing fuel bits.
var dent := 0
var finish := preload("res://jobs/panel_wear.gd").new()

func word() -> float:
	return float(bits())+float(dent)*.125

func restore_word(n: float,tenths: int):
	unpack(int(n),tenths)
	if tenths: dent = clampi(roundi((n-floorf(n))*8.),0,7)

func reset():
	tag = ""
	book = null
	unpack((1<<5)|(2<<14),1001)
	timer = 0.0

func bits() -> int:
	return gear|(int(not ignition)<<3)|(int(brake)<<4)|(int(lights)<<5)|(wipe<<6)|(hinge<<8)|(down<<10)|(channel<<12)|(level<<14)|(int(service)<<16)|(int(raised)<<17)|(int(flat)<<18)

func unpack(n: int,tenths: int):
	if tenths==0:
		# Pre-dashboard saved shifts have no fuel field or accessory bits.
		reset()
		return
	dent = 0
	gear = clampi(n&7,AUTO,DRIVE)
	ignition = (n&8)==0
	brake = (n&16)!=0
	lights = (n&32)!=0
	wipe = mini((n>>6)&3,2)
	hinge = (n>>8)&3
	down = (n>>10)&3
	channel = (n>>12)&3
	level = (n>>14)&3
	service = bool(n&(1<<16))
	raised = bool(n&(1<<17))
	flat = bool(n&(1<<18))
	fuel = clampf((tenths-1)/10.0,0,100)

func reserve() -> int:
	return ceili(fuel*10.0-0.000001)+1

func running() -> bool:
	return not motorized or (ignition and fuel>0 and not service and not raised and not (rig and rig.axles and rig.axles.failed()))

func locked() -> bool:
	return brake or gear==PARK or raised or service or (not running() and gear!=NEUTRAL)

func throttle(y: float) -> float:
	if locked() or gear==NEUTRAL:
		return 0.0
	if gear==DRIVE:
		y = minf(y,0)
	if gear==REVERSE:
		y = maxf(y,0)
	return y*(0.56 if flat else 1.0)

func advance(speed: float,dt: float):
	if not motorized:
		return
	if absf(speed)>1.21:
		hinge = 0
	if ignition and absf(speed)>0.001:
		# Emergency fuel is quoted in road metres at the base rate.
		# All powertrains fall back to the reserve map in the last 8%.
		var ratio: float = rig.tuning.economical if rig and fuel>8. else 1.
		fuel = maxf(0.0,fuel-dt*absf(speed)*Fuel.RATE*ratio)
		Fuel.track(self)
		if fuel<=0:
			ignition = false

func diary():
	if not is_instance_valid(unit) or not "hub" in unit: return null
	var top = unit.hub if unit.hub else unit
	if not is_instance_valid(top) or not "life" in top or not top.life or not top.life.bound: return null
	return top.life.diary

func pane(before: int,bit: int) -> int:
	var bits := bit & ~before & 15
	if bits:
		var book0 = diary()
		if book0:
			for i in 4:
				if bits&(1<<i): book0.add(book0.GLASS)
	return before | bit

func rollover():
	var book0 = diary()
	if book0: book0.add(book0.ROLL)

func impact(speed: float,hit:=Vector3.INF):
	if motorized and absf(speed)>=4.4 and is_instance_valid(vehicle):
		dent = finish.strike(vehicle,rig,hit,speed)
	if absf(speed)>=5.2:
		var book0 = diary()
		if book0: book0.impact(rig.kind if rig else 1,speed)
	if rig and rig.axles:
		rig.axles.crash(rig,speed,hit)
	elif jack and absf(speed)>7.52:
		flat = true

func label() -> String:
	if raised:
		return "잭 사용 중"
	if service:
		return "보닛 열림"
	if fuel<=0:
		return "연료 부족"
	if rig and rig.axles and rig.axles.label(): return rig.axles.label()
	if not ignition:
		return "시동 꺼짐"
	if brake or (rig and rig.brake):
		return "주차 브레이크"
	if flat:
		return "타이어 손상"
	return GEARS[gear] if gear!=AUTO else ""

func pilot(g) -> int:
	return rig.pilot if rig else g.driver

func id() -> int:
	return rig.machine_id if rig else -1

func speed_now(g) -> float:
	return rig.speed if rig else g.speed

func damage(g) -> int:
	return rig.broken if rig else g.cab_damage

func has_tail() -> bool:
	return rig and rig.kind in [rig.MINI,rig.PICKUP,rig.VAN,rig.CART]

func door_side(g,i: int) -> int:
	if g.seat[i]:
		return 0 if pilot(g)==i else 1
	return 0 if vehicle.to_local(g.players[i].global_position).x<0 else 1

func allow(g,i: int,op: String) -> bool:
	var inside: bool = g.seat[i]
	var driver := inside and pilot(g)==i
	var still := absf(speed_now(g))<0.24
	var free: bool = still and pilot(g)<0 and (not rig or (not rig.operating and rig.snare<0 and not rig.pinned and not rig.dynamics.engaged()))
	var at_side := door_side(g,i)
	match op:
		"start":
			return driver and still and not service and not raised and fuel>0 and not (rig and rig.axles and rig.axles.failed()) and (not ignition or not rig or (not rig.operating and rig.snare<0))
		"secure","loosen":
			if not rig or not still or raised or rig.dynamics.engaged() or absf(rig.lateral)>.25 or rig.dynamics.kick.length()>.25: return false
			var straps = rig.site.tie_down
			return straps.count(rig)>0 and not straps.busy(rig) and (straps.free_count(rig)>0)==(op=="secure")
		"brake","auto","p","r","n","d":
			return driver and still
		"volume":
			return inside and channel>0
		"lights","station","horn":
			return inside
		"wipe":
			return inside and not wipers.is_empty()
		"door0","door1":
			return still and not doors.is_empty() and not (rig and rig.axles and rig.axles.missing&(1<<(6+int(op.right(1))))) and (driver or at_side==int(op.right(1)))
		"glass0","glass1":
			var k := int(op.right(1))
			return inside and not windows.is_empty() and (driver or k==at_side) and not (damage(g)&(1<<k))
		"switch":
			if not rig:
				return driver and still and g.in_cab(1-i)
			return driver and still and rig.rider==1-i and not rig.operating and (not rig.tool or not rig.tool.raised())
		"tail":
			return has_tail() and still and (driver or free) and rig.site.tie_down.tail_clear(rig)
		"hood":
			return free and hood!=null
		"refill","rescue":
			if inside or not still or pilot(g)>=0 or (rig and rig.rider>=0) or not motorized or fuel>=99.999:
				return false
			var q := pump.quote(g,self)
			return (q.here and q.units>0) if op=="refill" else q.more
		"repair":
			return free and (damage(g)!=0 or dent!=0)
		"jack":
			return free and jack!=null
		"wheel":
			return free and raised and flat
		"push":
			return free and gear==NEUTRAL and not brake and not raised and not service and (not rig or (not rig.brake and not rig.attached)) and not g.parked
	return false

func command(g,i: int,op: String) -> bool:
	if not allow(g,i,op):
		return false
	match op:
		"secure","loosen": rig.site.tie_down.adjust(rig,op=="secure",i)
		"start": ignition = not ignition
		"brake":
			brake = not (brake or (rig and rig.brake))
			if rig:
				rig.brake = false
		"auto","p","r","n","d":
			gear = ["auto","p","r","n","d"].find(op)
		"lights":
			lights = not (lights and (not rig or rig.light))
			if rig:
				rig.light = true
		"station": channel = (channel+1)%4
		"volume": level = (level+1)%4
		"wipe": wipe = (wipe+1)%3
		"horn": g.horn = 0.49
		"switch":
			if rig:
				rig.pilot = 1-i
				rig.rider = i
				rig.site.reseat()
			else:
				g.driver = 1-i
		"door0","door1": hinge ^= 1<<int(op.right(1))
		"glass0","glass1": down ^= 1<<int(op.right(1))
		"tail": rig.action(i,"strap")
		"hood": service = not service
		"refill","rescue": return pump.settle(g,self,i,op=="refill")
		"jack":
			raised = not raised
			if rig and rig.axles: rig.axles.touch(rig)
		"wheel":
			if rig and rig.axles:
				var part_id: int = rig.axles.nearest(rig,g.players[i].global_position,true)
				if part_id>=0:
					rig.site.game.life.motor.replace(rig,part_id)
				else: flat = false
			else: flat = false
		"repair":
			dent = 0
			if rig:
				rig.broken = 0
			else:
				g.cab_damage = 0
		"push":
			# Push along the wheelbase, away from the player. Move in the
			# physics tick, with normal vehicle collision and inertia.
			var kick := 1.48 if vehicle.to_local(g.players[i].global_position).z>=0 else -1.48
			if rig:
				rig.speed = kick
			else:
				g.speed = kick
	return true

func fit(g,body: Node3D,model,root: Node3D,width: float,length: float,h: float,tone: String):
	vehicle = body
	unit = g
	rig = model
	if rig and rig.kind in [rig.SKATE,rig.TROLLEY]:
		motorized = false
		return
	if "calendar" in g:
		calendar = g.hub.calendar if g.hub else g.calendar
	beam = SpotLight3D.new()
	root.add_child(beam)
	beam.position = Vector3(0,h+0.26,-length/2-0.08)
	if rig and rig.kind==rig.DIGGER and rig.head:
		beam.reparent(rig.head,false)
		beam.position = Vector3(-0.5,1.5,-1.01)
	beam.rotation.x = -0.158
	beam.light_color = Color("ffecc6")
	beam.light_energy = 3.3
	beam.spot_range = 22.0
	beam.spot_angle = 30
	beam.spot_attenuation = 1.14
	beam.hide()
	# Two partly overlapping pools projected by the lamp pair. The work
	# light above the excavator seat follows the rotating turret instead.
	if not rig or (rig.kind!=rig.DIGGER and rig.lights.size()>=2):
		beam.spot_angle = 24.0
		beam.position.x = -width*0.332
		beam.rotation.y = 0.034
		beam_right = beam.duplicate()
		root.add_child(beam_right)
		beam_right.position.x = -beam.position.x
		beam_right.rotation.y = -beam.rotation.y
	if doors.is_empty():
		return
	if not hood:
		hood = g.group(root,Vector3(0,h+0.65,-length*0.5+0.661))
		var lid = g.box(hood,Vector3(0,0,-0.298),Vector3(width*0.74,0.089,0.61),tone,0.042)
		if not rig:
			g.truck_parts.append(lid)
		for j in 3:
			g.box(hood,Vector3(width*0.21,0.045,-0.214-j*0.095),Vector3(0.33,0.023,0.051),"55606a",0.01)
	jack = g.group(root,Vector3(-width/2-0.11,0,0))
	g.box(jack,Vector3(0,0.07,0),Vector3(0.52,0.111,0.68),"503746")
	for s in [-1,1]:
		g.box(jack,Vector3(0,0.36,0),Vector3(0.14,0.75,0.103),"ffaf39").rotation.x = s*0.65
	g.box(jack,Vector3(0.07,0.67,0),Vector3(0.39,0.084,0.39),"503746")
	jack.hide()

func door(g,root: Node3D,s: int,width: float,depth: float,mid: float,h: float,tone: String,starter:=false) -> Node3D:
	var pivot = g.group(root,Vector3(width*0.5*s,h,mid-depth*0.5))
	doors.append(pivot)
	var panel = g.box(pivot,Vector3(0,0.325,depth*0.5),Vector3(0.094,0.534,depth-0.04),tone,0.046)
	if starter:
		g.truck_parts.append(panel)
	g.box(pivot,Vector3(s*0.06,0.446,depth*0.79),Vector3(0.065,0.091,0.28),"ffedc2")
	g.box(pivot,Vector3(0,0.587,depth*0.5),Vector3(0.081,0.051,depth-0.054),"503746")
	return pivot

var tail_signal := 0

func lamps(g,front,back,lit: bool,reverse: bool,stopping: bool):
	tail_signal = 3 if reverse else 2 if stopping else 1 if lit else 0
	for lamp in front:
		lamp.material_override = g.lens("fff5d6",1.05) if lit else g.paint("efead7")
	for lamp in back:
		if reverse:
			lamp.material_override = g.lens("fff1d1",0.92)
		elif stopping:
			lamp.material_override = g.lens("ff281c",1.18)
		elif lit:
			lamp.material_override = g.lens("ee3624",0.37)
		else:
			lamp.material_override = g.paint("c53a32")

func animate(dt: float,occupied: bool,on: bool,horn: float):
	if not motorized or not beam:
		return
	timer += dt
	if finish.current!=dent: finish.refresh(self)
	beam.visible = lights and on and occupied
	if beam.visible:
		var dark: float = calendar.darkness() if calendar else 0.0
		beam.light_energy = lerpf(1.76,9.72,dark) if beam_right else lerpf(2.5,12.93,dark)
	if beam_right:
		beam_right.visible = beam.visible
		if beam.visible:
			beam_right.light_energy = beam.light_energy
	for k in doors.size():
		var s := -1 if k==0 else 1
		var pivot: Node3D = doors[k]
		pivot.rotation.y = move_toward(pivot.rotation.y,1.143*s if hinge&(1<<k) else 0.0,dt*3.69)
		var pane: Node3D = windows[k]
		pane.scale.y = move_toward(pane.scale.y,0.021 if down&(1<<k) else 1.0,dt*1.76)
		if not (rig and rig.pickup):
			var travel := 0.516 if rig and rig.kind==rig.DIGGER else 0.405
			pane.position.y = 0.592+travel*pane.scale.y
	for arm in wipers:
		var phase := fmod(timer,3.51) if wipe==1 else timer
		var arc := absf(sin(phase*3.22)) if wipe==2 or (wipe==1 and phase<PI/3.22) else 0.0
		if horn>0:
			arc = maxf(arc,absf(sin(horn*5.61)))
		arm.rotation.z = -1.114*arc
	if hood:
		hood.rotation.x = move_toward(hood.rotation.x,1.24 if service else 0.0,dt*3.4)
		jack.visible = raised
