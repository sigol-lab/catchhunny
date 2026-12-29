extends "res://jobs/field.gd"
## A single mixed dispatch. Old two-wave manifests retain their positions. The recipient lives on the back of
## the waybill. A wrong parcel stays on the spot for another delivery.
var BOXES := 18
var DEPARTURES := 2
const DOCK := 30.0
const STOP := -33.0
var van: Rig
var shelves := []
var invoices := []
var labels := []
var ribbon := []
var band := []
var ticket := 0
var received := 0
var wrapped := 0
var suffix := []
var racks := []
var flag_count := 0
var stress := 0.0

func address(i: int) -> int:
	return ((i*5+i/2+stage)%2) if alt else (i*2+i/6+stage*2)%3

func place(j: int) -> String:
	return (["물리","화학"] if alt else ["약국","빵집","꽃집"])[j]

func home_spot(i: int) -> Vector3:
	return at((-1 if i%2==0 else 1)*(6.6+(i/2%3)*4.6),38.75+(i/6)*4.16)

func doorstep(code_id: int) -> Vector3:
	return at((code_id*2-1)*14.9 if alt else (code_id-1)*15.8,-51.3)

func upper(i: int) -> bool:
	return (i+stage*3)%4==0 if alt else (i+stage)%5==1

func setup():
	if game.light_order:
		BOXES = 12
		DEPARTURES = 1
	await build_land(23,55,"e0cca6" if alt else "afcb85","town")
	if discarded: return
	controls = "F 집기·배달   G 송장   Q 포장·장치   E 높이·탑승   N 지도   R 복구"
	game.field_art.pave(box(land,at(0,0,0.007),Vector3(14,0.014,99),"959a92",0),game.field_art.TAR,"727b7c")
	for k in [-1,1]:
		if slice_until and await build_pause(): return
		for z in range(-27,28,3):
			box(land,at(k*5.34,z,0.021),Vector3(0.16,0.019,1.47),OAT,0)
		for i in range(4):
			var z := 21-i*13
			var pos := at(11.29*k,z)
			if alt:
				var n := shack(pos,-k*PI/2,"efb784","578eb6")
				box(n,at(0,2.56,3.61),Vector3(4.25,0.86,0.17),IRON)
				block(pos+Vector3.UP*0.66,Vector3(4.77,1.3,6.04),PLANK)
			else:
				stall(pos,k,i)
			game.tree(at(16.91*k,z-3),land)
			game.tree(at(k*7.05,z+5.01),land)
		for z in [-11,12]:
			var width := 3.2 if (k>0)==(z<0) else 1.43
			block(at(k*(5.73-width*0.5),z,0.55),Vector3(width,1.06,0.74),RED)
			box(land,at(k*(5.73-width*0.5),z,0.56),Vector3(width*0.96,0.21,0.77),OAT)
	for k in (2 if alt else 3):
		if slice_until and await build_pause(): return
		var pt := doorstep(k)
		var tint: String = PALETTE[k]
		pad(pt,6.34,4.77,tint)
		marker(pt+at(0,-1.51),place(k),tint,2.26)
		var counter := group(pt+at(0,-1.16),land)
		box(counter,at(0,0,0.44),Vector3(4.96,0.82,1.24),"b87d50")
		for h in [0.86,1.69]:
			box(counter,at(0,0,h),Vector3(5.24,0.15,1.41),OAT)
		for x in [-2.39,2.39]:
			box(counter,at(x,0,1.27),Vector3(0.14,0.91,1.36),PLANK)
		var full := []
		# Reserve just enough shelf space for this route. Both twelve
		# and eighteen boxes divide evenly over each set of destinations.
		for i in BOXES*DEPARTURES/(2 if alt else 3):
			var model := group(at((i%6-2.5)*0.76,-1.1,1.16+0.66*(i/6)),counter)
			box(model,Vector3.ZERO,Vector3(0.69,0.52,0.65),tint)
			box(model,Vector3.ZERO,Vector3(0.11,0.54,0.67),OAT)
			model.hide()
			full.append(model)
		shelves.append(full)
		if alt:
			for x in [-4.84,4.84]:
				block(pt+at(x,0.82,1.13),Vector3(0.26,2.22,6.16),SKY)
				block(pt+at(x*0.78,3.89,0.81),Vector3(2.38,1.64,0.27),GOLD)
		else:
			for j in range(4):
				var awning := box(counter,at(j*1.37-2.06,-0.3,3.01),Vector3(1.41,0.22,2.21),tint if j%2 else OAT,0.1)
				awning.rotation.x = 0.12
			for side in [-1,1]:
				post(counter,at(2.59*side,-0.36,1.45),0.077,3.0,PLANK)
	if alt:
		block(at(0,-47,1.08),Vector3(13.86,2.17,0.49),"d2995d")
		sign_at(land,at(0,-47,2.6),"과학관",INK)
	pad(at(0,43.31),41,16.8,"d9b784")
	pad(at(0,-33),5.51,8.2,"ae906c")
	pad(at(0,DOCK),5.51,8.2,"ae906c")
	marker(at(3.87,34.61),"택배소")
	marker(at(-4.34,-37.6),"하역장",RED)
	if slice_until and await stage_model(Rig.VAN): return
	van = spawn(Rig.VAN,at(0,DOCK))
	if slice_until and await stage_model(Rig.MINI): return
	spawn(Rig.MINI,at(-10,29.71))
	if slice_until and await stage_model(Rig.SKATE): return
	spawn(Rig.SKATE,at(4.76,30.4))
	if slice_until and await stage_model(Rig.TROLLEY): return
	spawn(Rig.TROLLEY,at(9.36,29.3))
	for i in BOXES:
		if slice_until and await build_pause(): return
		var pos := home_spot(i)
		var sz := Vector3(0.71,0.62,0.69) if i%4 else Vector3(0.82,0.53,0.67)
		var j := item(pos,sz,8.1+(i%4)*1.74,"c9874c","",RACK)
		var n: Node3D = skin[j]
		band.append(box(n,at(0,0,0),sz*Vector3(1.033,1.033,0.175),OAT))
		var info_card := group(at(-0.14,0,sz.y*0.51),n)
		box(info_card,Vector3.ZERO,Vector3(0.31,0.036,0.37),OAT)
		for m in 5:
			box(info_card,at(0,0.053*m-0.1,0.019),Vector3(0.21 if m%2 else 0.13,0.018,0.023),INK)
		invoices.append(info_card)
		labels.append(sign_at(n,at(0,0,0.61),"",INK,0.0064))
		var safety := group(Vector3.ZERO,n)
		for k in [-1,1]:
			box(safety,at(sz.x*0.39*k,0),Vector3(0.092,sz.y+0.06,sz.z+0.06),SEA)
		ribbon.append(safety)
		var tile := pad(pos,2.21,2.1,"cda373")
		racks.append(tile)
	pair_start(at(0,35.4),2.19,0)
	progress(0,DEPARTURES*BOXES)

