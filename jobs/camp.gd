extends "res://jobs/field.gd"
## The four tie-down lengths drive both canvas shape and the physical
## acceptance test. Rain and sloped ground change the matching lengths.
var SITES := 3
const TOOLS := 3
var planted := PackedInt32Array()
var fixed := PackedInt32Array()
var tension := PackedInt32Array()
var cord_hand := [-1,-1]
var bodies := []
var feet := []
var twine := []
var knots := []
var line_labels := []
var tent_skin := []
var canvas_shape := []
var cloth_mats := []
var wet := []
var settled := PackedFloat32Array()
var last_tick := -1
var covers := []
var obstacles := []
var tags := []

func camp(i: int) -> Vector3:
	return at(-13.6 if i%2==0 else 13.6,[-34.0,-2.0,30.0][i/2])

func depot(j: int) -> Vector3:
	var id := j/TOOLS
	return at((id%2*2-1)*[4.68,9.46,12.38][j%TOOLS],51.8-id/2*3.96)

func offset(k: int) -> Vector3:
	return at(-1 if k%2==0 else 1,-1 if k<2 else 1)

func punch_spot(i: int,k: int) -> Vector3:
	return camp(i)+offset(k)*Vector3(5.11,0,4.39)

func corner(i: int,k: int) -> Vector3:
	return camp(i)+offset(k)*Vector3(2.69,0,2.26)+Vector3.UP*rise(i,k)

func rise(i: int,k: int) -> float:
	var index := i*4+k
	var side := offset(k)
	var slope := side.x*(0.29 if i%2 else -0.2)
	if alt:
		slope += side.z*0.25
	var t := tension[index]*0.24 if fixed[index] else -0.54
	return (1.24 if alt else 0.66)+t+slope

func notch(i: int,k: int) -> int:
	var slope := offset(k).x*(0.29 if i%2 else -0.2)
	return clampi(roundi(1.54-slope*3.91-(offset(k).z*0.78 if alt else 0.0)),0,3)

func stores(i: int,index: int) -> Vector3:
	return camp(i)+at((-1 if index==1 else 1)*(1.59 if alt else 2.71),6.76)

func fabric(i: int,u: float,v: float) -> Vector3:
	var a := corner(i,0).lerp(corner(i,1),u)
	var b := corner(i,2).lerp(corner(i,3),u)
	var pt := a.lerp(b,v)
	var strain := 0.0
	for k in 4:
		strain += 0.25*int(line_good(i,k))
	var gust := sin(game.elapsed*2.8+v*3.2+i*4.72)
	var curve := 1.0-pow(absf(u*2-1),1.11)
	var height := (1.11 if alt else 2.14)*curve
	var slope := (0.87-0.63*strain if alt else 0.46-0.37*strain)*sin(PI*v)
	pt.y += height-slope+0.16*gust*(1.08-strain)*sin(u*PI)
	pt.x += (0.22-0.14*strain)*gust*curve
	return pt

func line_good(i: int,k: int) -> bool:
	var p := i*4+k
	return fixed[p]!=0 and tension[p]==notch(i,k)

func shade_stock(i: int) -> Vector3:
	return camp(i)+at(0,-6.82)

func shade_ready(i: int) -> bool:
	return state[SITES*TOOLS+i]==STOWED

