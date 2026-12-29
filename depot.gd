extends "res://moving.gd"

# The truck is driven onto the pad and handed back at the gate. Soap, friction
# and a clean-water jet change the surface. Progress is never based on waiting.
const VAN_COUNT := 3
const FLEET := ["사과 과수원","우유 배달부","가을 호박밭","마을 꽃집","빵집 봉봉","언덕 우체국"]
const LIVERY := ["d55248","6aadd0","ef992d","d17796","a17752","58a783"]
const TOOLS := ["거품총","솔","물총"]
const PAD := Vector3(0,0,-9)
const HANDOVER := Vector3(0,0,-21)
const PICKUP := Vector3(0,0,4.2)
var wash_accessories: Node3D
var van_tops := []
var brushes := []
var fleet_index := 0
var nozzle := [0,2]
var slick := [Vector3.ZERO,Vector3.ZERO]
var swap_cooldown := [0.0,0.0]
var water_level := [1.0,1.0]

func build_pad() -> void:
	build_wash_bays()
	build_vans(FLEET.size())

func build_wash_bays() -> void:
	wash_accessories = group(training_area)
	var style := SystemFont.new()
	style.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR"])
	for k in 2:
		var side: int = SIDES[k]
		var reel := group(wash_accessories, PAD+Vector3(side*4.8,0,0))
		box(reel,Vector3(0,0.81,0),Vector3(0.94,1.65,1.14),TEAL,0.13)
		box(reel,Vector3(0,1.66,0),Vector3(1.09,0.19,1.26),MILK,0.08)
		box(reel,Vector3(-0.51*side,1.2,0),Vector3(0.13,0.55,0.87),DARK,0.06)
		for j in 5:
			var stripe := group(reel,Vector3(-0.57*side,1.22,(j-2)*0.151))
			box(stripe,Vector3.ZERO,Vector3(0.08,0.29,0.086),"86e8f3")
		var brush := group(self)
		brushes.append(brush)
		box(brush,Vector3(0,0,0.33),Vector3(0.1,0.1,0.96),WOOD)
		box(brush,Vector3(0,0,0.76),Vector3(0.53,0.29,0.14),RED,0.07)
		for j in 5:
			ball(brush,Vector3((j-2)*0.097,0,0.88),Vector3(0.14,0.26,0.22),MILK)
		for post in [PICKUP,PAD,HANDOVER]:
			var at: Vector3 = post+Vector3(5.28*side,0,-2.95)
			box(wash_accessories,at+Vector3.UP,Vector3(0.18,2,0.18),WOOD)
			var color := TEAL if post==PAD else "bb6548"
			box(wash_accessories,at+Vector3.UP*2.35,Vector3(2.53,0.89,0.19),color,0.075)
			var label := Label3D.new()
			wash_accessories.add_child(label)
			label.font = style
			label.text = "차량 인수" if post==PICKUP else ("세차장" if post==PAD else "출고")
			label.position = at+Vector3(0,2.36,0.108)
			label.font_size = 52
			label.pixel_size = 0.008
			label.outline_modulate = Color(color)
			label.outline_size = 14
			label.visibility_range_end = 38
			var back := label.duplicate()
			wash_accessories.add_child(back)
			back.position.z -= 0.216
			back.rotation.y = PI
	batch_props(wash_accessories)

func build_vans(count: int) -> void:
	for n in range(van_tops.size(),mini(van_tops.size()+count,FLEET.size())):
		var top := group(truck,Vector3(0,0.94,1.02))
		van_tops.append(top)
		for x in [-1,1]:
			var bin := group(top,Vector3(0.59*x,0,0))
			box(bin,Vector3(0,0.24,0),Vector3(1.11,0.49,2.44),WOOD,0.07)
			for s in SIDES:
				box(bin,Vector3(0,0.32,s*1.21),Vector3(0.52,0.17,0.08),MILK)
			for j in 6:
				var pos := Vector3(0.42*(j%2-0.5),0.55,(j/2-1)*0.73)
				match n:
					0,2:
						ball(bin,pos,Vector3(0.49,0.44,0.53),RED if n==0 else "ff9632")
						box(bin,pos+Vector3.UP*0.23,Vector3(0.093,0.19,0.076),WOOD)
						ball(bin,pos+Vector3(0.08,0.26,0),Vector3(0.22,0.09,0.19),"77bf49")
					1:
						cylinder(bin,pos,0.19,0.58,"c7d8e3")
						cylinder(bin,pos+Vector3.UP*0.29,0.15,0.11,MILK)
					3:
						box(bin,pos+Vector3.UP*0.11,Vector3(0.088,0.53,0.08),"76ba57")
						for i in 5:
							var a := i*TAU/5
							ball(bin,pos+Vector3(sin(a)*0.16,0.38,cos(a)*0.16),Vector3.ONE*0.22,"ffc34b" if j%2 else "ee87b3")
						ball(bin,pos+Vector3.UP*0.41,Vector3.ONE*0.21,MILK)
					4:
						ball(bin,pos,Vector3(0.38,0.49,0.74),"eaac53")
						for i in 3:
							ball(bin,pos+Vector3(0,0.223,(i-1)*0.112),Vector3(0.19,0.06,0.064),MILK)
					5:
						box(bin,pos,Vector3(0.4,0.43,0.66),"bc915c")
						box(bin,pos,Vector3(0.42,0.45,0.098),MILK)
		batch_props(top)

