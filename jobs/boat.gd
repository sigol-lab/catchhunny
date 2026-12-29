extends "res://jobs/field.gd"
## Dock repair, load distribution and sea trial on the same floating hulls.
## Wind, water and the two passengers all contribute to list.
var BOATS := 3
const PATCHES := 6
const GATES := 7
const CAMP := 68.0
const MAIN := 71.55
const STOP := 65.0
const LEVEL := 10.0
var holes := PackedInt32Array()
var gauge := PackedFloat32Array()
var stable := PackedFloat32Array()
var trial := PackedInt32Array()
var moored := PackedByteArray()
var deck_marks := []
var water := []
var streams := []
var teardrops := []
var meters := []
var bowls := []
var fins := []
var lanyards := []
var foam := []
var buoys := []
var pulse := [0.0,0.0]
var pumping := [-1,-1]

func port(i: int) -> Vector3:
	return at((i-(BOATS-1)*0.5)*18,CAMP)

func dock(pt: Vector3) -> int:
	return clampi(roundi(pt.x/18+(BOATS-1)*0.5),0,BOATS-1)

func leak(i: int,k: int) -> Vector3:
	return port(i)+at((1 if k%2 else -1)*1.21,(k/2-1)*1.58)

func repair_pad(i: int,k: int) -> Vector3:
	return port(i)+at((1 if k%2 else -1)*2.42,(k/2-1)*1.58)

func pump(i: int,k: int) -> Vector3:
	return port(i)+at((1 if k else -1)*2.39,3.14)

func label(k: int) -> String:
	return ["●","▲","■"][k%3]

func patch_kind(i: int,k: int) -> int:
	return (i*7+k*5+(1 if alt else 0))%3

func checkpoint(i: int,k: int) -> Vector3:
	var z: float = [41,12,-22,-54,-28,3,34][k]
	var side := (1 if (k+i)%2 else -1)
	var off := side*(4.26 if alt else 3.72)
	if k==3:
		off = (2.13 if alt else -2.16)*side
	return at(port(i).x+off,z)

func put_barrel(i: int,t: int) -> Vector3:
	return port(i)+at((t%2*2-1)*2.25,1.48 if t>=2 else -1.42)

