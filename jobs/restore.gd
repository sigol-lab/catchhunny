extends "res://jobs/field.gd"
## Brush credit comes from tangential travel over the actual finish,
## independent of frame rate. Standing still cannot polish a surface.
var COUNT := 3
const EDGES := 16
const RADIUS := 2.24
const STROKE := 0.519
const STEPS := ["솔","도색","광택"]
var ring := PackedFloat32Array()
var legends := []
var tips := []
var buttons := []
var seams := []
var veneers := []
var rocking := []
var stencil := []
var joint := []
var work_tools := []
var bruises := []
var prior := [Vector3.INF,Vector3.INF]
var effort := [0.0,0.0]
var lamps := []
var attachment := []

func bench(i: int) -> Vector3:
	return at((i%2*2-1)*18,36-24*(i/2))

func stock(i: int) -> Vector3:
	return at((i%2*2-1)*46,bench(i).z)

func supply(i: int) -> Vector3:
	return stock(i)+at(0,-7.36)

func display(i: int) -> Vector3:
	return at((i%2*2-1)*4.41,bench(i).z)

func ray(k: int) -> Vector3:
	return at(sin(k*TAU/EDGES),cos(k*TAU/EDGES))

func contact(i: int,k: int) -> Vector3:
	return bench(i)+ray(k)*RADIUS

func mask_edge(i: int) -> int:
	return (i*6+(2 if alt else 0))%EDGES

func bolt(i: int,k: int) -> int:
	return posmod(i*4+4*k+(3 if alt else 1),EDGES)

func shade_part(i: int) -> String:
	return ["b94751","287a71","b88024","356f91","856496","cc6b44","8e5740","92a653"][i]

func setup():
	COUNT = 8 if game.legacy_batch else (2 if game.light_order else 3)
	await build_land(54,49,"efc992" if not alt else "d6a97e","town")
	if discarded: return
	controls = "F 잡기·문지르기   Q 도구   G 가림·고정   E 높이   R 마감 벗기기   N 지도"
	pad(Vector3.ZERO,15.4,95,"c38f6a")
	for x in [-1,1]:
		if slice_until and await build_pause(): return
		for k in range(5):
			var z := -47.61+24*k
			fence(at(x*7.45,z),at(x*49.02,z),PLANK)
			for y in [11.2,30.32,45.54]:
				var shop := group(at(y*x,z),land)
				post(shop,Vector3.UP*1.59,0.11,3.17,"8a6754")
				for j in 6:
					var c: String = PALETTE[k%6] if j%2 else OAT
					box(shop,at(j-2.5,0,3.04),Vector3(1.03,0.144,2.94),c,0.068)
					orb(shop,at(j-2.5,1.41,2.97),Vector3(1.04,0.54,0.44),c)
				box(shop,Vector3.UP*0.59,Vector3(5.7,1.12,1.78),OAT)
				for n in 6:
					var col: String = PALETTE[(k+n)%6]
					post(shop,at(n-2.5,0,1.53),0.281,0.78,col)
					post(shop,at(n-2.5,0,1.91),0.298,0.091,GOLD if alt else IRON)
	for i in COUNT:
		if slice_until and await build_pause(): return
		var spot := bench(i)
		var number := "%02d"%(i+1)
		var tint := shade_part(i)
		pad(spot,8.72,8.63,"a16c56")
		post(land,spot+Vector3.UP*0.091,1.587,0.167,IRON)
		post(land,spot+Vector3.UP*0.171,1.43,0.101,PLANK)
		lamps.append(sign_at(self,spot+Vector3.UP*3.34,number,tint,0.0076))
		pins.append([spot,number,tint])
		legends.append(sign_at(self,spot+at(0,3.59,0.67),"",INK,0.0061))
		for k in EDGES:
			var mark := box(self,contact(i,k)+Vector3.UP*0.074,Vector3(0.794,0.06,0.505),INK)
			mark.rotation.y = TAU*k/EDGES
			tips.append(mark)
			ring.append(0)
		for k in 4:
			var pos := contact(i,bolt(i,k))
			buttons.append(post(self,pos+Vector3.UP*0.148,0.177,0.123,GOLD))
		seams.append(sign_at(self,contact(i,mask_edge(i))+Vector3.UP*0.614,"각인",INK,0.0059))
		stencil.append(box(self,spot+ray(mask_edge(i))*0.86+Vector3.UP*0.93,Vector3(0.42,0.76,0.32),OAT))
		pad(stock(i),5.93,4.71,"cfa781")
		pad(display(i),5.34,4.12,"7c6556")
		sign_at(land,display(i)+at(0,1.53,0.79),number+"  진열",tint)
		var sz := Vector3(2.34,1.63,1.33) if alt else Vector3(1.88,1.82,1.66)
		var j := item(stock(i),sz,38 if alt else 26.1,"",number,RACK)
		workpiece(j)
	for i in COUNT:
		var id := item(supply(i),Vector3(1.17,0.45,0.51),14 if alt else 10,"","%02d   "%(i+1)+("발판" if alt else "팔걸이"),RACK)
		var patch := shade_part(i)
		box(skin[id],Vector3.ZERO,Vector3(1.149,0.37,0.47),patch)
		for k in [-1,1]:
			post(skin[id],at(k*0.41,0),0.112,0.43,GOLD)
	for p in 2:
		var brush := group()
		work_tools.append(brush)
		post(brush,Vector3.ZERO,0.073,0.531,PLANK)
		box(brush,Vector3.DOWN*0.263,Vector3(0.34,0.17,0.19),IRON)
		box(brush,Vector3.DOWN*0.39,Vector3(0.36,0.23,0.21),OAT)
	pair_start(stock(0)+at(0,5.28),1.43)
	progress(0,COUNT*(EDGES+7))

