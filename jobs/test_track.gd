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
	item(at(-5.6,2),Vector3(0.78,0.75,0.66),9,RED,"",RACK)
	item(at(-7.21,-0.3),Vector3(1.75,0.83,0.86),32,SEA,"",RACK)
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

func vehicle_tick(r: Rig,_dt: float):
	if r.kind==Rig.TOW and r.snare>=0 and state[r.snare]==HOOK:
		var j := r.snare
		goods[j].transform = r.transform.translated_local(at(0,minf(2.4,0.76+r.reach),goods[j].position.y))
		r.tow_pos = goods[j].position
		if not r.operating and r.reach<0.6:
			mount_item(r,j,0)