func setup():
	BOATS = 6 if game.legacy_batch else (2 if game.light_order else 3)
	await build_land(58,82,"4baec1" if not alt else "50b7ac","pier")
	if discarded: return
	controls = "F 양수·짐   Q 패치·회전   G 부착   E 탑승   R 견인   N 지도"
	box(land,at(0,76.58,0.012),Vector3(116,0.056,10.9),"cc915f")
	for z in 13:
		game.field_art.pave(box(land,at(0,71.62+z*0.82,0.061),Vector3(115.89,0.072,0.77),"cf9669" if z%3 else "dfae7a"),game.field_art.BOARDS,"bc8260" if z%3 else "d09a67")
	for i in BOATS:
		if slice_until and await build_pause(): return
		var base := port(i)
		var tint: String = PALETTE[i]
		if slice_until and await stage_model(Rig.BOAT): return
		var r := spawn(Rig.BOAT,base)
		holes.append(0)
		gauge.append(0.94 if alt else 0.75)
		stable.append(0.0)
		trial.append(0)
		moored.append(0)
		marker(base+at(5.14,6.82),("%02d   "%(i+1))+("호수" if alt else "어항"),tint)
		for q in 2:
			var side := q*2-1
			for k in 10:
				box(land,base+at(3*side,3.36-k*0.722,0.063),Vector3(2.96,0.164,0.684),"d5a979" if k%2 else "c89060")
			for y in [-1,1]:
				post(land,base+at(4.23*side,2.96*y,0.21),0.19,0.46,IRON)
				post(land,base+at(4.23*side,2.96*y,0.45),0.23,0.091,OAT)
			var post_pos := pump(i,q)
			post(land,post_pos+Vector3.UP*0.36,0.32,0.46,RED)
			post(land,post_pos+Vector3.UP*0.64,0.36,0.16,OAT)
			sign_at(land,post_pos+Vector3.UP*1.32,"펌프",RED,0.0047)
			var handle := group(post_pos+Vector3.UP*0.746)
			bowls.append(handle)
			box(handle,Vector3.ZERO,Vector3(0.59,0.085,0.14),INK)
			box(handle,Vector3.UP*0.19,Vector3(0.094,0.36,0.096),INK)
			lanyards.append(cord(self,INK,0.071))
			fins.append(cord(self,"d4fbff",0.11))
		var wet := box(r.shell,Vector3.UP*0.79,Vector3(1.79,0.09,3.72),"6ecee2",0.04)
		water.append(wet)
		meters.append(sign_at(r,Vector3.UP*2.37,"",tint,0.0054))
		for k in PATCHES:
			var spot := leak(i,k)-base
			var blob := group(spot+Vector3.UP*0.29,r.shell)
			streams.append(blob)
			for n in 4:
				orb(blob,at(sin(n)*0.19,(n-1.5)*0.154,0.171+n*0.071),Vector3.ONE*(0.22-0.025*n),"edfcff")
			teardrops.append(sign_at(r.shell,spot+Vector3.UP*1.21,label(patch_kind(i,k)),RED,0.0054))
			deck_marks.append(box(r.shell,spot+Vector3.UP*0.39,Vector3(0.211,0.38,0.54),GOLD,0.093))
		for k in 2:
			var barrel := item(base+at(-4.02,0.3) if k==1 else put_barrel(i,k*2),Vector3(0.68,0.874,0.68),19.71,"","%02d"%(i+1),RACK)
			post(skin[barrel],Vector3.ZERO,0.36,0.87,tint)
			for n in [-1,1]:
				post(skin[barrel],Vector3.UP*0.33*n,0.376,0.111,OAT)
			post(skin[barrel],Vector3.UP*0.447,0.14,0.076,INK)
			if k==0 or alt:
				mount_item(r,barrel,k*2)
		r.height = gauge[i]
		var wake := group(at(0,2.41,0.073),r)
		foam.append(wake)
		for n in range(13):
			var t := (n/2)*0.41
			orb(wake,at((0.73+t*0.57)*(1 if n%2 else -1),t),Vector3(0.64-t*0.14,0.12,0.91),"d2fcf5")
		for j in GATES:
			var pts := checkpoint(i,j)
			var buoy := group(pts)
			var lights := []
			for k in [-1,1]:
				var stem := at(k*3.12,0,0.43)
				orb(buoy,stem,Vector3(1.07,1.21,1.09),tint)
				post(buoy,stem,0.56,0.191,OAT)
				post(buoy,stem+Vector3.UP*0.76,0.081,1.01,IRON)
				lights.append(orb(buoy,stem+Vector3.UP*1.37,Vector3.ONE*0.579,GOLD))
			buoys.append([buoy,lights,sign_at(buoy,Vector3.UP*2.6,"%02d · %d"%[i+1,j+1],tint,0.008)])
		for j in 24:
			var centre := base+at(8.64,0.2-j*5.55,0.041)
			orb(land,centre,Vector3(0.164,0.06,2.07),"a8ebdf")
			orb(land,centre+at(-8+5.55*sin(i*j+3),-2.25),Vector3(1.71,0.046,0.209),"96dee4")
	for side in [-1,1]:
		if slice_until and await build_pause(): return
		shack(at(53*side,78.54),-side*PI/2,OAT,SEA)
		for j in 17:
			var pt := at((55+sin(j)*2.33)*side,52.26-j*7.65)
			orb(land,pt,Vector3(5.76,2.71,4.71),"758e87")
			if alt:
				game.tree(pt+Vector3.UP*1.09,land)
			else:
				post(land,pt+Vector3.UP*1.75,0.22,3.57,RED)
				post(land,pt+Vector3.UP*3.58,0.29,0.29,OAT)
	pair_start(port(0)+at(0,6.37),2.42)
	progress(0,BOATS*(PATCHES+GATES+2))

func safe(pt: Vector3) -> bool:
	if pt.z>=MAIN:
		return true
	var side := absf(pt.x-port(dock(pt)).x)
	return pt.z>=STOP and side>=1.78 and side<=4.36

func adjust(pn: int,step: Vector3) -> Vector3:
	var v := super.adjust(pn,step)
	var pt := here(pn)
	if not safe(pt+v/14.0):
		var x := at(v.x/14,0)
		if not safe(pt+x):
			v.x = 0
		if not safe(pt+at(0,v.z/14.0)):
			v.z = 0
	return v

func on_dock(i: int) -> bool:
	return distance(port(i),rigs[i].position)<0.74