func workpiece(i: int):
	var rig := group(Vector3.ZERO,skin[i])
	rocking.append(rig)
	var paint := []
	var legs := []
	veneers.append(paint)
	joint.append(legs)
	var ash := "9c6e52"
	for x in [-1,1]:
		for z in [-1,1]:
			var place := at(x*(0.92 if alt else 0.64),z*0.49,-0.16)
			var foot := group(place,rig)
			legs.append(foot)
			paint.append(post(foot,Vector3.DOWN*0.168,0.095,0.81,ash))
			orb(foot,Vector3.DOWN*0.516,Vector3(0.22,0.176,0.21),IRON)
		if not alt:
			for z in 6:
				var pos := at(0.66*x,(z-2.5)*0.257,-0.78+(z-2.5)*(z-2.5)*0.028)
				var slat := box(rig,pos,Vector3(0.196,0.14,0.306),ash)
				slat.rotation.x = (2.5-z)*0.22
				paint.append(slat)
			paint.append(post(rig,at(0.703*x,-0.47,0.34),0.091,1.13,ash))
			paint.append(post(rig,at(0.703*x,0.47,0.037),0.091,0.55,ash))
			var arm := box(rig,at(0.734*x,0.05,0.27),Vector3(0.19,0.16,1.17),ash,0.071)
			paint.append(arm)
			if x==1:
				attachment.append(arm)
		else:
			paint.append(box(rig,at(0.92*x,0,-0.62),Vector3(0.16,0.172,1.35),ash))
	if alt:
		paint.append(box(rig,at(0,0,0.043),Vector3(2.33,0.22,1.28),ash,0.11))
		paint.append(box(rig,at(0,0,0.183),Vector3(1.82,0.154,0.81),ash))
		paint.append(box(rig,at(0.603,0,0.48),Vector3(0.53,0.68,0.636),ash,0.186))
		paint.append(box(rig,at(0.02,0,0.74),Vector3(1.64,0.33,0.59),ash,0.154))
		paint.append(box(rig,at(-0.54,0,0.57),Vector3(0.34,0.37,0.49),ash))
		post(rig,at(-0.54,0,0.36),0.043,0.29,IRON)
		post(rig,at(0.966,0,0.66),0.33,0.129,GOLD).rotation.z = PI/2
		attachment.append(box(rig,at(0,0,-0.55),Vector3(0.93,0.14,0.72),IRON))
	else:
		paint.append(box(rig,at(0,0,-0.19),Vector3(1.69,0.17,1.39),ash,0.083))
		paint.append(box(rig,at(0,0,-0.063),Vector3(1.47,0.27,1.32),ash,0.129))
		paint.append(box(rig,at(0,-0.539,0.49),Vector3(1.64,0.917,0.312),ash,0.148))
		for k in 5:
			post(rig,at((k-2)*0.261,-0.388,0.61),0.044,0.03,OAT).rotation.x = PI/2
	for k in EDGES:
		var angle := ray(k)
		var spot := rig.position+angle*(0.77 if not alt else 0.67)+Vector3.UP*(-0.017 if not alt else 0.19)
		var stain := orb(rig,spot,Vector3(0.27,0.193,0.219),"6f4739" if k%2 else "7b614a")
		bruises.append(stain)
	if i==0 and not alt:
		# The family nameplate is clamped to the first repair frame. The
		# existing stain, mask, joint and varnish rules all apply here too.
		var plank := box(rig,at(0,-.351,.51),Vector3(1.49,.493,.15),"996341",.071)
		paint.append(plank)
		paint.append(box(rig,at(0,-.257,.51),Vector3(1.361,.389,.084),"ad4f37",.036))
		var text := sign_at(rig,at(0,-.202,.51),"콩이네",PLANK,.006)
		text.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	var badge := group(ray(mask_edge(i))*0.8,rig)
	badge.rotation.y = TAU*mask_edge(i)/EDGES
	box(badge,Vector3.UP*0.077,Vector3(0.288,0.21,0.053),GOLD)
	sign_at(badge,at(0,0.037,0.103),"♡",PLANK,0.0028)