func setup():
	SITES = 6 if game.legacy_batch else (2 if game.light_order else 3)
	await build_land(24,58,"91be74" if not alt else "b0c98a","pier" if alt else "meadow")
	if discarded: return
	controls = "F 짐·줄   G 말뚝   Q 장력   E 높이·탑승   N 지도   R 줄 풀기"
	box(land,at(0,-0.28,0.0),Vector3(9.41,0.022,115.1),"ceab77",0.01)
	for i in SITES:
		if slice_until and await build_pause(): return
		var centre := camp(i)
		pad(centre,11.7,10.7,"b6bd77" if not alt else "c4bb80")
		pins.append([centre,"%02d"%(i+1),SEA])
		marker(centre+at(-4.7,-5.31),"%02d번"%(i+1),SEA if i%2 else RED)
		var tent := group()
		tent_skin.append(tent)
		var cas := MeshInstance3D.new()
		tent.add_child(cas)
		canvas_shape.append(cas)
		var mat: StandardMaterial3D = game.paint(PALETTE[i%6]).duplicate()
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		# Double-sided canvas needs diffuse light on the underside too.
		mat.roughness = 0.94
		cloth_mats.append(mat)
		cas.material_override = mat
		var seams := []
		for k in 4:
			for section in 6:
				seams.append(cord(tent,OAT,0.063))
		bodies.append(seams)
		for side in [-1,1]:
			post(tent,centre+at(0,2.26*side,1.5),0.072,3.06,IRON)
			orb(tent,centre+at(0,2.26*side,3.05),Vector3(0.18,0.23,0.18),GOLD)
		settled.append(0)
		for k in 4:
			var pt := punch_spot(i,k)
			var tag := group(pt)
			feet.append(tag)
			post(tag,Vector3.UP*0.036,0.46,0.07,OAT)
			var stake := group(Vector3.UP*0.23,tag)
			post(stake,Vector3.ZERO,0.104,0.56,IRON)
			post(stake,Vector3.UP*0.3,0.183,0.105,RED)
			knots.append(stake)
			twine.append(cord(self,INK,0.056))
			line_labels.append(sign_at(tag,Vector3.UP*0.92,"",INK,0.0056))
			planted.append(0)
			fixed.append(0)
			tension.append(0)
		tags.append(sign_at(land,centre+at(0,0,3.89),"",SEA,0.0072))
		for n in 2:
			var place := stores(i,n+1)
			pad(place,2.44,2.52,"9f7051" if not alt else SKY)
			sign_at(land,place+at(0,1.1,0.63),("의자" if alt else "장작")+" %d"%(n+1),INK,0.0053)
		post(land,centre+at(0,7.12,0.17),0.68,0.304,IRON)
		for k in range(10):
			var h := TAU*k/10
			orb(land,centre+at(0.7*sin(h),7.12+0.7*cos(h),0.28),Vector3(0.46,0.47,0.46),"82776a")
		for k in 3:
			post(land,centre+at(0,7.12,.353+k*.05),.09,1.025,"684330").rotation = Vector3(PI/2,k*1.07,0)
		var flame := preload("res://jobs/firelight.gd").new()
		flame.ignite(land,centre+at(0,7.12,.385),.99,1.16,i+.34)
		flame.illuminate(3.18,1.31)
		flame.hide()
		wet.append(flame)
		for k in 4:
			var tree_pos := centre+at((k-1.5)*3.4,-9.38-0.76*sin(i+k))
			if alt:
				orb(land,tree_pos,Vector3(2.86,0.9,1.64),"8e988e")
				orb(land,tree_pos+Vector3.UP*0.36,Vector3(1.91,1.11,1.77),"7ea467")
			else:
				var fir := group(tree_pos,land)
				post(fir,Vector3.UP,0.31,2.36,PLANK)
				for n in 3:
					orb(fir,Vector3.UP*(1.87+n*1.02),Vector3(3.1-n*0.63,2.74,3.1-n*0.63),["418365","4b976d","73b679"][n])
	if alt:
		for side in [-1,1]:
			box(land,at(21.8*side,0,0.02),Vector3(3.66,0.043,114.1),"53bbce")
			for w in 38:
				orb(land,at((21.7+0.65*sin(w*2.32))*side,-55+w*2.91,0.063),Vector3(0.095,0.019,1.66),"c9fbef")
	pad(at(0,47.73),28.71,13.86,"b88058")
	marker(at(0,54.38),"캠핑 창고",RED)
	for j in SITES*TOOLS:
		if slice_until and await build_pause(): return
		var tent := j%TOOLS==0
		var sz := Vector3(2.39,0.79,0.82) if tent else Vector3(0.91,0.77,0.86)
		var index := item(depot(j),sz,32.0 if tent else 10.8,"","%02d   %s"%[j/TOOLS+1,("방수포" if alt else "천막") if tent else ("의자" if alt else "장작")+str(j%TOOLS)],RACK)
		var n: Node3D = skin[index]
		if tent:
			post(n,Vector3.ZERO,0.392,2.31,PALETTE[j/TOOLS]).rotation.z = PI/2
			for k in [-1,1]:
				post(n,at(0.59*k,0),0.41,0.143,OAT).rotation.z = PI/2
		elif alt:
			for k in [-1,1]:
				for l in [-1,1]:
					box(n,at(k*0.31,l*0.31,-0.17),Vector3(0.14,0.48,0.14),PLANK)
			box(n,Vector3.ZERO,Vector3(0.98,0.214,0.91),GOLD)
			box(n,at(0,-0.4,0.34),Vector3(0.98,0.56,0.145),SEA)
		else:
			for k in 5:
				var pt := at((k%3-1)*0.271,0,-0.195 if k<3 else 0.143)
				post(n,pt,0.176,0.87,PLANK).rotation.x = PI/2
				post(n,pt+Vector3.BACK*0.438,0.146,0.02,OAT).rotation.x = PI/2
	for i in SITES:
		if slice_until and await build_pause(): return
		var j := item(shade_stock(i),Vector3(2.29,0.63,0.73),31,"","물받이" if alt else "덮개",RACK)
		var colour := SKY if alt else "47785f"
		post(skin[j],Vector3.ZERO,0.34,2.23,colour).rotation.z = PI/2
		for side in [-1,1]:
			post(skin[j],at(0.78*side,0),0.365,0.135,GOLD).rotation.z = PI/2
		var root := group(camp(i)+at(0,6.61))
		covers.append(root)
		var frame := StaticBody3D.new()
		add_child(frame)
		frame.position = camp(i)
		frame.collision_layer = 0
		obstacles.append(frame)
		for z in [-1,1]:
			game.solid(frame,at(0,z*2.26,1.42),Vector3(0.23,2.84,0.23))
		var hub := 1.57 if alt else 2.74
		for side in [-1,1]:
			for z in [-1,1]:
				post(root,at(side*(hub+0.91),z*0.87,1.17),0.072,2.33,PLANK)
			var wing := group(at(side*hub,0,2.36),root)
			wing.rotation.z = -side*0.2 if not alt else -0.21
			box(wing,Vector3.ZERO,Vector3(2.37,0.14,2.45),colour,0.066)
			for v in [-1,1]:
				box(wing,at(v*0.84,0),Vector3(0.164,0.155,2.49),OAT)
			if alt:
				post(root,at(hub+1.24,-0.64,0.42),0.37,0.82,SEA)
				post(root,at(hub+1.24,-0.64,0.84),0.349,0.031,SKY)
	if slice_until and await stage_model(Rig.CART): return
	spawn(Rig.CART,at(17.31,47))
	pair_start(at(0,54.61),2.02)
	progress(0,SITES*8)