func can_enter(_pn: int,r: Rig) -> bool:
	var i := r.machine_id
	return not moored[i] and on_dock(i) and stable[i]>=LEVEL and absf(r.speed)<0.51

func can_exit(_pn: int,r: Rig) -> bool:
	return on_dock(r.machine_id)

func can_carry(pn: int,j: int) -> bool:
	return super.can_carry(pn,j) and not moored[j/2] and rigs[j/2].pilot<0

func slot_pose(r: Rig,idx: int,_j: int) -> Transform3D:
	return Space.pose(self,r.shell).translated_local(at((idx%2*2-1)*0.51,-1.42 if idx<2 else 1.54,1.053))

func take(pn: int,j: int):
	# The hull is a single convex solid. Move the held barrel clear of its
	# gunwale before waking it, so the solver cannot launch it out of the deck.
	if state[j]==CARGO:
		var edge := port(j/2)
		edge.x += 1.95*signf(here(pn).x-edge.x)
		edge.z += -1.42 if slot[j]<2 else 1.54
		goods[j].transform = Transform3D(Basis.IDENTITY,edge+Vector3.UP*1.01)
		goods[j].force_update_transform()
	super.take(pn,j)
	goods[j].add_collision_exception_with(rigs[j/2])

func unhold(pn: int):
	var id: int = hand[pn]
	if id>=0:
		goods[id].remove_collision_exception_with(rigs[id/2])
	super.unhold(pn)

func resume():
	super.resume()
	for id in hand:
		if id>=0:
			goods[id].add_collision_exception_with(rigs[id/2])

func loose_barrels(i: int) -> int:
	var n := 0
	for j in [i*2,i*2+1]:
		if state[j]!=CARGO:
			n += 1
	return n

func list_angle(i: int) -> float:
	var port_mass := 0.0
	var bow_mass := 0.0
	for j in [i*2,i*2+1]:
		if state[j]!=CARGO:
			continue
		port_mass += 1 if slot[j]%2==0 else -1
		bow_mass += 1 if slot[j]<2 else -1
	return 0.129*port_mass+0.083*bow_mass

func drop(pn: int,j: int) -> bool:
	var i := j/2
	var r := rigs[i]
	var rel := Space.local(self,r,goods[j].position)
	if not on_dock(i) or absf(rel.x)>2.53 or absf(rel.z)>2.78 or absf(rel.z)<0.51:
		return false
	var seat := int(rel.x>0)+2*int(rel.z>0)
	if slot[j^1]==seat and state[j^1]==CARGO:
		return false
	mount_item(r,j,seat)
	latch(pn)
	return true

func priming(pn: int) -> int:
	if game.seat[pn] or hand[pn]>=0 or not game.acting[pn]:
		return -1
	var pt := here(pn)
	var i := dock(pt)
	if distance(pt,pump(i,int(pt.x>port(i).x)))<1.28 and on_dock(i) and not moored[i]:
		return i
	return -1

func work_hole(pn: int) -> int:
	var i := dock(here(pn))
	var best := 1.21
	var loc := -1
	for k in PATCHES:
		var d := distance(repair_pad(i,k),here(pn))
		if d<best:
			loc = k
			best = d
	return loc

func custom(pn: int,key: String) -> bool:
	if hand[pn]>=0:
		return false
	var pos := here(pn)
	var i := dock(pos)
	if key=="grab" and distance(pos,pump(i,int(pos.x>port(i).x)))<1.28:
		return true
	if key=="strap":
		tool[pn] = (tool[pn]+1)%3
		latch(pn)
		return true
	if key=="punch" and on_dock(i):
		var k := work_hole(pn)
		if k<0 or moored[i]:
			return false
		if (game.sprinting[pn] or tool[pn]==patch_kind(i,k)) and gauge[i]<(0.43 if k==4 else 0.64):
			holes[i] |= 1<<k
			latch(pn)
		else:
			pulse[pn] = 0.54
		game.punch[pn] = 0.409
		return true
	return false

func hand_point(pn: int,k: int) -> Vector3:
	var i: int = pumping[pn]
	if i>=0:
		return pump(i,int(here(pn).x>port(i).x))+at(0.136*(k*2-1),0,0.93+0.191*sin(game.elapsed*11))
	return super.hand_point(pn,k)

