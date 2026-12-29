extends "res://jobs/field.gd"
## Each rope pulls one end of a real deck. Cleaning happens where the head
## of the wand meets the facade, including the bend of the lighthouse glass.
const WIDTH := 12
const ROWS := 9
const PANES := WIDTH*ROWS
var FACADES := 3
const NEED := 103
const GAP := 1.58
const LIMIT := GAP*(ROWS-1)
var water := PackedFloat32Array()
var wiped := PackedFloat32Array()
var flags_leaf := PackedByteArray()
var marks := []
var dried := []
var curtain := []
var gondola: Node3D
var wires := []
var wheels := []
var bars := []
var meter := []
var lamps := []
var cable := [0.0,0.0]
var drift := [0.0,0.0]
var aboard := [false,false]
var across := [-2.5,2.5]
var target := [-1,-1]
var swept := [0,0,0]
var curtain_pos := [0.0,0.0,0.0]
var products := []
var stroke := [0.0,0.0]
var wind := 0.0
var wind_v := 0.0
var last_panel := -1
var rescue := false
var chalks := []
var wand := []
var trim := []

func base(id: int) -> Vector3:
	return at((id-1)*17,-3.1)

func glass_point(id: int,x: float,h: float) -> Vector3:
	return base(id)+at(x,-1.28-(0.024*x*x if not alt else 0.0),h+1.27)

func panel_point(j: int) -> Vector3:
	return glass_point(j/PANES,(j%WIDTH-5.5)*1.0,(j%PANES/WIDTH)*GAP)

func add_facade(id: int):
	var pos := base(id)
	var tint: String = [RED,SEA,"396a90"][id]
	var skyline := group(pos,land)
	block(pos+at(0,-6.16,7.88),Vector3(14.11,15.8,7.73),tint)
	box(skyline,at(0,-2.64,7.87),Vector3(14.81,15.7,0.54),OAT)
	for signum in [-1,1]:
		post(skyline,at(signum*6.67,-1.91,7.99),0.57,16.17,tint)
		for y in [3.26,8.01,12.87]:
			post(skyline,at(signum*6.67,-1.91,y),0.624,0.47,OAT)
	box(skyline,at(0,-2.19,15.83),Vector3(15.37,0.57,2.48),OAT,0.19)
	for z in range(3):
		box(skyline,at(0,-5.42,16.19+z*0.27),Vector3(14.56-z*0.71,0.34,8.71-z*0.66),tint)
	if not alt:
		var tower := group(at(0,-5.5,16.16),skyline)
		post(tower,Vector3.UP*1.98,3.08,3.66,OAT)
		post(tower,Vector3.UP*2.29,3.16,1.76,tint)
		for k in 12:
			post(tower,at(2.95*sin(k*PI/6),2.95*cos(k*PI/6),4.72),0.108,2.04,IRON)
		orb(tower,Vector3.UP*4.78,Vector3.ONE*3.32,GOLD)
		post(tower,Vector3.UP*5.93,3.34,0.51,RED)
		post(tower,Vector3.UP*6.56,1.39,0.89,OAT)
	var sign_bar := group(pos+at(0,-0.69,7.23))
	sign_bar.visible = alt
	curtain.append(sign_bar)
	box(sign_bar,Vector3.ZERO,Vector3(4.37,1.24,0.21),tint,0.1)
	sign_at(sign_bar,at(0,0.18),"마을 시청",tint,0.009)
	for i in PANES:
		if slice_until and i%4==0 and await build_pause(): return
		var n := id*PANES+i
		var pt := panel_point(n)
		var holder := group(pt)
		if not alt:
			holder.rotation.y = (pt.x-pos.x)*0.048
		var pane := box(holder,at(0,-0.075),Vector3(0.958,1.49,0.12),["4b90a4","5298a8","49899c"][(n+i/WIDTH)%3],0.045)
		# Duplicate only the dirt, batch the hundreds of small mullions.
		box(skyline,pt-pos+at(-0.49,-0.02),Vector3(0.072,1.64,0.17),OAT)
		box(skyline,pt-pos+at(0,0,0.759),Vector3(1.02,0.049,0.133),OAT)
		var mess := group(Vector3.ZERO,holder)
		marks.append(mess)
		for k in 3:
			var h := 0.77+0.33*sin(i*1.76+k*5.81)
			var blob := orb(mess,at((k-1)*0.277,0.038,cos(k*2.44+i)*0.198),Vector3(0.35,h,0.035),"825640")
			blob.rotation.z = 0.22*sin(i+k)
			wiped.append(0.0)
		var leaf := group(at(0,0.136),holder)
		dried.append(leaf)
		orb(leaf,Vector3.ZERO,Vector3(0.51,0.801,0.045),GOLD).rotation.z = 0.57
		box(leaf,at(0,0.051),Vector3(0.033,0.86,0.021),PLANK).rotation.z = 0.57
		water.append(0.0)
		flags_leaf.append(1 if alt and (i*7+id*3)%9==2 else 0)
		products.append(pane)
		chalks.append(-1)
	for j in [-1,1]:
		box(skyline,at(6.07*j,-0.67,16.28),Vector3(0.34,0.43,2.86),IRON)
		var reel := post(skyline,at(6.07*j,0.24,16.25),0.61,0.56,GOLD)
		reel.rotation.z = PI/2
		wheels.append(reel)
	if slice_until and await build_pause(): return
	game.batch_props(skyline)
	meter.append(sign_at(skyline,at(0,0.71,2),"",tint,0.01))
	pins.append([pos,["서관","중앙","동관"][id],tint])
	pad(pos+at(0,1.49),13.74,4.86,"74898c")

