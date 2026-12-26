extends "res://jobs/field.gd"
## Clippings are counted per square metre under the spinning deck.
## Stones, toys and wind-blown leaf piles remain independent world objects.
const W := 12
const LENGTH := 108
const SIDE := 14
const CUT := 1167 # ceil(12 * 108 * .90)
const BAG := 236
var cells := PackedByteArray()
var blades: MultiMesh
var sprouts: MultiMesh
var rendered := PackedByteArray()
var waste := PackedVector3Array()
var drift := PackedVector3Array()
var crowns := []
var sacks := []
var wand := []
var wind := []
var level: Label3D
var mower: Rig
var mown := 0
var clippings := 0
var fallen := 0
var spin := 0.0
var gust := 0.0

func plot(index: int) -> Vector3:
	return at(index%W-5.5,53.5-index/W)

func debris(j: int) -> Vector3:
	return at(float(j*5%12)-5.5,48.75-j*7.5)

func pile(j: int) -> Vector3:
	return at((2*(j%2)-1)*(9.31+0.47*sin(j)),46.84-j*7.31)

func compost(j: int) -> Vector3:
	return at((j%2*2-1)*16.11,45.15-j/2*15.1)

func deposit_pad(j: int) -> Vector3:
	return at(-17.4 if j%2==0 else 17.4,29 if j<7 else -29)

func bin_label(j: int) -> String:
	if alt:
		return "가지" if j%2==0 else "사과 상자"
	return "조약돌" if j%2==0 else "장난감"

func tip(j: int,k: int) -> Vector3:
	return Space.point(self,goods[j],at((k*2-1)*0.83,0))

