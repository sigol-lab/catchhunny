extends "res://jobs/field.gd"
## A 2x2-metre footprint must physically connect entrance and exit.
## 0 road, 1 snow, 2 ice, 3 fresh snow over a frozen layer.
const W := 8
var LENGTH := 144
var STOPS := 24
const BATCH := 8
var ROAD := W*LENGTH
const LOAD := 52
const SHOVEL := 2
var layer := PackedByteArray()
var rendered := PackedByteArray()
var deposit := PackedInt32Array()
var driver: Rig
var shovels := []
var fills := []
var cuffs := []
var mounds := []
var labels := []
var slabs: MultiMesh
var frost: MultiMesh
var ice: MultiMesh
var scoop: Node3D
var beacon: Label3D
var cached_path := -1
var changed := true
var shovel_time := [0.0,0.0]
var throw_from := [Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var throw_to := [Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var throws := []
var cast_time := [0.0,0.0,0.0]
var held := 0
var scraped := 0
var grip := 0.0

func point(id: int) -> Vector3:
	if id<ROAD:
		return at((id%W)-3.5,71.5-id/W)
	var i := id-ROAD
	var stop := i/BATCH
	var side := stop%2*2-1
	var z := 66-(stop/2)*12
	return at(side*(11.42+(i%2)*1.07),z+((i%BATCH)/2-1.5)*1.19,(0.33 if i%2 else 0.13) if not alt else 0.34)

func pile(j: int) -> Vector3:
	return at((j%2*2-1)*6.66,66-j/2*12)

func stand(j: int) -> Vector3:
	var pt := pile(j)
	return at(signf(pt.x)*11.9,pt.z)

func porch(j: int) -> int:
	var clear := 0
	for i in BATCH:
		clear += int(layer[ROAD+j*BATCH+i]==0)
	return clear

func setup():
	if game.light_order:
		LENGTH = 72
		STOPS = 12
		ROAD = W*LENGTH
	await build_land(22,82,"c0d4df","snow")
	if discarded: return
	controls = "F 삽질   G 얼음   Q 비우기   E 탑승   R 온수   N 지도"
	pad(Vector3.ZERO,8.25,149,"596b7d")
	for j in 18:
		box(land,at(0,j*8-67.5,0.039),Vector3(0.074,0.011,3.74),GOLD)
	for k in [-1,1]:
		marker(at(4.37,73.36*k),"산장 입구" if k>0 else "마을 출구",RED if k>0 else SEA)
	for j in STOPS:
		if slice_until and await build_pause(): return
		var origin := stand(j)
		var side := signf(origin.x)
		var pad_pos := pile(j)
		var col: String = PALETTE[(j*5)%6]
		pad(pad_pos,3.71,4.73,"7794a4",GOLD)
		var heap := group(pad_pos)
		mounds.append(heap)
		deposit.append(0)
		for i in 3:
			orb(heap,at(sin(i*2.7)*0.57,(i-1)*0.73,0.13),Vector3(2.23,1.42+i*0.35,2.09),"ffffff")
		sign_at(land,pad_pos+at(1.17*side,-1.89,0.72),"눈더미",IRON,0.005)
		post(land,pad_pos+at(-side*1.45,1.94,0.59),0.31,1.08,RED)
		post(land,pad_pos+at(-side*1.45,1.94,1.15),0.335,0.18,INK)
		sign_at(land,pad_pos+at(-side*1.45,1.94,1.56),"온수",RED,0.0047)
		pins.append([origin,"%02d"%(j+1),col])
		var station := group(origin,land)
		if alt:
			for k in [-1,1]:
				for l in [-1,1]:
					post(station,at(k*0.66,l*1.93,0.18),0.081,0.37,IRON)
				post(station,at(1.37*side,k*2.37,1.46),0.094,2.93,col)
			box(station,at(0,0,0.34),Vector3(2.14,0.114,4.73),PLANK,0.05)
			box(station,at(1.12*side,0,0.69),Vector3(0.21,0.91,4.63),col,0.071)
			box(station,at(1.77*side,0,2.94),Vector3(1.65,0.19,5.62),col)
			box(station,at(1.77*side,0,3.07),Vector3(1.63,0.15,5.63),"effcff")
			post(station,at(side*1.37,2.37,2.29),0.52,0.14,SEA).rotation.z = PI/2
			sign_at(station,at(side*1.2,2.37,2.31),"BUS",SEA,0.0078)
			for k in [-1,1]:
				var fir := group(origin+at(side*5.64,k*2.2),land)
				game.tree(Vector3.ZERO,fir,"winter")
		else:
			shack(origin+at(side*4.16,0),-side*PI/2,"fbdca5",col)
			block(origin+at(side*4.25,0,1.31),Vector3(4.84,2.61,4.83),PLANK)
			box(station,at(0,0,0.06),Vector3(2.34,0.14,4.85),PLANK)
			box(station,at(side*0.57,0,0.25),Vector3(1.21,0.19,4.83),col)
			for k in [-1,1]:
				box(station,at(0,2.47*k,0.69),Vector3(2.41,0.173,0.143),OAT)
				post(station,at(-0.94*side,2.47*k,0.43),0.086,0.83,PLANK)
		var tag := sign_at(self,origin+at(side*0.28,-2.97,1.42),"",col,0.0061)
		labels.append(tag)
		var shoulder := group(origin+at(side*0.41,4.19),land)
		orb(shoulder,Vector3.UP*0.47,Vector3(1.26,1.29,1.26),"f6fcff")
		orb(shoulder,Vector3.UP*1.23,Vector3(0.92,0.91,0.92),"ffffff")
		post(shoulder,Vector3.UP*1.64,0.38,0.31,col)
		post(shoulder,Vector3.UP*1.77,0.41,0.068,OAT)
		for k in [-1,1]:
			orb(shoulder,at(k*0.16,0.407,1.31),Vector3.ONE*0.095,INK)
		orb(shoulder,at(0,0.45,1.19),Vector3(0.129,0.13,0.38),"fa9154")
	for i in ROAD+STOPS*BATCH:
		var strip := i/W if i<ROAD else (i-ROAD)/BATCH
		var glazed := strip%12 in ([4,5,6] if alt else [5,6]) if i<ROAD else (i*3+strip)%7<(3 if alt else 2)
		layer.append(3 if glazed else 1)
		rendered.append(255)
	slabs = instances(Scenery.patch(Vector3(1.037,0.33,1.047),Scenery.DRIFT,"bfd7df"),layer.size())
	frost = instances(Scenery.patch(Vector3(1.09,0.53,1.107),Scenery.DRIFT,"a5cde2"),layer.size())
	ice = instances(Scenery.patch(Vector3(0.994,0.092,1.004),Scenery.ICE,"68c1de"),layer.size())
	if slice_until and await stage_model(Rig.TRACTOR): return
	driver = spawn(Rig.TRACTOR,at(0,76.88))
	driver.attached = false
	driver.trail.hide()
	driver.update_gear()
	scoop = group(Vector3.FORWARD*0.42,driver.blade)
	for k in 4:
		orb(scoop,at((k-1.5)*0.74,0,-0.115),Vector3(1.07,1.29,1.03),"ffffff")
	beacon = sign_at(driver,at(0,-2.63,1.34),"",IRON,0.0052)
	for pn in 2:
		if slice_until and await build_pause(): return
		var spade := group()
		shovels.append(spade)
		box(spade,at(0,0,0.58),Vector3(0.064,1.08,0.063),PLANK)
		box(spade,at(0,0.21,0.064),Vector3(0.61,0.092,0.51),SKY if pn else GOLD)
		box(spade,at(0,0,1.14),Vector3(0.34,0.094,0.081),IRON)
		fills.append(orb(spade,at(0,0.22,0.19),Vector3(0.68,0.43,0.56),"ffffff"))
		cuffs.append(sign_at(spade,at(0,0.14,1.39),"",INK,0.0044))
	pair_start(at(0,78.27),2.53)
	for k in 3:
		throws.append(orb(self,Vector3.ZERO,Vector3.ONE*0.56,"f9ffff"))
	progress(0,STOPS+2)

func nearest_pile(pt: Vector3) -> int:
	return clampi(roundi((66-pt.z)/12),0,STOPS/2-1)*2+int(pt.x>=0)

func ground_tile(pt: Vector3) -> int:
	var x := floori(pt.x+4)
	var z := floori(72-pt.z)
	return z*W+x if x>=0 and x<W and z>=0 and z<LENGTH else -1

func cast(pn: int,src: Vector3,target: Vector3):
	throw_from[pn] = src
	throw_to[pn] = target
	cast_time[pn] = 0.54

func vehicle_action(r: Rig,pn: int,key: String) -> bool:
	if key=="punch":
		r.tilt = -0.31 if r.tilt>0 else 0.31
		latch(pn)
		return true
	if key!="grab":
		return false
	var blade := Space.point(self,r,at(0,-2.22))
	var index := nearest_pile(blade)
	if r.tilt!=0 and absf(blade.x)<3:
		index = index/2*2+int(r.tilt<0)
	if distance(blade,pile(index))<9.16 and held>0:
		deposit[index] += held
		held = 0
		cast(2,blade+Vector3.UP*0.52,pile(index))
		latch(pn)
	return true

func traction(r: Rig) -> float:
	var tile := ground_tile(r.position)
	var base := 0.58 if tile>=0 and layer[tile]!=0 else 1.0
	if r.blade_down:
		return minf(0.67,base)*(1.0-0.57*held/LOAD)
	return base

func vehicle_tick(r: Rig,dt: float):
	grip = maxf(0.0,grip-dt)
	if not r.blade_down or r.speed<0.063 or held>=LOAD:
		return
	var tip := Space.point(self,r,at(0,-2.26))
	for k in range(-3,4):
		if held>=LOAD:
			break
		var slide := Vector3.RIGHT.rotated(Vector3.UP,r.tilt)*k*0.49
		var tile := ground_tile(tip+r.basis*slide)
		if tile>=0 and layer[tile]&1:
			layer[tile] -= 1
			held += 1
			changed = true
			grip = 0.29

func target(pn: int) -> int:
	var pick := -1
	var best := 1.35
	var pt := here(pn)
	var eye := pt+actor(pn).basis.z*0.17
	if absf(pt.x)>8:
		var start := ROAD+nearest_pile(pt)*BATCH
		for j in range(start,start+BATCH):
			var d := distance(point(j),eye)
			if layer[j]!=0 and d<best:
				pick = j
				best = d
	else:
		for k in range(-2,3):
			for l in range(-2,3):
				var j := ground_tile(eye+at(k,l))
				if j<0 or layer[j]==0:
					continue
				var d := distance(point(j),eye)
				if d<best:
					pick = j
					best = d
	return pick

func speed(pn: int) -> float:
	var tile := ground_tile(here(pn))
	var deep := tile>=0 and (layer[tile]&1)!=0
	return (2.71 if deep else 2.85 if tool[pn] else super.speed(pn))

func adjust(pn: int,step: Vector3) -> Vector3:
	var j := ground_tile(here(pn))
	if j>=0 and layer[j]==2:
		var vel := actor(pn).velocity
		vel.y = 0
		return step.lerp(vel.limit_length(5.3),0.86 if step.length()<0.15 else 0.934)
	return super.adjust(pn,step)

func hand_point(pn: int,k: int) -> Vector3:
	return here(pn)+actor(pn).basis*at(0.26,0.53,0.99-k*0.29)

func recover(pn: int):
	var pt := here(pn)
	var i := nearest_pile(pt)
	var tap := pile(i)+at(-signf(pt.x)*1.45,1.94)
	if distance(pt,tap)<1.89:
		# Warm water thaws one ice bank. Nothing disappears from the shovel.
		deposit[i] = 0
		for j in range(ROAD+i*BATCH,ROAD+(i+1)*BATCH):
			if layer[j]>1:
				layer[j] = 1
		for j in range((i/2)*12*W,(i/2+1)*12*W):
			if layer[j]>1 and signf(point(j).x)==signf(pt.x):
				layer[j] = 1
		changed = true
		latch(pn)
	else:
		super.recover(pn)

func custom(pn: int,key: String) -> bool:
	if key=="strap" and tool[pn]:
		var j := nearest_pile(here(pn))
		if distance(here(pn),pile(j))<1.98:
			deposit[j] += tool[pn]
			tool[pn] = 0
			cast(pn,here(pn)+Vector3.UP*0.73,pile(j))
			latch(pn)
		return true
	if key not in ["grab","punch"]:
		return false
	var tile := target(pn)
	if tile<0:
		return key=="grab"
	if shovel_time[pn]>0.05:
		return true
	if key=="punch" and layer[tile]==2:
		layer[tile] = 1
		shovel_time[pn] = 0.45
		game.punch[pn] = 0.42
	elif key=="grab" and layer[tile]&1 and tool[pn]<SHOVEL:
		layer[tile] -= 1
		tool[pn] += 1
		shovel_time[pn] = 0.53
	else:
		return true
	latch(pn)
	changed = true
	return true

func open_square(i: int) -> bool:
	return layer[i]==0 and layer[i+1]==0 and layer[i+W]==0 and layer[i+W+1]==0

func path_length() -> int:
	# Connectivity of overlapping swept footprints, not a cleared percentage.
	var queue := PackedInt32Array()
	var seen := PackedByteArray()
	seen.resize(ROAD)
	for x in W-1:
		if open_square(x):
			queue.append(x)
			seen[x] = 1
	var cursor := 0
	var far := 0
	while cursor<queue.size():
		var t := queue[cursor]
		cursor += 1
		far = maxi(far,t/W+2)
		if far==LENGTH:
			break
		for n in [t-1,t+1,t-W,t+W]:
			if n<0 or n>=ROAD-W or n%W==W-1 or seen[n]:
				continue
			if open_square(n):
				seen[n] = 1
				queue.append(n)
	return far

func step(dt: float):
	for pn in 2:
		shovel_time[pn] = maxf(0,shovel_time[pn]-dt)
	for k in 3:
		cast_time[k] = maxf(0,cast_time[k]-dt)
	if changed:
		changed = false
		cached_path = path_length()
		scraped = 0
		for j in STOPS:
			scraped += int(porch(j)==BATCH)
	var dumped: bool = tool[0]+tool[1]+held==0
	progress(scraped+int(cached_path==LENGTH)+int(dumped and scraped==STOPS and cached_path==LENGTH),STOPS+2)

func refresh():
	var gone := Transform3D(Basis.IDENTITY,Vector3.DOWN*12)
	for i in layer.size():
		if rendered[i]==layer[i]:
			continue
		var pt := point(i)
		rendered[i] = layer[i]
		slabs.set_instance_transform(i,Transform3D(Basis.IDENTITY,pt+Vector3.UP*0.151) if layer[i]==1 else gone)
		frost.set_instance_transform(i,Transform3D(Basis.IDENTITY,pt+Vector3.UP*0.251) if layer[i]==3 else gone)
		ice.set_instance_transform(i,Transform3D(Basis.IDENTITY,pt+Vector3.UP*0.076) if layer[i]==2 else gone)
	for j in STOPS:
		mounds[j].visible = deposit[j]>0
		mounds[j].scale = Vector3.ONE*minf(1.26,0.22+sqrt(float(deposit[j]))*0.13)
		var done := porch(j)
		labels[j].text = ("%02d   "%(j+1))+("✓" if done==8 else str(done)+"/8")
	for pn in 2:
		var node: Node3D = shovels[pn]
		node.visible = not game.seat[pn] and not game.on_road(pn)
		node.transform = actor(pn).transform.translated_local(at(0.24,0.7,0.147))
		node.rotate_object_local(Vector3.RIGHT,-0.34-0.61*sin(shovel_time[pn]*5.86))
		fills[pn].visible = tool[pn]>0
		cuffs[pn].text = "●".repeat(tool[pn])
	for k in 3:
		throws[k].visible = cast_time[k]>0
		if cast_time[k]>0:
			var t: float = 1-cast_time[k]/0.54
			throws[k].position = throw_from[k].lerp(throw_to[k],t)+Vector3.UP*2.37*sin(t*PI)
	beacon.text = ("%d / %d"%[held,LOAD]) if held>0 or driver.blade_down else ""
	beacon.outline_modulate = Color(RED if held==LOAD else IRON)
	scoop.visible = held>0
	scoop.scale.y = clampf(0.32+held/52.0,0.18,1.3)

func tally(_pn: int) -> String:
	return "통로 %d / %d m     %s %d / %d"%[maxi(0,cached_path),LENGTH,"벤치" if alt else "계단",scraped,STOPS]

func keys(pn: int) -> String:
	if vehicle(pn):
		return "Q 제설날   G 방향   F 눈 날리기   E 하차   R 복구   N 지도"
	return super.keys(pn)

func pack_extra(f: PackedFloat32Array):
	write_pairs(f,layer)
	for d in deposit:
		f.append(d)
	f.append_array([held,cached_path,scraped,shovel_time[0],shovel_time[1]])
	for k in 3:
		f.append_array([cast_time[k],nearest_pile(throw_to[k])])

func restore_extra(f: PackedFloat32Array,k: int):
	k = read_pairs(f,k,layer)
	for i in STOPS:
		deposit[i] = maxi(0,int(f[k+i]))
	k += STOPS
	held = clampi(int(f[k]),0,LOAD)
	cached_path = int(f[k+1])
	scraped = int(f[k+2])
	shovel_time = [f[k+3],f[k+4]]
	for j in 3:
		var secs := f[k+5+j*2]
		if secs>cast_time[j]:
			throw_from[j] = Space.point(self,driver.blade) if j==2 else here(j)+Vector3.UP*0.73
			throw_to[j] = pile(clampi(int(f[k+6+j*2]),0,STOPS-1))
		cast_time[j] = secs
	changed = true