func ready(i: int) -> bool:
	if int(amount[i])!=31 or state[COUNT+i]!=STOWED:
		return false
	for k in EDGES:
		if ring[i*EDGES+k]<3.0:
			return false
	return true

func can_carry(pn: int,j: int) -> bool:
	if state[j]==RESTING:
		return ready(j)
	return super.can_carry(pn,j)

func drop(pn: int,j: int) -> bool:
	if j>=COUNT:
		var i := j-COUNT
		if state[i]==RESTING and distance(goods[j].position,bench(i))<2.92 and (not alt or absf(goods[j].basis.x.x)>0.78):
			store(j)
			latch(pn)
			return true
		return false
	var place := display(j) if ready(j) else bench(j)
	var b := goods[j]
	if distance(b.position,place)<1.72 and b.basis.y.y>0.77 and absf(b.basis.x.x)>0.76:
		var done := ready(j)
		var pos := place+Vector3.UP*(dims[j].y*0.5+(0.14 if done else 0.24))
		pin(j,FIXED if done else RESTING,Transform3D(Basis.IDENTITY,pos))
		latch(pn)
		return true
	return false

func marked(i: int) -> bool:
	return (int(amount[i])&1)!=0

func tightened(i: int,k: int) -> bool:
	return int(amount[i])&(2<<k)!=0

func work_id(pn: int) -> int:
	if hand[pn]>=0:
		return -1
	for i in COUNT:
		if state[i]==RESTING and distance(here(pn),bench(i))<3.68:
			return i
	return -1

func edge_at(i: int,pn: int) -> int:
	var off := here(pn)-bench(i)
	return posmod(roundi(atan2(off.x,off.z)*EDGES/TAU),EDGES)

func custom(pn: int,key: String) -> bool:
	var i := work_id(pn)
	if i<0:
		return false
	if key=="strap":
		tool[pn] = (tool[pn]+1)%3
		latch(pn)
		return true
	if key!="punch":
		return false
	if not marked(i) and distance(here(pn),contact(i,mask_edge(i)))<1.36:
		amount[i] = int(amount[i])|1
		latch(pn)
		return true
	for k in 4:
		if not tightened(i,k) and distance(here(pn),contact(i,bolt(i,k)))<1.19:
			var other := 1-pn
			var opp := contact(i,bolt(i,(k+2)%4))
			if game.acting[other] and distance(here(other),opp)<1.92:
				amount[i] = int(amount[i])|(2<<k)
				latch(pn)
			game.punch[pn] = 0.34
			return true
	return false

func recover(pn: int):
	var i := work_id(pn)
	if i<0:
		super.recover(pn)
		return
	var pos := i*EDGES+edge_at(i,pn)
	ring[pos] = minf(ring[pos],2.0)
	latch(pn)

func speed(pn: int) -> float:
	if work_id(pn)>=0 and game.acting[pn]:
		return 1.38 if not alt else 1.29
	return super.speed(pn)

func adjust(pn: int,step: Vector3) -> Vector3:
	var i := work_id(pn)
	if i<0 or here(pn).y>1.0:
		return super.adjust(pn,step)
	var diff := here(pn)-bench(i)
	diff.y = 0
	var outward := diff.normalized()
	if diff.length()<1.68 and step.dot(outward)<0:
		return step.slide(outward)+outward*maxf(0,1.62-diff.length())*8.0
	return step

func apply_finish(pn: int,dt: float):
	var i := work_id(pn)
	var old: Vector3 = prior[pn]
	var point := here(pn)
	prior[pn] = point
	effort[pn] = maxf(0.0,effort[pn]-dt)
	if not game.acting[pn] or i<0 or not old.is_finite() or ready(i):
		return
	var radius := distance(point,bench(i))
	if radius<1.32 or radius>3.14 or not marked(i):
		return
	var idx := i*EDGES+edge_at(i,pn)
	var grade: int = int(ring[idx]) if game.sprinting[pn] else tool[pn]
	if grade>=3:
		return
	if int(ring[idx])!=grade or (grade>0 and (int(amount[i])!=31 or state[i+COUNT]!=STOWED)):
		return
	var normal := point-bench(i)
	normal.y = 0
	var drag := absf((point-old).dot(normal.normalized().cross(Vector3.UP)))
	var limit := float(grade+1)
	var brushed := minf(0.051,drag)/STROKE
	ring[idx] = minf(limit,ring[idx]+brushed)
	if brushed>0.003:
		effort[pn] = 0.23
	if ring[idx]>=limit:
		latch(pn)