func setup():
	await build_land(24,68,"cbb66e" if alt else "98c975","meadow" if alt else "town")
	if discarded: return
	controls = "F 잡기·송풍   Q 갈퀴·회전   G 자르기   E 탑승   R 복구   N 지도"
	pad(Vector3.ZERO,12.32,108.58,"88b951" if alt else "80bd63")
	for side in [-1,1]:
		if slice_until and await build_pause(): return
		box(land,at(12.67*side,0,0.009),Vector3(3.85,0.031,114),"c99466" if alt else "debc83")
		for i in 4:
			var x: float = 3.96*side
			var z := (1 if i<2 else -1)*(57.52 if i%2==0 else 59.5)
			box(land,at(x,z,0.031),Vector3(6.56,0.051,1.95),SEA if i%2==0 else "6eb177")
		sign_at(land,at(0,58*side,0.59),"풀통",SEA,0.007)
		pins.append([at(0,58*side),"풀",SEA])
		for z in [-29,29]:
			var j := int(side>0)+8*int(z<0)
			var pos := deposit_pad(j)
			pad(pos,3.88,4.11,"947866")
			marker(pos+at(1.61*side,-1.47),bin_label(j),RED if j%2 else SKY)
			for a in [-1,1]:
				for b in [-1,1]:
					post(land,pos+at(1.77*a,1.82*b,0.31),0.13,0.63,PLANK)
		for i in range(11):
			var pos := at(side*20.69,i*11-55)
			if alt:
				var tree := group(pos,land)
				game.tree(Vector3.ZERO,tree)
				for n in 9:
					var t := n*2.57
					orb(tree,at(sin(t)*1.31,cos(t)*1.32,3.34+cos(n)),Vector3.ONE*0.41,RED if n%3 else GOLD)
				for n in 14:
					var t := n*0.81
					orb(land,pos+at(sin(t)*1.92,cos(t)*1.92,0.04),Vector3(0.25,0.08,0.53),RED if n%3 else GOLD).rotation.y = t
			else:
				var bed := group(pos,land)
				post(bed,Vector3.UP*0.21,1.83,0.42,PLANK)
				post(bed,Vector3.UP*0.37,1.71,0.22,"71544a")
				for n in 19:
					var t := n*3.71
					var p := at(sin(t)*(0.4+n*0.071),cos(t)*(0.4+n*0.071),0.62)
					orb(bed,p,Vector3(0.53,0.42,0.51),"539d5f")
					orb(bed,p+Vector3.UP*0.23,Vector3.ONE*0.35,PALETTE[(i+n)%6])
				game.solid(ground,pos+Vector3.UP*0.29,Vector3(3.19,0.62,3.19))
	for j in SIDE:
		if slice_until and await build_pause(): return
		var tough := j%2==0
		var size := Vector3(1.91,0.46,0.54) if tough and alt else Vector3(0.85,0.72,0.82)
		var id := item(debris(j),size,21.1 if tough else 9.3,"",bin_label(j),RACK)
		var n: Node3D = skin[id]
		if tough:
			if alt:
				post(n,Vector3.ZERO,0.19,1.91,PLANK).rotation.z = PI/2
				post(n,at(0.13,-0.16,0.15),0.112,0.62,"965c40").rotation.x = -0.54
				for k in [-1,1]:
					post(n,at(k*0.72,0),0.219,0.071,GOLD).rotation.z = PI/2
			else:
				orb(n,Vector3.ZERO,Vector3(0.89,0.73,0.87),"82929e")
				orb(n,at(0.17,-0.23,0.11),Vector3.ONE*0.51,"a5acb4")
		elif alt:
			box(n,Vector3.ZERO,Vector3(0.87,0.68,0.81),PLANK)
			for k in [-1,1]:
				for q in [-1,1]:
					orb(n,at(k*0.194,q*0.214,0.369),Vector3.ONE*0.364,RED)
		else:
			box(n,Vector3.ZERO,Vector3(0.82,0.42,0.74),GOLD,0.128)
			box(n,Vector3.UP*0.224,Vector3(0.52,0.37,0.59),RED,0.124)
			for k in [-1,1]:
				for q in [-1,1]:
					post(n,at(k*0.26,q*0.36,-0.184),0.174,0.13,INK).rotation.x = PI/2
		var clump := group(pile(j))
		crowns.append(clump)
		waste.append(clump.position)
		drift.append(Vector3.ZERO)
		for k in 11:
			var t := k*2.61
			var leaf := orb(clump,at(sin(t)*0.048*k,cos(t)*0.051*k,0.36-k*0.024),Vector3(0.43,0.146,0.69),["cb5c31","eca54a","fff197","9a5929"][k%4])
			leaf.rotation = Vector3(sin(t)*0.31,t,cos(t)*0.32)
	for k in 14:
		if slice_until and await build_pause(): return
		var pos := compost(k)
		pad(pos,2.37,2.29,"528957",OAT)
		var bag := group(pos,land)
		post(bag,Vector3.UP*0.39,0.661,0.77,"bba567")
		post(bag,Vector3.UP*0.81,0.736,0.16,OAT)
		post(bag,Vector3.UP*0.92,0.597,0.086,"654039")
		sacks.append(orb(self,pos+Vector3.UP*0.97,Vector3(1.37,0.94,1.39),"c38f34"))
		sign_at(bag,Vector3.UP*1.38,"낙엽",SEA,0.0048)
	cells.resize(W*LENGTH)
	rendered.resize(W*LENGTH)
	rendered.fill(255)
	blades = instances(game.rounded(Vector3(1.011,0.306,1.012),0.128),"91a843" if alt else "54a44d",W*LENGTH)
	sprouts = instances(game.rounded(Vector3(0.076,0.415,0.109),0.036),"bacc4f" if alt else "7dc655",W*LENGTH*8)
	if slice_until and await stage_model(Rig.MOWER): return
	mower = spawn(Rig.MOWER,at(-5,58.12))
	level = sign_at(mower,at(0,1,1.65),"",INK,0.0056)
	pair_start(at(-4.55,61.7),1.61)
	for pn in 2:
		if slice_until and await build_pause(): return
		var handle := group()
		wand.append(handle)
		box(handle,at(0,0.23,0.04),Vector3(0.27,0.28,0.74),GOLD,0.062)
		post(handle,at(0,0.91,-0.09),0.119,0.92,IRON).rotation.x = PI/2
		box(handle,at(0,1.39,-0.09),Vector3(0.43,0.16,0.23),INK)
		var air := group(at(0,1.74,-0.16),handle)
		wind.append(air)
		for k in range(-2,3):
			box(air,at(k*0.168,k*0.16),Vector3(0.037,0.032,1.06),OAT,0.01)
	progress(0,CUT+SIDE*2+1)

func can_carry(pn: int,j: int) -> bool:
	return super.can_carry(pn,j) and (not alt or j%2==1 or amount[j]>=3)