var wash_jets := []

func setup():
	if game.light_order:
		FACADES = 2
	for pn in 2:
		var stream := preload("res://jobs/water_jet.gd").new()
		add_child(stream)
		wash_jets.append(stream)
	await build_land(27,17,"d6c6ac" if alt else "c6aa84","town" if alt else "pier")
	if discarded: return
	for id in FACADES:
		await add_facade(id)
		if discarded: return
	if slice_until and await build_pause(): return
	controls = "E 승강대   A·D 발판 이동   W·S 로프   Q 도구   F 닦기   G 낙엽   R 수평"
	gondola = group(base(0))
	box(gondola,at(0,0,-0.065),Vector3(12.76,0.25,1.27),GOLD,0.094)
	for i in range(-9,10):
		box(gondola,at(i*0.643,0.572,-0.065),Vector3(0.23,0.244,0.171),INK).rotation.z = 0.5
	for side in [-1,1]:
		if slice_until and await build_pause(): return
		var eye := at(side*6.07,0,0.66)
		var end := group(eye,gondola)
		box(end,Vector3.ZERO,Vector3(0.22,1.36,1.18),GOLD)
		post(end,Vector3.UP*0.66,0.12,0.57,IRON)
		bars.append(end)
		wires.append(cord(self,INK,0.064))
		lamps.append(orb(end,at(0,0.6,0.31),Vector3.ONE*0.26,SEA))
		var broom := group()
		box(broom,Vector3.ZERO,Vector3(0.081,0.083,1.53),OAT)
		box(broom,at(0,-0.71),Vector3(0.66,0.32,0.151),GOLD,0.072)
		box(broom,at(0,-0.71),Vector3(0.77,0.11,0.21),SEA)
		wand.append(broom)
	for k in range(-7,8):
		box(land,at(k*3.56,7.46,0.03),Vector3(2.06,0.064,0.11),OAT)
		orb(land,at(k*3.56,12.1,0.44),Vector3(1.54,0.89,1.21),PLANK)
		orb(land,at(k*3.56,12.1,0.81),Vector3(1.84,1.38,1.47),MINT)
	pair_start(base(0)+at(0,2.13),2.14)
	tool = [0,1]
	progress(0,NEED*FACADES)

