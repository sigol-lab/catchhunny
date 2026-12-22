extends "res://jobs/field.gd"
## The vehicles here share the exact same rigs with the contracts.
func setup():
	build_land(25,31,"d8b88c","town")
	controls = "F 잡기·밀기   E 타기·들기   Q 장치   G 보조   H 교대   N 지도"
	for k in [-1,1]:
		box(land,at(0,11.9*k,0.004),Vector3(43,0.013,11.4),"b5aa8d",0)
		for j in 6:
			var id := 6 if k>0 else 0
			id += j
			var pos := at((j-2.5)*6.93,k*12.83)
			pad(pos,5.4,8.5,"c5aa81" if j%2 else "ceb38a")
			var r := spawn(id,pos,0.0 if k>0 else PI)
			pins.append([pos,r.NAMES[id],r.tone])
			if id==Rig.TRACTOR:
				r.trail.position = r.trailer_center()
				r.trail.rotation.y = r.rotation.y
		for j in range(-10,11):
			box(land,at(j*2.16,k*6.3,0.022),Vector3(1.43,0.039,0.15),OAT)
		for j in 3:
			var pt := at(k*18,(j-1)*4.5)
			post(land,pt+Vector3.UP*0.26,0.29,0.51,RED)
			post(land,pt+Vector3.UP*0.35,0.303,0.14,OAT)
		for j in range(-2,3):
			var pos := at(5.6*j,24.27*k)
			box(land,pos+Vector3.UP*0.012,Vector3(4.22,0.03,0.29),GOLD if j%2 else OAT)
	var pl := item(at(3.465,-6.72),Vector3(1.64,0.48,1.48),48,"","",RACK)
	for k in range(-2,3):
		box(skin[pl],at(k*0.335,0,0.162),Vector3(0.286,0.119,1.48),PLANK)
		if k%2==0:
			box(skin[pl],at(k*0.335,0,-0.053),Vector3(0.159,0.28,1.47),PLANK)
	box(skin[pl],at(0,0,0.489),Vector3(1.46,0.57,1.22),GOLD)
	item(at(10,-8.22),Vector3(0.94,0.791,0.78),27,IRON,"",RACK)
	item(rigs[Rig.TOW].to_global(at(0,4.46)),Vector3(0.78,0.75,0.66),9,RED,"",RACK)
	var hook: Vector3 = rigs[Rig.CRANE].bucket.global_position
	item(at(hook.x,hook.z),Vector3(1.75,0.83,0.86),32,SEA,"",RACK)
	item(at(-9.1,2),Vector3(0.71,0.56,0.69),5,GOLD,"",RACK)
	pair_start(at(0,3.12),1.05)
	marker(at(-13,-2),"시험 주행",SEA)
	marker(at(13,-2),"자유 적재",RED)
	pad(at(0,0),6,4,"d5a876")
	var heart := group(at(0,0,0.062))
	for k in [-1,1]:
		box(heart,at(0.44*k,0),Vector3(1.41,0.061,2.28),RED,0.03).rotation.y = 0.77*k
		orb(heart,at(k*0.66,-0.47),Vector3(1.41,0.099,1.41),RED)

func tally(pn: int) -> String:
	if not vehicle(pn):
		return "12대  ·  자유 주행"
	return "%d km/h"%roundi(absf(vehicle(pn).speed)*3.6)

func vehicle_action(r: Rig,_pn: int,key: String) -> bool:
	if r.snare<0 or r.kind not in [Rig.TOW,Rig.CRANE]:
		return false
	# Holding the mouse again is a height / winch control, never a drop.
	if key=="grab":
		return true
	if key=="punch" and r.operating:
		var j := r.snare
		if r.kind==Rig.TOW:
			if state[j]==CARGO:
				mount_item(r,j,0,true)
				r.reach = 0.14
			elif r.reach>=2.22:
				spill(r)
			return true
		spill(r)
		return true
	return key=="strap" and r.kind==Rig.TOW and state[r.snare]==HOOK and r.reach>0.59

func vehicle_tick(r: Rig,_dt: float):
	if r.snare<0:
		return
	var j := r.snare
	if r.kind==Rig.CRANE:
		# The steel block must stay above the floor as the hook descends.
		r.height = maxf(r.height,dims[j].y+0.29)
		r.bucket.position.y = r.height
	elif r.kind==Rig.TOW:
		if state[j]==HOOK:
			if not r.operating:
				if r.reach<0.6:
					mount_item(r,j,0)
				else:
					spill(r)
					return
			else:
				var floor_h: float = dims[j].y*0.5+0.033
				var angle := r.tilt*smoothstep(0.5,2.75,r.reach)
				var z := 1.10+minf(r.reach,3.3)*0.97+maxf(0,r.reach-3.3)
				var h := floor_h+0.8*(1.0-smoothstep(1.49,4.34,z))
				goods[j].transform = r.transform.translated_local(at(sin(angle)*r.reach,z,h))
		r.tow_pos = goods[j].position-r.basis.z*dims[j].z*0.415

func keys(pn: int) -> String:
	var r := vehicle(pn)
	if r and r.operating:
		if r.kind==Rig.CRANE:
			return "A·D 회전    W·S 길이    좌클릭+W·S 높이    "+("좌클릭 걸기    G 자석" if r.snare<0 else "G 놓기")+"    Q 주행    E 하차"
		if r.kind==Rig.TOW:
			if r.snare<0:
				return "W·S 길이    A·D 방향    좌클릭 고리    G 풀기    Q 주행    E 하차"
			if state[r.snare]==CARGO:
				return "G 데크 풀기    Q 주행    E 하차"
			return "좌클릭 꾹 감기    S 늘리기    G 해제    Q 데크 고정    E 하차"
	return super.keys(pn)