func return_boat(i: int):
	var r := rigs[i]
	r.position = port(i)
	r.rotation.y = 0
	r.lateral = 0
	r.speed = 0
	r.wheel_input = 0
	r.brake = false
	trial[i] = 0 if not moored[i] else GATES
	r.force_update_transform()
	latch(r.pilot)

func consume(pn: int,key: String) -> bool:
	if key=="recover" and game.seat[pn]:
		return_boat(pilot_id[pn])
		return true
	return super.consume(pn,key)

func recover(pn: int):
	if hand[pn]>=0:
		return_item(hand[pn])
		return
	var i := dock(here(pn))
	if distance(port(i),here(pn))<6 and rigs[i].pilot<0:
		return_boat(i)
		for j in [i*2,i*2+1]:
			if not hand.has(j) and state[j]!=CARGO:
				return_item(j)
		return
	super.recover(pn)

func traction(r: Rig) -> float:
	if moored[r.machine_id]:
		return 0.0
	return 1.0-clampf(absf(r.tilt)*0.47,0,0.22)

func vehicle_action(r: Rig,pn: int,key: String) -> bool:
	if key=="grab" and absf(r.speed)<1.16 and trial[r.machine_id]==GATES and distance(r.position,port(r.machine_id))<4.84:
		moored[r.machine_id] = 1
		return_boat(r.machine_id)
		latch(pn)
		return true
	return false

func vehicle_tick(r: Rig,dt: float):
	var id := r.machine_id
	var out := PATCHES
	for k in PATCHES:
		out -= (holes[id]>>k)&1
	var flow := (0.011 if not alt else 0.013)*out
	for pn in 2:
		if pumping[pn]==id:
			flow -= 0.178
	gauge[id] = clampf(gauge[id]+flow*dt,0.0,1.0)
	var list := list_angle(id)
	r.height = gauge[id]
	if r.pilot<0:
		r.tilt = lerpf(r.tilt,list,dt*4.0)
		var good := out==0 and gauge[id]<0.16 and absf(list)<0.05 and loose_barrels(id)==0
		stable[id] = minf(LEVEL,stable[id]+dt) if good else 0.0
		return
	if moored[id]:
		r.speed = 0
		r.position = port(id)
		r.rotation.y = 0
		return
	var trim := 0.0
	if r.rider>=0:
		trim = game.motion[r.rider].x*0.137
	var roll := sin(game.elapsed*1.6+id*3.56)*0.065
	r.tilt = lerpf(r.tilt,clampf(list+trim+roll-r.wheel_input*r.speed*0.038,-0.41,0.41),dt*3.57)
	if r.position.z<STOP and absf(r.speed)>0.3:
		var wind := sin(game.elapsed*0.57+id*4.71)*(0.54 if alt else 0.33)
		r.move_and_collide(Vector3.RIGHT*dt*(wind+r.tilt*0.61))
	var next := trial[id]
	if next<GATES:
		var gate := checkpoint(id,next)
		var gap := r.position-gate
		if absf(gap.z)<1.38 and absf(gap.x)<2.71:
			trial[id] += 1
			latch(r.pilot)
	if r.position.z>MAIN-0.39:
		r.position.z = MAIN-0.4
		r.speed = -r.speed*0.16

func step(dt: float):
	for pn in 2:
		if not game.seat[pn] and not game.on_road(pn) and not safe(here(pn)):
			var i := dock(here(pn))
			var x := port(i).x
			var side := 1.0 if here(pn).x>=x else -1.0
			actor(pn).position = at(x+side*clampf(absf(here(pn).x-x),1.86,4.21),maxf(STOP+0.15,here(pn).z),here(pn).y)
		pumping[pn] = priming(pn)
		pulse[pn] = maxf(0.0,pulse[pn]-dt)
	for j in goods.size():
		if state[j]==LOOSE and not hand.has(j) and (not safe(goods[j].position) or distance(goods[j].position,port(j/2))>11.0):
			return_item(j)
	var done := 0
	for i in BOATS:
		for k in PATCHES:
			done += (holes[i]>>k)&1
		done += int(stable[i]>=LEVEL)+trial[i]+moored[i]
	progress(done,BOATS*(PATCHES+GATES+2))

func show_state(i: int) -> String:
	if moored[i]:
		return "✓"
	if stable[i]>=LEVEL:
		return ("부표 %d / %d"%[trial[i],GATES]) if trial[i]<GATES else "귀항"
	var list := list_angle(i)
	var note := "통" if loose_barrels(i) else "◀" if list>0.05 else "▶" if list< -0.05 else "="
	return "물 %d%%    %s    %.1f s"%[roundi(100*gauge[i]),note,stable[i]]