func configure_work(next: int, view_only: bool) -> void:
	super.configure_work(next,view_only)
	if job==Job.BIG_WASH and not wash_accessories:
		build_pad()
	if wash_accessories:
		wash_accessories.visible = job==Job.BIG_WASH
		for top in van_tops:
			top.hide()
		for brush in brushes:
			brush.hide()
	fleet_index = 0
	slick = [Vector3.ZERO,Vector3.ZERO]
	swap_cooldown = [0.0,0.0]
	nozzle = [0,2]
	decorate()
	if job==Job.BIG_WASH:
		for i in 2:
			players[i].position = PICKUP+Vector3(SIDES[i]*2.1,0.04,1.14)
		next_van(0)

func decorate() -> void:
	super.decorate()
	if job==Job.BIG_WASH and van_tops.size()==FLEET.size():
		if starter_model:
			starter_model.repaint(paint(LIVERY[van_style()]))
		for m in truck_parts:
			m.material_override = paint(LIVERY[van_style()])
		for j in FLEET.size():
			van_tops[j].visible = j==van_style()

func van_style() -> int:
	return (fleet_index+VAN_COUNT*int(second_fleet))%FLEET.size()

func van_count() -> int:
	# An older save may already be on its fourth or later vehicle.
	return maxi(2 if light_order else VAN_COUNT,fleet_index+1)

func next_van(i: int) -> void:
	fleet_index = i
	for p in 2:
		if in_cab(p):
			act(p,"ride")
		if players[p].position.distance_to(PICKUP)<3.3:
			players[p].position = PICKUP+Vector3(SIDES[p]*2.12,0.03,1.14)
	driver = -1
	speed = 0
	truck.transform = Transform3D(Basis.IDENTITY,PICKUP)
	water_level = [1.0,1.0]
	aiming = [-1,-1]
	for mark in spots:
		mark.value = 0.0
	decorate()

func in_pad() -> bool:
	var off := truck.position-PAD
	return absf(off.x)<1.61 and absf(off.z)<1.88 and absf(speed)<0.16

func van_complete() -> bool:
	return work_done>=(fleet_index+1)*spots.size()

func act(p: int, key: String) -> void:
	if job!=Job.BIG_WASH:
		super.act(p,key)
		return
	if key=="strap" and not seat[p] and swap_cooldown[p]<=0.0:
		nozzle[p] = (nozzle[p]+1)%3
		foam_mode[p] = nozzle[p]==0
		swap_cooldown[p] = 0.18
		aiming[p] = -1
		return
	if key!="grab":
		super.act(p,key)

func adjust_step(p: int, step: Vector3) -> Vector3:
	if job!=Job.BIG_WASH:
		return super.adjust_step(p,step)
	var pos := players[p].position
	if absf(pos.x)<4.4 and absf(pos.z-PAD.z)<3.8:
		slick[p] = slick[p].lerp(step*(0.41 if acting[p] else 0.92),0.143)
	else:
		slick[p] = step
	return slick[p]

func water_gun_visible(i: int) -> bool:
	if job==Job.BIG_WASH:
		return not seat[i] and not on_road(i) and nozzle[i]!=1 and water_level[i]>0
	return super.water_gun_visible(i)