func boom():
	var pos := base(stage)
	var avg: float = (cable[0]+cable[1])*0.5
	gondola.position = pos+at(wind,0,avg+0.08)
	gondola.rotation.z = atan2(cable[1]-cable[0],12.14)
	for k in 2:
		var start := pos+at(6.07*(k*2-1),0,16.27)
		stretch(wires[k],start,Space.point(self,bars[k])+Vector3.UP*0.81)
		wheels[stage*2+k].rotation.x = cable[k]/0.61
		lamps[k].material_override = game.paint(RED if absf(cable[0]-cable[1])>1.27 else SEA)

func custom(pn: int,key: String) -> bool:
	if key=="ride":
		var pt := here(pn)-base(stage)
		if cable.max()<0.21 and absf(pt.x)<6.97 and absf(pt.z)<2.99:
			aboard[pn] = not aboard[pn]
			actor(pn).collision_layer = 0 if aboard[pn] else 8
			game.impulses[pn] = Vector3.ZERO
			game.pulling = [false,false]
			across[pn] = clampf(pt.x,-5.91,5.91)
			if not aboard[pn]:
				actor(pn).position = base(stage)+at(across[pn],1.39+pn,0.08)
				actor(pn).force_update_transform()
			latch(pn)
		return true
	if key=="strap":
		tool[pn] = 1-tool[pn]
		latch(pn)
		return true
	if aboard[pn]:
		if key=="punch":
			var j := pick(pn)
			if j>=0:
				if flags_leaf[j]:
					flags_leaf[j] = 0
				if blocked(j):
					curtain_pos[stage] = 4.76 if panel_point(j).x<base(stage).x+0.57 else -4.76
				latch(pn)
		return true
	return false

func recover(_pn: int):
	rescue = true

func fixed_view(pn: int) -> bool:
	return aboard[pn]

func walk_override(pn: int,_dt: float) -> bool:
	return aboard[pn]

func blocked(j: int) -> bool:
	return alt and j%PANES/WIDTH==4 and absf(j%WIDTH-5.5-curtain_pos[stage])<=2.14

func pick(pn: int) -> int:
	var local := here(pn)-base(stage)
	var col := roundi(local.x+5.5)
	var row := roundi(local.y/GAP)
	if col<0 or col>=WIDTH or row<0 or row>=ROWS:
		return -1
	var id := stage*PANES+row*WIDTH+col
	var pt := panel_point(id)
	if absf(here(pn).y+1.18-pt.y)>0.65:
		return -1
	return id

func hand_point(pn: int,k: int) -> Vector3:
	if not aboard[pn]:
		return Vector3.INF
	var goal := wand_tip(pn)
	return here(pn).lerp(goal,0.41 if k else 0.26)+at((2*k-1)*0.095,0,0.64)

func wand_tip(pn: int) -> Vector3:
	var j: int = target[pn]
	if j>=0:
		var pt := panel_point(j)
		return pt+at(clampf(here(pn).x-pt.x,-0.32,0.32),0.09,sin(game.elapsed*10)*0.41)
	return here(pn)+at(0,-0.81,1.44)