func pitched(i: int) -> bool:
	return state[i*TOOLS]==STOWED

func drop(pn: int,j: int) -> bool:
	if j>=SITES*TOOLS:
		var idx := j-SITES*TOOLS
		var point := camp(idx)+at(0,6.78)
		if distance(goods[j].position,point)<1.66 and absf(goods[j].basis.x.x)>0.79:
			store(j)
			latch(pn)
			return true
		return false
	var i := j/TOOLS
	if j%TOOLS==0:
		var bag := goods[j]
		if distance(bag.position,camp(i))<1.98 and absf(bag.basis.x.x)>0.82 and bag.basis.y.y>0.78:
			store(j)
			latch(pn)
			return true
	elif distance(goods[j].position,stores(i,j%TOOLS))<1.52:
		pin(j,FIXED,Transform3D(Basis(Vector3.UP,0.74*(3-2*(j%TOOLS))),stores(i,j%TOOLS)+Vector3.UP*0.46))
		latch(pn)
		return true
	return super.drop(pn,j)

func hand_point(pn: int,k: int) -> Vector3:
	if cord_hand[pn]>=0:
		return here(pn)+actor(pn).basis.z*0.53+at((k*2-1)*0.17,0,0.81)
	return super.hand_point(pn,k)

func unhold(pn: int):
	cord_hand[pn] = -1
	super.unhold(pn)

func speed(pn: int) -> float:
	return 2.12 if cord_hand[pn]>=0 else super.speed(pn)

func adjust(pn: int,step: Vector3) -> Vector3:
	if cord_hand[pn]<0:
		return super.adjust(pn,step)
	var id: int = cord_hand[pn]
	var diff := corner(id/4,id%4)-here(pn)
	diff.y = 0
	return step+diff.normalized()*clampf((diff.length()-3.17)*2.42,0,3.09)

func recover(pn: int):
	if cord_hand[pn]>=0:
		cord_hand[pn] = -1
		return
	for idx in fixed.size():
		if fixed[idx] and not line_good(idx/4,idx%4) and distance(here(pn),punch_spot(idx/4,idx%4))<1.51:
			fixed[idx] = 0
			latch(pn)
			return
	super.recover(pn)