func step(dt: float):
	for pn in 2:
		apply_finish(pn,dt)
	var count := 0
	for i in COUNT:
		count += int(state[i+COUNT]==STOWED)+int(marked(i))+int(state[i]==FIXED)
		for k in 4:
			count += int(tightened(i,k))
	for sector in ring:
		count += int(sector>=3.0)
	progress(count,COUNT*(EDGES+7))

func hand_point(pn: int,k: int) -> Vector3:
	var i := work_id(pn)
	if i>=0 and game.acting[pn]:
		var target := here(pn).lerp(bench(i),0.47)
		target.y = 1.19+0.102*sin(game.elapsed*23.6)
		return target+actor(pn).basis.x*(k*2-1)*0.11
	return super.hand_point(pn,k)

func refresh():
	for pn in 2:
		var brush: Node3D = work_tools[pn]
		brush.visible = work_id(pn)>=0 and game.acting[pn]
		if brush.visible:
			brush.position = hand_point(pn,0)
			brush.rotation.z = sin(game.elapsed*23.6)*(0.32 if effort[pn]>0 else 0.06)
			brush.get_child(2).material_override = game.paint([OAT,RED,SKY][tool[pn]])
	for i in COUNT:
		attachment[i].visible = state[i+COUNT]==STOWED
		var mounted := state[i]==RESTING
		var done := ready(i)
		var pass_count := 0
		seams[i].visible = mounted and not marked(i)
		stencil[i].visible = mounted and marked(i) and not done
		var activity: float = game.elapsed*1.51+i
		var loose := 0
		for k in 4:
			var tight := tightened(i,k)
			buttons[i*4+k].visible = mounted
			buttons[i*4+k].material_override = game.paint(SEA if tight else RED)
			joint[i][k].rotation.z = 0 if tight else 0.36*(1 if k%2 else -1)
			loose += int(not tight)
		rocking[i].rotation.z = 0.035*loose*sin(activity*2.4) if not done else 0
		rocking[i].rotation.x = sin(activity)*0.072 if not alt and not loose else 0
		for k in EDGES:
			var j := i*EDGES+k
			var level := int(ring[j])
			pass_count += level
			bruises[j].visible = level==0
			bruises[j].scale = Vector3(0.245,0.186,0.207)*clampf(1.0-ring[j],0.05,1.0)
			tips[j].material_override = game.paint(["68422e",OAT,shade_part(i),SEA][level])
		for n in veneers[i].size():
			var k: int = n*EDGES/veneers[i].size()
			var grade := int(ring[i*EDGES+k])
			veneers[i][n].material_override = game.paint(["906149","dbaf76",shade_part(i),shade_part(i) if n%4 else GOLD][grade])
		var text := "✓" if done else "%02d   %d%%"%[i+1,pass_count*100/(EDGES*3)]
		lamps[i].text = text if mounted else "%02d"%(i+1)
		legends[i].text = ("고정 %d / 4     "%(4-loose)+("가림" if marked(i) else "♡")+("" if attachment[i].visible else "    발판" if alt else "    팔걸이")) if mounted else ""

func tally(pn: int) -> String:
	var i := work_id(pn)
	var part: String = "   "+STEPS[tool[pn]]
	if i>=0:
		var edge := edge_at(i,pn)
		var level := int(ring[i*EDGES+edge])
		part += "  %02d   %d/3"%[edge+1,level]
	return "진열 %d / %d"%[state.count(FIXED),COUNT]+part

func pack_extra(f: PackedFloat32Array):
	# Two 9-bit brush values share each number, with exact coat boundaries.
	for n in range(0,ring.size(),2):
		f.append(floori(ring[n]*128.0)+(floori(ring[n+1]*128.0)<<9))
	f.append_array(effort)

func restore_extra(f: PackedFloat32Array,k: int):
	for i in range(0,ring.size(),2):
		var word := int(f[k])
		ring[i] = minf(3,(word&511)/128.0)
		ring[i+1] = minf(3,((word>>9)&511)/128.0)
		k += 1
	effort = [f[k],f[k+1]]