func pad_target(p: int) -> int:
	var best := INF
	var chosen := -1
	var pos := Space.local(self,truck,players[p].position+Vector3.UP*1.04)
	var close: bool = nozzle[p]==1 or sprinting[p]
	for k in spots.size():
		var spot: Dictionary = spots[k]
		if spot.value>=3 or (not sprinting[p] and int(spot.value)!=nozzle[p]):
			continue
		var off: Vector3 = pos-spot.p
		var depth: float = off.dot(spot.normal)
		if depth<0.025 or depth>(1.31 if close else 3.1):
			continue
		var side: float = absf(off.dot(spot.normal.cross(Vector3.UP)))
		var range_limit := 0.61 if close else 0.58+depth*0.24
		if side>range_limit:
			continue
		var cost: float = side+0.19*depth+0.21*absf(off.y)
		if aiming[p]==k:
			cost -= 0.14
		if cost<best:
			best = cost
			chosen = k
	return chosen

func high_pressure() -> bool:
	return int(elapsed)%100>=80

func wash_vans(dt: float) -> void:
	steer_truck(dt)
	for p in 2:
		swap_cooldown[p] = maxf(0,swap_cooldown[p]-dt)
		var before := players[p].position
		walk(p,dt)
		var worker := players[p]
		var change := worker.position-before
		var active: bool = not seat[p] and acting[p] and hit[p]<0.22 and not pulling[p] and not pulling[1-p]
		var in_station := absf(speed)<0.16
		var reachable: bool = sprinting[p] or nozzle[p]==1 or water_level[p]>0
		aiming[p] = pad_target(p) if active and in_station and reachable else -1
		var tank_pos := worker.position-PAD
		if absf(absf(tank_pos.x)-4.8)<1.17 and absf(tank_pos.z)<1.38:
			water_level[p] = 1
		if not active or not reachable:
			continue
		var target_index: int = aiming[p]
		if nozzle[p]!=1 and not sprinting[p]:
			water_level[p] = maxf(0,water_level[p]-dt/(45.0 if fitted(34) else 30.0))
		if target_index>=0:
			var spot: Dictionary = spots[target_index]
			var dir := worker.position.direction_to(Space.point(self,truck,spot.p))
			worker.rotation.y = atan2(dir.x,dir.z)
			var rate := dt*(0.87 if nozzle[p]==0 else 0.93)*(1.17 if fitted(30) else 1.0)*book.proficiency()*(1.35 if high_pressure() else 1.)
			if nozzle[p]==1 or sprinting[p]:
				var tangent: Vector3 = truck.basis*spot.normal.cross(Vector3.UP)
				var slip := change.dot(tangent)
				# A long sweep or several short strokes work. No gain from a still brush.
				rate = minf(absf(slip),dt*2.1)/(2.55 if fleet_index%2 else 2.12)
			spot.value = minf(3 if sprinting[p] else nozzle[p]+1,spot.value+rate)
			if spot.value>=3:
				work_done += 1
				completed_by = p
		if nozzle[p]!=1 and not sprinting[p]:
			var line := worker.basis.z
			impulses[p] -= line*dt*(4.1 if fitted(30) else 2.75)
			var gap := players[1-p].position-worker.position
			if not seat[1-p] and gap.length()<3.55 and gap.normalized().dot(line)>0.90 and (target_index<0 or gap.length()<worker.position.distance_to(Space.point(self,truck,spots[target_index].p))):
				impulses[1-p] += line*dt*21
	if not finished and van_complete() and truck.position.distance_to(HANDOVER)<2.0 and absf(speed)<0.16:
		if fleet_index+1>=van_count():
			pay_work(driver if driver>=0 else completed_by)
		else:
			next_van(fleet_index+1)

func hand_task(p: int,k: int) -> Vector3:
	if job==Job.BIG_WASH and nozzle[p]==1 and not seat[p] and not pulling[p] and punch[p]<0.31:
		return brushes[p].position+brushes[p].basis.z*(0.25 if k==0 else 0.04)
	return super.hand_task(p,k)

func animate(dt: float) -> void:
	super.animate(dt)
	if job!=Job.BIG_WASH:
		return
	for p in 2:
		var brush: Node3D = brushes[p]
		brush.visible = nozzle[p]==1 and not seat[p] and not on_road(p)
		if not brush.visible:
			continue
		var body := players[p]
		brush.transform = body.transform
		brush.position = body.position+Vector3.UP*0.95+body.basis.z*0.31
		if aiming[p]>=0 and acting[p]:
			var aim := Space.point(self,truck,spots[aiming[p]].p)
			if brush.position.distance_squared_to(aim)>0.01:
				brush.look_at(aim+global_position,Vector3.UP,true)
				brush.scale.z = maxf(0.43,brush.position.distance_to(aim)/0.9)

func tick(dt: float) -> void:
	if job!=Job.BIG_WASH:
		super.tick(dt)
		return
	if counting_time():
		elapsed += dt
	wash_vans(dt)