func drop(pn: int,j: int) -> bool:
	if distance(goods[j].position,deposit_pad(j))<2.14:
		var off := at((j/2%2-0.5)*1.36,(j/4%2-0.5)*1.52,dims[j].y*0.5+0.073)
		if j%2==0 and alt:
			off = at(0,0.67*(j/2%4-1.5),0.29)
		pin(j,FIXED,Transform3D(Basis.IDENTITY,deposit_pad(j)+off))
		latch(pn)
		return true
	return super.drop(pn,j)

func custom(pn: int,key: String) -> bool:
	if hand[pn]>=0:
		return false
	if key=="strap":
		tool[pn] = 1-tool[pn]
		latch(pn)
		return true
	if key=="punch" and alt:
		for j in range(0,SIDE,2):
			if state[j]!=RACK:
				continue
			for k in 2:
				if distance(here(pn),tip(j,k))<1.24:
					amount[j] = int(amount[j])|(1<<k)
					game.punch[pn] = 0.42
					latch(pn)
					return true
	return false

func hand_point(pn: int,k: int) -> Vector3:
	if hand[pn]<0 and game.acting[pn]:
		return here(pn)+actor(pn).basis*at((k*2-1)*0.16,0.57+0.31*k,0.72-0.05*k)
	return super.hand_point(pn,k)

func vehicle_action(r: Rig,pn: int,key: String) -> bool:
	if key=="strap" and clippings>=BAG:
		spin = 1.0
		r.blade_down = false
		return true
	if key!="grab":
		return false
	if absf(r.position.z)>55.3 and absf(r.position.x)<8.5 and absf(r.speed)<1.26 and clippings>0:
		clippings = 0
		latch(pn)
	return true

func traction(r: Rig) -> float:
	return (0.79 if not alt else 0.72)-clippings*0.00083 if r.blade_down else 1.0

func speed(pn: int) -> float:
	if hand[pn]<0 and game.acting[pn]:
		return 2.74
	return super.speed(pn)

func vehicle_tick(r: Rig,dt: float):
	spin = maxf(0,spin-dt)
	r.height = float(clippings)/BAG
	if not r.blade_down or clippings>=BAG:
		return
	for j in SIDE:
		if state[j] in [LOOSE,RACK]:
			var off := Space.local(self,r,goods[j].position)
			if absf(off.x)<1.44 and absf(off.z)<1.41 and off.y<0.99:
				r.blade_down = false
				r.speed *= 0.12
				game.horn = 0.28
				spin = 1.03
				return
	for x in range(-2,3):
		var pt := Space.point(self,r,at(x*0.489,-0.12))
		var row := floori(54-pt.z)
		var col := floori(pt.x+6)
		if col<0 or col>=W or row<0 or row>=LENGTH:
			continue
		var id := row*W+col
		if not cells[id] and clippings<BAG:
			cells[id] = 1
			clippings += 1
			mown += 1
			if clippings==BAG:
				r.blade_down = false
				latch(r.pilot)
				return

func leaf_tick(dt: float):
	gust = sin(game.elapsed*1.71)*0.42+sin(0.78*game.elapsed)*0.16
	for j in SIDE:
		if waste[j].y< -3:
			continue
		var pos := waste[j]
		var motion := Vector3.ZERO
		for pn in 2:
			if game.seat[pn] or hand[pn]>=0 or not game.acting[pn]:
				continue
			var gap := pos-here(pn)
			gap.y = 0
			var dist := gap.length()
			if dist>4.27 or dist<0.027:
				continue
			var dir := actor(pn).basis.z
			if dir.dot(gap.normalized())<0.54 and dist>0.93:
				continue
			if tool[pn]==1:
				motion += (here(pn)+dir*1.42-pos)*5.76
			else:
				motion += dir.lerp(gap.normalized(),0.23)*(6.34-dist*0.91)
		var near := Space.local(self,mower,pos)
		if absf(near.x)<1.69 and absf(near.z)<1.37 and absf(mower.speed)>0.23:
			motion -= mower.basis.z*mower.speed*0.93
		if alt and drift[j].length()>0.2:
			motion.z += gust
		drift[j] = drift[j].lerp(motion.limit_length(6.43),dt*6.1)
		pos += drift[j]*dt
		pos.x = clampf(pos.x,-17.86,17.86)
		pos.z = clampf(pos.z,-54.8,54.8)
		if absf(pos.x)>14.58:
			var k := clampi(roundi((45.15-pos.z)/15.1),0,6)*2+int(pos.x>0)
			if distance(compost(k),pos)<1.51:
				pos = compost(k)+Vector3.DOWN*10
				fallen += 1
				latch()
		waste[j] = pos