func refresh():
	for i in BOATS:
		var r := rigs[i]
		var crew := r.pilot>=0
		var active := not moored[i]
		var time: float = game.elapsed
		meters[i].text = "%02d    "%(i+1)+show_state(i)
		meters[i].visible = not crew
		water[i].visible = gauge[i]>0.04
		water[i].position.y = 0.56+0.37*gauge[i]
		foam[i].visible = absf(r.speed)>0.45
		foam[i].scale.z = maxf(0.11,absf(r.speed)*0.16+0.083*sin(time*9.2))
		foam[i].rotation.y = PI if r.speed<0 else 0.0
		for q in 2:
			var idx := i*2+q
			var anim := 0.0
			for pn in 2:
				if pumping[pn]==i and int(here(pn).x>port(i).x)==q:
					anim = 1.0
			bowls[idx].position.y = 0.86+0.17*anim*sin(time*11)
			fins[idx].visible = anim>0
			lanyards[idx].visible = not crew and active
			if lanyards[idx].visible:
				stretch(lanyards[idx],pump(i,q)+Vector3.UP*0.44,Space.point(self,r.shell,at(q*2-1,2.06,0.54)))
			if anim>0:
				stretch(fins[idx],pump(i,q)+Vector3.UP*0.64,port(i)+at((q*2-1)*0.75,3.01,0.17*sin(time*11)))
		for k in PATCHES:
			var id := i*PATCHES+k
			var leak_open := (holes[i]&(1<<k))==0
			var exposed := gauge[i]<(0.43 if k==4 else 0.64)
			deck_marks[id].visible = not leak_open
			streams[id].visible = leak_open
			teardrops[id].visible = leak_open and exposed
			streams[id].position.y = 0.337+0.136*sin(time*6.37+k)
			streams[id].scale = Vector3.ONE*(1.02 if exposed else 0.53)
		for j in GATES:
			var key := i*GATES+j
			var node: Node3D = buoys[key][0]
			node.visible = crew and active and trial[i]<=j
			if not node.visible:
				continue
			var now := trial[i]==j
			node.position.y = 0.17*sin(time*2.51+i+j)
			buoys[key][2].visible = now
			buoys[key][2].visibility_range_end = 64
			for lamp in buoys[key][1]:
				lamp.material_override = game.paint(GOLD if now else IRON)
				lamp.scale = Vector3.ONE*(1.56+0.19*sin(time*5) if now else 0.78)

func tally(pn: int) -> String:
	var i: int = pilot_id[pn] if game.seat[pn] else dock(here(pn))
	var ext := ""
	if not game.seat[pn]:
		ext = ("   ×  " if pulse[pn]>0 else "    ")+label(tool[pn])
	else:
		var target := port(i) if trial[i]==GATES else checkpoint(i,trial[i])
		var rel := Space.local(self,rigs[i],target)
		ext = "    %s%s %dm"%["←" if rel.x< -1.32 else "→" if rel.x>1.32 else "","↑" if rel.z<0 else "↓",roundi(rel.length())]
	return "귀항 %d/%d    %02d  "%[moored.count(1),BOATS,i+1]+show_state(i)+ext

func keys(pn: int) -> String:
	if vehicle(pn):
		return "WASD 조타   동승자 A·D 균형   Space 감속   F 계류   E 하차   R 견인"
	return super.keys(pn)

func pack_extra(f: PackedFloat32Array):
	for i in BOATS:
		f.append_array([holes[i],stable[i],trial[i],gauge[i],moored[i]])
	f.append_array([pumping[0],pumping[1],pulse[0],pulse[1]])

func restore_extra(f: PackedFloat32Array,k: int):
	for i in BOATS:
		holes[i] = int(f[k])&63
		stable[i] = clampf(f[k+1],0,LEVEL)
		trial[i] = clampi(int(f[k+2]),0,GATES)
		gauge[i] = clampf(f[k+3],0,1)
		moored[i] = int(f[k+4])&1
		k += 5
	for pn in 2:
		pumping[pn] = clampi(int(f[k+pn]),-1,BOATS-1)
		pulse[pn] = f[k+pn+2]