func stall(pos: Vector3,side: int,idx: int):
	var n := group(pos,land)
	n.rotation.y = -side*PI/2
	game.solid(ground,pos+Vector3.UP*0.51,Vector3(2.61,1.02,4.58))
	game.field_art.counters(n,idx)


func custom(pn: int,key: String) -> bool:
	var i: int = hand[pn] if hand[pn]>=0 else nearest(pn)
	if i<0:
		return false
	if key=="punch":
		ticket |= 1<<i
		game.punch[pn] = 0.38
		latch(pn)
		return true
	if key=="strap":
		wrapped |= 1<<i
		latch(pn)
		return true
	return false

func vehicle_action(r: Rig,_pn: int,key: String) -> bool:
	if r.kind==Rig.VAN and key=="strap" and absf(r.speed)>0.5:
		return true
	return false

func traction(r: Rig) -> float:
	return 0.27 if r.kind==Rig.VAN and r.open else 1.0

func vehicle_tick(r: Rig,dt: float):
	var shaking := absf(r.turn_rate()*r.speed)+absf(r.surge)*0.25
	if shaking<1.81 or r.kind==Rig.SKATE:
		return
	for j in goods.size():
		if owner_id[j]!=r.machine_id or state[j]!=CARGO:
			continue
		if alt and not (wrapped&(1<<j)):
			amount[j] += shaking*dt*0.16
			if amount[j]>1:
				ticket &= ~(1<<j)
				amount[j] = 0

func fits(j: int) -> bool:
	return ticket&(1<<j)!=0 and (not alt or wrapped&(1<<j)!=0)

func deliver(i: int):
	store(i)
	received += 1
	progress(received,BOXES*DEPARTURES)
	latch()

func drop(pn: int,i: int) -> bool:
	var pt := doorstep(address(i))
	if distance(goods[i].position,pt)<2.61 and fits(i):
		if not upper(i) or goods[i].position.y>1.47:
			deliver(i)
			return true
	return super.drop(pn,i)

func step(dt: float):
	for i in BOXES:
		if state[i]!=LOOSE: continue
		var pos := goods[i].position
		var addressed := fits(i) and distance(pos,doorstep(address(i)))<2.61 and (not upper(i) or pos.y>1.47)
		if resting(i,dt,addressed):
			deliver(i)
	if received==BOXES and stage+1<DEPARTURES:
		stage = 1
		ticket = 0
		wrapped = 0
		for i in BOXES:
			return_item(i)
			amount[i] = 0.0

func refresh():
	var sent := [0,0,0]
	for j in BOXES:
		var shop := address(j)
		if state[j]==STOWED:
			sent[shop] += 1
		var identified := ticket&(1<<j)!=0
		var safety := wrapped&(1<<j)!=0
		var text := place(shop)+(" ↑" if upper(j) else "") if identified else "송장"
		if alt and not safety:
			text += " · 유리"
		labels[j].text = text
		labels[j].outline_modulate = Color(PALETTE[shop] if identified else INK)
		band[j].material_override = game.paint(PALETTE[shop] if identified else OAT)
		ribbon[j].visible = safety
		labels[j].visible = state[j]!=CARGO
		racks[j].visible = state[j]==RACK
	for k in shelves.size():
		for j in shelves[k].size():
			shelves[k][j].visible = j<sent[k]+stage*(BOXES/(2 if alt else 3))

func tally(pn: int) -> String:
	var r := vehicle(pn)
	var n := cargo_count(r if r else van)
	if DEPARTURES==1: return "인수 %d / %d    적재 %d"%[game.work_done,BOXES,n]
	return "%d차    인수 %d / %d    적재 %d"%[stage+1,game.work_done,BOXES*DEPARTURES,n]

func pack_extra(f: PackedFloat32Array):
	f.append_array([ticket,wrapped,received])

func restore_extra(f: PackedFloat32Array,k: int):
	stage = mini(DEPARTURES-1,stage)
	ticket = int(f[k])
	wrapped = int(f[k+1])
	received = clampi(int(f[k+2]),0,BOXES*DEPARTURES)
	progress(received,BOXES*DEPARTURES)