func step(dt: float):
	for pn in 2:
		if not by_hand(pn):
			continue
		var p := here(pn)
		if absf(p.z)>55.3 and absf(p.x)<8.5 and clippings>0:
			clippings = 0
			latch(pn)
		var row := floori(54-p.z)
		var col := floori(p.x+6)
		if row>=0 and row<LENGTH and col>=0 and col<W and not cells[row*W+col] and clippings<BAG:
			cells[row*W+col] = 1
			clippings += 1
			mown += 1
			last_actor = pn
	leaf_tick(dt)
	progress(mini(mown,CUT)+state.count(FIXED)+fallen+int(mown>=CUT and clippings==0),CUT+SIDE*2+1)

func refresh():
	var gone := Transform3D(Basis.IDENTITY,Vector3.DOWN*12)
	for j in cells.size():
		if rendered[j]==cells[j]:
			continue
		rendered[j] = cells[j]
		var pt := plot(j)
		blades.set_instance_transform(j,gone if cells[j] else Transform3D(Basis.IDENTITY,pt+Vector3.UP*0.136))
		for k in 8:
			var a := float(j*127+k*49)
			var pos := pt+at(cos(a)*0.393,sin(a*0.78)*0.394,0.277+0.064*sin(k*1.23))
			var axis := Basis(Vector3.FORWARD,sin(a)*0.43)
			sprouts.set_instance_transform(j*8+k,gone if cells[j] else Transform3D(axis,pos))
	var full := 0
	for j in SIDE:
		crowns[j].visible = waste[j].y>=0
		if waste[j].y>=0:
			crowns[j].position = waste[j]
			crowns[j].rotation.y = 1.09*waste[j].z
		else:
			var k := clampi(roundi((45.15-waste[j].z)/15.1),0,6)*2+int(waste[j].x>0)
			full |= 1<<k
		if alt and j%2==0:
			for k in 2:
				skin[j].get_child(3+k).visible = not (int(amount[j])&(1<<k))
	for j in sacks.size():
		sacks[j].visible = bool(full&(1<<j))
	for pn in 2:
		var holding: bool = hand[pn]<0 and not game.seat[pn] and not game.on_road(pn)
		var base := actor(pn).transform.translated_local(at(0.21,0.44,0.79))
		wand[pn].visible = holding
		wand[pn].transform = base.rotated_local(Vector3.RIGHT,0.34 if game.acting[pn] else 0.49)
		wind[pn].visible = game.acting[pn]
		wind[pn].position.z = 1.89+sin(game.elapsed*17.41)*0.39
		wand[pn].get_child(0).material_override = game.paint(GOLD if tool[pn]==0 else RED)
	level.text = "!" if spin>0 else "%d / %d"%[clippings,BAG]
	level.outline_modulate = Color(RED if clippings>=BAG or spin>0 else INK)

func tally(pn: int) -> String:
	return "잔디 %d%%     회수 %d / %d    낙엽 %d / %d    %s"%[mown*100/cells.size(),state.count(FIXED),SIDE,fallen,SIDE,"갈퀴" if tool[pn] else "송풍"]

func keys(pn: int) -> String:
	if vehicle(pn):
		return "Q 회전날    F 풀통 비우기    E 하차    R 복구    N 지도"
	return super.keys(pn)

func pack_extra(f: PackedFloat32Array):
	for i in range(0,cells.size(),18):
		var codeword := 0
		for k in 18:
			codeword |= cells[i+k]<<k
		f.append(codeword)
	for pt in waste:
		f.append_array([pt.x+100.0 if pt.y<0 else pt.x,pt.z])
	f.append_array([clippings,spin])

func restore_extra(f: PackedFloat32Array,k: int):
	mown = 0
	for j in range(0,cells.size(),18):
		var word := int(f[k])
		k += 1
		for bit in 18:
			cells[j+bit] = (word>>bit)&1
			mown += cells[j+bit]
	fallen = 0
	for j in SIDE:
		var hidden := f[k]>60
		fallen += int(hidden)
		waste[j] = at(f[k]-100 if hidden else f[k],f[k+1],-10.0 if hidden else 0.0)
		k += 2
	clippings = int(f[k])
	spin = f[k+1]