func custom(pn: int,key: String) -> bool:
	if hand[pn]>=0:
		return false
	var id: int = cord_hand[pn]
	if id>=0:
		if key=="grab":
			if distance(here(pn),punch_spot(id/4,id%4))<1.49 and planted[id]:
				fixed[id] = 1
				latch(pn)
			cord_hand[pn] = -1
			return true
		if key not in ["punch","jump"]:
			return true
	for idx in fixed.size():
		var i: int = idx/4
		var k: int = idx%4
		if distance(here(pn),punch_spot(i,k))<1.49:
			if key=="punch" and not planted[idx]:
				planted[idx] = 1
				game.punch[pn] = 0.43
				latch(pn)
				return true
			if key=="strap" and fixed[idx] and not line_good(i,k):
				tension[idx] = (tension[idx]+1)%4
				latch(pn)
				return true
		if pitched(i) and key=="grab" and not fixed[idx] and not cord_hand.has(idx) and distance(here(pn),corner(i,k))<1.38:
			cord_hand[pn] = idx
			game.pulling = [false,false]
			latch(pn)
			return true
	return false

func step(dt: float):
	var count := 0
	for j in SITES:
		for i in TOOLS:
			count += int(state[j*TOOLS+i] in [FIXED,STOWED])
		count += int(shade_ready(j))
		obstacles[j].collision_layer = 1 if pitched(j) else 0
		var ok := 0
		for k in 4:
			ok += int(line_good(j,k))
		settled[j] = minf(1.0,settled[j]+dt*2.0) if ok==4 else 0.0
		count += 3 if ok==4 and settled[j]<1.0 else ok
	progress(count,SITES*8)

func mesh_cloth(i: int):
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in 10:
		for z in 6:
			for offset_id in [0,11,1,1,11,12]:
				var v := fabric(i,(x+offset_id%11)/10.0,(z+offset_id/11)/6.0)
				surface.add_vertex(v)
	surface.generate_normals()
	surface.index()
	canvas_shape[i].mesh = surface.commit()
	for k in 4:
		for segment in 6:
			var along := float(segment)/6
			var next := float(segment+1)/6
			var a := fabric(i,along,k) if k<2 else fabric(i,k-2,along)
			var b := fabric(i,next,k) if k<2 else fabric(i,k-2,next)
			stretch(bodies[i][k*6+segment],a,b)

func refresh():
	var frame := int(game.elapsed*9)
	for i in SITES:
		tent_skin[i].visible = pitched(i)
		if pitched(i) and (last_tick!=frame or not canvas_shape[i].mesh):
			if not canvas_shape[i].mesh or settled[i]<1.0 or distance(here(game.my),camp(i))<14:
				mesh_cloth(i)
		covers[i].visible = shade_ready(i)
		obstacles[i].collision_layer = 1 if pitched(i) else 0
		wet[i].visible = shade_ready(i) and settled[i]>=1 and state[i*TOOLS+1]==FIXED and state[i*TOOLS+2]==FIXED
		if wet[i].visible:
			wet[i].flow(1.,false,game.elapsed)
		tags[i].text = "✓" if wet[i].visible else "%02d"%(i+1)
		for k in 4:
			var idx := i*4+k
			knots[idx].rotation.z = 0 if planted[idx] else 1.15
			var player := cord_hand.find(idx)
			var visible_line := fixed[idx] or player>=0
			twine[idx].visible = visible_line
			line_labels[idx].visible = pitched(i)
			var is_good := line_good(i,k)
			line_labels[idx].text = ("✓" if is_good else "●".repeat(tension[idx]+1)) if fixed[idx] else ("○" if planted[idx] else "")
			line_labels[idx].outline_modulate = Color(SEA if is_good else RED)
			if visible_line:
				var pt := punch_spot(i,k)+Vector3.UP*0.49 if player<0 else hand_point(player,0)
				stretch(twine[idx],corner(i,k),pt)
				twine[idx].material_override = game.paint(SEA if is_good else GOLD)
	last_tick = frame

func tally(pn: int) -> String:
	var count := 0
	for i in SITES:
		count += int(settled[i]>=1.0)
	var suffix := "    매듭" if cord_hand[pn]>=0 else ""
	return "천막 %d / %d     준비 %d / %d"%[count,SITES,game.work_done,8*SITES]+suffix

func pack_extra(f: PackedFloat32Array):
	f.append_array([cord_hand[0],cord_hand[1]])
	for k in fixed.size():
		f.append(planted[k]+fixed[k]*2+tension[k]*4)
	f.append_array(settled)

func restore_extra(f: PackedFloat32Array,k: int):
	for p in 2:
		cord_hand[p] = clampi(int(f[k+p]),-1,fixed.size()-1)
	for j in fixed.size():
		var v := int(f[k+2+j])
		planted[j] = v&1
		fixed[j] = (v>>1)&1
		tension[j] = (v>>2)&3
	for i in SITES:
		settled[i] = f[k+2+fixed.size()+i]