# Wash up a vertical strip from the street. Move sideways for the three
# bands, or gain height on a platform to reach a higher pane first.
func street_wash(pn: int,dt: float):
	var pos := here(pn)
	var dx := pos.x-base(stage).x
	var col := roundi(dx+5.5)
	if col<0 or col>=WIDTH or pos.z<base(stage).z-0.79 or pos.z>base(stage).z+3.78:
		return
	for row in ROWS:
		var j := stage*PANES+row*WIDTH+col
		if water[j]>=2 or panel_point(j).y<pos.y-0.5:
			continue
		target[pn] = j
		spray[pn] = j
		if blocked(j):
			curtain_pos[stage] = 4.76 if dx<0.57 else -4.76
		if flags_leaf[j]:
			flags_leaf[j] = 0
		if water[j]<1:
			water[j] = minf(1,water[j]+dt*.69)
			return
		var band := clampi(roundi((pos.x-panel_point(j).x)*3.46),-1,1)+1
		wiped[j*3+band] = minf(1,wiped[j*3+band]+dt*1.27)
		water[j] = 1.0+(wiped[j*3]+wiped[j*3+1]+wiped[j*3+2])/3.0
		if water[j]>=2:
			swept[stage] += 1
			progress(stage*NEED+mini(swept[stage],NEED),NEED*FACADES)
			latch(pn)
		return

func step(dt: float):
	wind_v += (-wind*3.41-wind_v*1.5+sin(game.elapsed*1.95)*(1.38 if alt else 0.79))*dt
	wind += wind_v*dt
	for k in 2:
		target[k] = -1
		spray[k] = -1
		var move: Vector2 = game.motion[k] if aboard[k] else Vector2.ZERO
		var drive: float = -move.y*1.55
		drift[k] = move_toward(drift[k],drive,dt*5.18)
		if rescue:
			drift[k] = -2.63
		var cap: float = cable[1-k]
		cable[k] = clampf(cable[k]+drift[k]*dt,maxf(0,cap-1.83),minf(LIMIT,cap+1.83))
		if aboard[k]:
			var slope: float = cable[0]-cable[1]
			across[k] = clampf(across[k]+(move.x*3.64+slope*0.37)*dt,-5.93,5.93)
	if rescue and cable.max()<0.02:
		rescue = false
		drift = [0.0,0.0]
	boom()
	for k in 2:
		if not aboard[k]:
			if by_hand(k):
				street_wash(k,dt)
			continue
		actor(k).position = Space.point(self,gondola,at(across[k],0.12,0.079))
		actor(k).rotation.y = PI
		if not game.acting[k]:
			continue
		var j := pick(k)
		target[k] = j
		if j<0 or blocked(j) or flags_leaf[j]>0 or water[j]>=2:
			continue
		var can_soap: bool = (tool[k]==0 or game.sprinting[k]) and water[j]<1.0
		if can_soap or ((tool[k]==1 or game.sprinting[k]) and water[j]>=1):
			if can_soap:
				water[j] = minf(1.0,water[j]+dt*1.16)
			else:
				var band := clampi(roundi((here(k).x-panel_point(j).x)*3.46),-1,1)+1
				var index := j*3+band
				wiped[index] = minf(1,wiped[index]+dt*1.89)
				water[j] = 1.0+(wiped[j*3]+wiped[j*3+1]+wiped[j*3+2])/3.0
			spray[k] = j
			if water[j]>=2.0:
				swept[stage] += 1
				last_actor = k
				progress(stage*NEED+mini(swept[stage],NEED),NEED*FACADES)
				latch(k)
	if swept[stage]>=NEED:
		if cable.max()>0.13:
			rescue = true
		elif stage<FACADES-1:
			for pn in 2:
				if aboard[pn]:
					custom(pn,"ride")
			if not aboard.has(true):
				stage += 1
				cable = [0.0,0.0]
				drift = [0.0,0.0]
				wind = 0.0
				rescue = false
				latch()

func tick(dt: float):
	super.tick(dt)
	# Always return a suspended crew, even if the last panel paid out at height.
	if game.finished and cable.max()>0.01:
		for k in 2:
			cable[k] = maxf(0,cable[k]-dt*2.41)
		boom()
		for k in 2:
			if aboard[k]:
				actor(k).position = Space.point(self,gondola,at(across[k],0.12,0.079))

func refresh():
	boom()
	for id in FACADES:
		var progress_text := "%d%%"%mini(100,floori(100.0*swept[id]/PANES))
		meter[id].text = progress_text
		meter[id].position.x = -6.32
		curtain[id].position.x = base(id).x+curtain_pos[id]
	for j in marks.size():
		var v := floori(water[j]*29)+flags_leaf[j]*64
		if chalks[j]==v:
			continue
		chalks[j] = v
		var n: Node3D = marks[j]
		dried[j].visible = flags_leaf[j]!=0
		n.visible = water[j]<2
		n.scale = Vector3.ONE
		for m in n.get_children():
			var idx: int = m.get_index()
			var done := wiped[j*3+idx]
			m.visible = done<1.0
			m.scale.y = (0.77+0.29*sin(j*1.76+idx*5.81))*maxf(0.05,1.0-done)
			m.material_override = game.paint("e2ffff" if water[j]>idx*0.32+0.17 else ["87634d","916855","b39466","947061"][j%4])
		if water[j]>=2:
			products[j].material_override = game.paint("6ed3da")
	for k in 2:
		var stream = wash_jets[k]
		if not aboard[k] and spray[k]>=0:
			stream.direct(here(k)+Vector3.UP*1.2,panel_point(spray[k]),Vector3.BACK,.14,game.elapsed,water[spray[k]]<1)
		else:
			stream.hide()
		var n: Node3D = wand[k]
		n.visible = aboard[k]
		if not n.visible:
			continue
		n.get_child(1).visible = tool[k]==0
		n.get_child(2).visible = tool[k]==1
		var pt := wand_tip(k)
		var grip := here(k)+at(0,-0.16,0.94)
		n.position = (pt+grip)*0.5
		n.scale = Vector3.ONE
		if n.position.distance_to(pt)>0.01:
			n.look_at(pt+global_position)
		n.scale.z = maxf(0.01,pt.distance_to(grip)/1.44)

func tally(pn: int) -> String:
	return "%d면  %d%%   ·   %s   ·   줄 %.1f / %.1f m"%[stage+1,floori(100.0*swept[stage]/PANES),"거품" if tool[pn]==0 else "밀대",cable[0],cable[1]]

func pack_extra(f: PackedFloat32Array):
	f.append_array([int(aboard[0]),int(aboard[1]),across[0],across[1],cable[0],cable[1],target[0],target[1],wind,wind_v,int(rescue),curtain_pos[0],curtain_pos[1],curtain_pos[2]])
	for j in range(0,water.size(),2):
		var bits := 0
		for n in 2:
			var idx := j+n
			var value := 31 if flags_leaf[idx] else floori(water[idx]*30)
			if water[idx]>=1.0:
				value = 64
				for band in 3:
					value |= floori(wiped[idx*3+band]*3)<<(band*2)
			bits |= value<<(n*8)
		f.append(bits)

func restore_extra(f: PackedFloat32Array,k: int):
	stage = mini(stage,FACADES-1)
	for pn in 2:
		aboard[pn] = bool(f[k+pn])
		across[pn] = f[k+2+pn]
		cable[pn] = f[k+4+pn]
		target[pn] = clampi(int(f[k+6+pn]),-1,water.size()-1)
		spray[pn] = target[pn]
	wind = f[k+8]
	wind_v = f[k+9]
	rescue = bool(f[k+10])
	swept = [0,0,0]
	for n in FACADES:
		curtain_pos[n] = f[k+11+n]
	for j in water.size():
		var value := (int(f[k+14+j/2])>>((j%2)*8))&127
		flags_leaf[j] = int(value==31)
		water[j] = 0.0 if value==31 else float(value)/30.0
		if value>=64:
			water[j] = 1.0
			for band in 3:
				wiped[j*3+band] = float((value>>(2*band))&3)/3.0
				water[j] += wiped[j*3+band]/3.0
			if value==127:
				water[j] = 2
				swept[j/PANES] += 1

func resume():
	super.resume()
	for k in 2:
		actor(k).collision_layer = 0 if aboard[k] else 8
