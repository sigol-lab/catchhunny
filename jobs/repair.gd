extends "res://jobs/field.gd"
## No reference solution in the completion check. Traverse actual open
## connectors from the valve; both outlets must be wet with no loose end.
var BAYS := 3
const W := 5
const H := 3
const TILES := W*H
const DELTA := 3.11
const DIR := [Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]
const ROUTES := [
	[0,1,2,3,4,9,8,7,6,5,10,11,12,13,14],
	[0,5,10,11,6,1,2,7,12,13,8,3,4,9,14],
	[0,1,2,7,6,5,10,11,12,13,8,3,4,9,14],
	[0,5,10,11,12,13,8,7,6,1,2,3,4,9,14],
	[0,1,6,5,10,11,12,7,2,3,4,9,8,13,14],
	[0,5,10,11,6,1,2,3,4,9,8,7,12,13,14]]
var layout := PackedByteArray()
var spin := PackedByteArray()
var nuts := PackedByteArray()
var mains := PackedByteArray()
var head := PackedByteArray()
var wet := PackedByteArray()
var leak := PackedByteArray()
var outlets := PackedByteArray()
var lamps := PackedByteArray()
var volume := PackedFloat32Array()
var climber := [-1,-1]
var riser := []
var wheels := []
var tubes := []
var bolts := []
var droplets := []
var scales := []
var bulbs := []
var buckets := []
var jets := []
var sides := []
var signs := []
var dirty := true
var failures := PackedInt32Array()
var seals := []

func damaged(i: int,n: int) -> int:
	return n*5+1+(i*2+n*2+int(alt))%3

func spares(i: int,n: int) -> Vector3:
	return centre(i)+at(-17.34,(n-1)*6.12)

func broken(k: int) -> bool:
	return failures[k]>=0 and state[failures[k]]!=STOWED

func centre(i: int) -> Vector3:
	return at(-2,65-i*26)

func socket(i: int,j: int) -> Vector3:
	return centre(i)+at((j%W-2)*DELTA,(j/W-1)*DELTA)

func valve(i: int) -> Vector3:
	return socket(i,0)+at(-4.63,0)

func platform(i: int,q: int) -> Vector3:
	return centre(i)+at(21.77,q*13.24-6.62)

func storage(i: int) -> Vector3:
	return centre(i)+at(-21.84,8.62)

func label(i: int) -> String:
	return (["싱크","식기","조리","음료","세척","배식"] if alt else ["유자","허브","삼나무","소금","녹차","나무"])[i]

func required_head(i: int) -> int:
	return (i*3+int(alt)*2+1)%5+1

func edge(a: int,b: int) -> int:
	return 1<<[ -W,1,W,-1 ].find(b-a)

func form(i: int,j: int) -> int:
	var route: Array = ROUTES[(i+(3 if alt else 0))%ROUTES.size()]
	var k := route.find(j)
	var in_port := edge(j,route[k-1]) if k>0 else 8
	var out_port := edge(j,route[k+1]) if k<TILES-1 else 2
	return in_port|out_port|(2 if j==4 else 0)

func actual(k: int) -> int:
	var spun := layout[k]<<spin[k]
	return (spun|spun>>4)&15

func nearest_tile(i: int,pt: Vector3) -> int:
	var diff := pt-centre(i)
	var x := roundi(diff.x/DELTA)+2
	var z := roundi(diff.z/DELTA)+1
	var n := z*W+x
	return n if x>=0 and x<W and z>=0 and z<H and distance(socket(i,n),pt)<1.42 else -1

func current(pn: int) -> int:
	return clampi(roundi((centre(0).z-here(pn).z)/26),0,BAYS-1)

func tap(i: int,q: int) -> Vector3:
	return socket(i,4+q*10)+at(6.43,0)

func make_outlet(i: int,q: int):
	var pt := tap(i,q)
	var root := group(pt,land)
	var colour := SEA if alt else SKY
	var level := 1.02 if alt else 0.54
	box(root,Vector3.UP*level*0.5,Vector3(4.16,level,3.94),IRON if alt else "d4e3d7",0.16)
	for k in [-1,1]:
		box(root,at(k*1.94,0,level+0.123),Vector3(0.31,0.371,3.92),OAT,0.141)
		box(root,at(0,k*1.82,level+0.123),Vector3(4.14,0.371,0.294),OAT,0.12)
	if not alt:
		for j in 8:
			post(root,at(1.67,-1.47+j*0.41,level+0.118),0.123,0.25,PLANK)
	else:
		for k in [-1,1]:
			box(root,at(k*0.78,1.98,0.46),Vector3(1.46,0.77,0.037),SEA)
			box(root,at(k*0.78,2.03,0.68),Vector3(0.41,0.082,0.083),OAT)
	game.solid(ground,pt+Vector3.UP*level*0.5,Vector3(4.13,level+0.11,3.93))
	buckets.append(box(self,pt+Vector3.UP*level,Vector3(3.61,0.062,3.37),"6dd2dc"))
	post(root,at(-1.84,0,level+0.61),0.119,1.42,colour)
	post(root,at(-1.38,0,level+1.29),0.119,1.01,colour).rotation.z = PI/2
	post(root,at(-0.89,0,level+1.14),0.131,0.38,colour)
	jets.append(post(self,pt+at(-0.89,0,level+0.59),0.084,1.14,"92ddff"))
	post(root,at(-3.21,0,0.211),0.139,3.47,IRON).rotation.z = PI/2
	var lamp := platform(i,q)
	pad(lamp,4.93,2.97,"c6a573",GOLD)
	var pole := lamp+at(0,-1.32)
	post(land,pole+Vector3.UP*1.89,0.139,3.93,PLANK)
	box(land,pole+at(0,0.678,3.83),Vector3(0.18,0.23,1.62),PLANK)
	post(land,lamp+Vector3.UP*3.74,0.483,0.24,colour)
	bulbs.append(orb(self,lamp+Vector3.UP*3.44,Vector3(0.53,0.57,0.53),INK))
	sign_at(land,lamp+at(0,0,4.33),"%02d · %d"%[i+1,q+1],colour,0.0048)

func tile(i: int,j: int):
	var pt := socket(i,j)
	var shape := form(i,j)
	layout.append(shape)
	spin.append((i*7+j*3+int(alt)+1)%4)
	nuts.append(0)
	wet.append(0)
	leak.append(0)
	var n := group(pt)
	tubes.append(n)
	box(land,pt+Vector3.UP*0.044,Vector3(2.96,0.055,2.96),"bfbda4" if alt else "96bdb8")
	var pieces := []
	sides.append(pieces)
	for d in 4:
		if shape&(1<<d):
			var pos: Vector3 = DIR[d]
			var pipe := post(n,pos*0.786+Vector3.UP*0.219,0.155,1.58,IRON)
			pipe.quaternion = Quaternion(Vector3.UP,pos)
			pieces.append(pipe)
			var collar := post(n,pos*1.281+Vector3.UP*0.223,0.219,0.21,OAT)
			collar.quaternion = pipe.quaternion
	post(n,Vector3.UP*0.258,0.387,0.41,PLANK)
	bolts.append(post(n,Vector3.UP*0.487,0.24,0.132,GOLD))
	var drips := group(pt)
	droplets.append(drips)
	for k in 6:
		var a := k*TAU/6
		orb(drips,at(0.31*sin(a),0.29*cos(a),0.57+k*0.121),Vector3(0.179,0.392,0.176),"afeffc")

func setup():
	BAYS = 6 if game.legacy_batch else (2 if game.light_order else 3)
	await build_land(31,80,"ccbb99" if alt else "96bbc0","town")
	if discarded: return
	controls = "F 받침·밸브   Q 관·압력   G 체결   E 사다리   R 복구   N 지도"
	for i in BAYS:
		if slice_until and await build_pause(): return
		mains.append(1)
		head.append(1)
		outlets.append(0)
		volume.append(0.0)
		lamps.append(0)
		var mid := centre(i)
		pad(mid,54.84,23.79,"eddbba" if alt else "bbdacf")
		for k in [-1,1]:
			block(mid+at(k*27.43,0,0.66),Vector3(0.24,1.34,23.79),PLANK)
			fence(mid+at(4.18*k,11.9),mid+at(27.46*k,11.9),SEA if alt else PLANK)
		for q in 2:
			make_outlet(i,q)
		var label_text := label(i)
		marker(mid+at(-11.92,7.87),label_text,SEA)
		var inlet := valve(i)
		wheels.append(group(inlet+Vector3.UP*0.76))
		var knob: Node3D = wheels[i]
		post(land,inlet+Vector3.UP*0.37,0.21,0.75,IRON)
		post(land,inlet+at(1.52,0,0.211),0.142,3.16,IRON).rotation.z = PI/2
		for k in 8:
			var a := k*TAU/8
			box(knob,at(0.683*sin(a),0.683*cos(a)),Vector3(0.601,0.108,0.143),RED).rotation.y = a
		for k in [0,1]:
			box(knob,Vector3.ZERO,Vector3(1.36,0.13,0.089),RED).rotation.y = k*PI*0.5
		post(knob,at(0.644,0,0.126),0.127,0.31,GOLD)
		scales.append(sign_at(self,inlet+Vector3.UP*1.74,"",RED,0.0064))
		signs.append(sign_at(self,mid+at(9.71,0,1.94),"",SEA,0.0068))
		for j in TILES:
			tile(i,j)
		var j := item(storage(i),Vector3(2.91,0.43,0.83),28.2,"","사다리 %d"%(i+1),RACK)
		var rack: Node3D = skin[j]
		var fold := group(Vector3.ZERO,rack)
		riser.append(fold)
		for k in [-1,1]:
			box(fold,at(0,0.33*k),Vector3(2.91,0.143,0.176),GOLD,0.064)
			for p in [-1,1]:
				box(fold,at(k*1.38,0.33*p),Vector3(0.19,0.28,0.23),IRON)
		for n in 7:
			box(fold,at((n-3)*0.391,0),Vector3(0.134,0.12,0.69),OAT)
		for k in 9:
			var pos := mid+at(-22.24+sin(0.78*k),k*1.53-9.24)
			if alt:
				box(land,pos+Vector3.UP*0.56,Vector3(3.26,1.16,1.49),IRON)
				box(land,pos+Vector3.UP*1.13,Vector3(3.27,0.16,1.44),OAT)
				post(land,pos+Vector3.UP*1.41,0.41,0.49,SEA)
				post(land,pos+Vector3.UP*1.73,0.45,0.12,IRON)
				post(land,pos+Vector3.UP*1.84,0.091,0.12,INK)
			else:
				post(land,pos+Vector3.UP*0.37,0.79,0.73,PLANK)
				post(land,pos+Vector3.UP*0.75,0.681,0.113,"55a5c2")
				for n in 3:
					orb(land,pos+at(sin(n)*0.38,cos(n)*0.4,0.86),Vector3.ONE*0.35,OAT)
			block(pos+Vector3.UP*0.32,Vector3(1.21,0.75,1.26),PLANK)
	failures.resize(BAYS*TILES)
	failures.fill(-1)
	for i in BAYS:
		if slice_until and await build_pause(): return
		for n in 3:
			var j := damaged(i,n)
			var tint: String = [RED,SEA,GOLD][n]
			var id := item(spares(i,n),Vector3(1.07,0.62,0.64),15.7,"","%d · %s"%[i+1,["A","B","C"][n]],RACK)
			post(skin[id],Vector3.ZERO,0.272,1.09,IRON).rotation.z = PI/2
			for x in [-1,1]:
				post(skin[id],at(x*0.41,0),0.334,0.14,tint).rotation.z = PI/2
			var point := socket(i,j)
			seals.append(sign_at(self,point+Vector3.UP*1.57,["A","B","C"][n],tint,0.0064))
			failures[i*TILES+j] = id
	pair_start(valve(0)+at(0,4.61),1.51)
	trace_all()
	progress(0,BAYS*(TILES+6))

func trace(i: int):
	# Walk directed socket edges. A correct outcome may use a different
	# path than the one used to select the starting pieces.
	var start := i*TILES
	outlets[i] = 0
	for j in TILES:
		wet[start+j] = 0
		leak[start+j] = 0
	if not mains[i]:
		return
	var q := PackedInt32Array([0])
	var cursor := 0
	wet[start] = 1
	if (actual(start)&8)==0:
		leak[start] |= 8
	while cursor<q.size():
		var j := q[cursor]
		cursor += 1
		var k := j+start
		if not nuts[k] or broken(k):
			leak[k] |= 16
		var mask := actual(k)
		for d in 4:
			if not mask&(1<<d) or (j==0 and d==3):
				continue
			if d==1 and (j==4 or j==14):
				outlets[i] |= (1 if j==4 else 2)
				continue
			var n: int = j+[-W,1,W,-1][d]
			if n<0 or n>=TILES or abs(n%W-j%W)>1 or (actual(start+n)&(1<<((d+2)%4)))==0:
				leak[k] |= 1<<d
			elif not wet[start+n]:
				wet[start+n] = 1
				q.append(n)

func trace_all():
	for i in BAYS:
		trace(i)
	dirty = false

func sound(i: int) -> bool:
	if not mains[i] or outlets[i]!=3 or head[i]!=required_head(i):
		return false
	for j in TILES:
		var k := i*TILES+j
		if not wet[k] or leak[k] or not nuts[k]:
			return false
	return true

func can_carry(pn: int,j: int) -> bool:
	return super.can_carry(pn,j) and not climber.has(j)

func drop(pn: int,j: int) -> bool:
	if j>=BAYS:
		var bay := (j-BAYS)/3
		var target := socket(bay,damaged(bay,(j-BAYS)%3))
		if not mains[bay] and distance(goods[j].position,target)<1.63:
			store(j)
			dirty = true
			latch(pn)
			return true
		return false
	for q in 2:
		var place := platform(j,q)
		if distance(goods[j].position,place)<1.8 and absf(goods[j].basis.x.x)>0.83:
			pin(j,RESTING,Transform3D(Basis.IDENTITY,place+Vector3.UP*1.44))
			slot[j] = q
			latch(pn)
			return true
	return false

func unhold(pn: int):
	if climber[pn]>=0:
		exit_ladder(pn)
	super.unhold(pn)

func exit_ladder(pn: int):
	var j: int = climber[pn]
	if j<0:
		return
	climber[pn] = -1
	actor(pn).position = platform(j,slot[j])+at(0,1.27,0.07)
	game.impulses[pn] = Vector3.ZERO
	latch(pn)

func walk_override(pn: int,dt: float) -> bool:
	if climber[pn]<0:
		return false
	var p := actor(pn)
	var j: int = climber[pn]
	p.position.y = move_toward(p.position.y,2.13,dt*2.65)
	p.rotation.y = PI
	p.velocity = Vector3.ZERO
	game.hit[pn] = maxf(0,game.hit[pn]-dt)
	game.punch[pn] = maxf(0,game.punch[pn]-dt)
	return true

func recover(pn: int):
	if climber[pn]>=0:
		exit_ladder(pn)
	else:
		super.recover(pn)

func custom(pn: int,key: String) -> bool:
	if hand[pn]>=0:
		return false
	var i := current(pn)
	if climber[pn]>=0:
		i = climber[pn]
		if key=="ride" or key=="jump":
			exit_ladder(pn)
		elif key=="punch" and here(pn).y>1.98:
			var other := 1-pn
			var pt := platform(i,slot[i])
			if game.acting[other] and hand[other]<0 and distance(here(other),pt)<2.67:
				lamps[i] |= 1<<slot[i]
				latch(pn)
		return true
	if state[i]==RESTING and distance(here(pn),goods[i].position)<1.83 and key=="ride" and not climber.has(i):
		climber[pn] = i
		game.pulling = [false,false]
		actor(pn).position = platform(i,slot[i])+at(0,0.47,0.29)
		game.impulses[pn] = Vector3.ZERO
		return true
	if volume[i]>=1.0:
		return false
	if distance(here(pn),valve(i))<1.68:
		if key=="grab":
			mains[i] = 1-mains[i]
		elif key=="strap":
			head[i] = 1+head[i]%5
		else:
			return false
		dirty = true
		latch(pn)
		return true
	var j := nearest_tile(i,here(pn))
	if j<0 or key not in ["strap","punch"]:
		return false
	var k := j+i*TILES
	if mains[i]:
		game.impulses[pn] += (here(pn)-socket(i,j)).normalized()*1.67+Vector3.UP
		return true
	if broken(k):
		return true
	if key=="strap" and not nuts[k]:
		spin[k] = (spin[k]+1)%4
		latch(pn)
	elif key=="punch":
		var other := 1-pn
		if nuts[k] or (distance(here(other),socket(i,j))<1.65 and game.acting[other] and hand[other]<0):
			nuts[k] = 1-nuts[k]
			game.punch[pn] = 0.48
			latch(pn)
	dirty = true
	return true

var service := {}

func step(dt: float):
	for pn in 2:
		if not by_hand(pn) or climber[pn]>=0:
			continue
		var bay := current(pn)
		for q in 2:
			var mark := platform(bay,q)
			if lamps[bay]&(1<<q) or distance(here(pn),mark)>1.53:
				continue
			var mate := 1-pn
			if here(pn).y<1.98 and not (game.acting[mate] and hand[mate]<0 and distance(here(mate),mark)<2.67):
				continue
			var id := bay*2+q
			service[id] = service.get(id,0.)+dt
			if service[id]>=2.35:
				lamps[bay] |= 1<<q
				latch(pn)
	if dirty:
		trace_all()
	var count := nuts.count(1)+state.count(STOWED)
	for i in BAYS:
		if volume[i]<1.0:
			volume[i] = clampf(volume[i]+dt*(0.172 if sound(i) else -0.43),0,1)
		count += int(volume[i]>=1.0)+(lamps[i]&1)+((lamps[i]>>1)&1)
	progress(count,BAYS*(TILES+6))

func hand_point(pn: int,k: int) -> Vector3:
	if hand[pn]>=0:
		return super.hand_point(pn,k)
	var i := current(pn)
	var j := nearest_tile(i,here(pn))
	if game.acting[pn] and j>=0:
		return socket(i,j)+at(k*0.28-0.14,0,0.56)
	if climber[pn]>=0:
		return here(pn)+at(k*0.48-0.24,-0.28,1.31)
	return super.hand_point(pn,k)

func refresh():
	if dirty:
		trace_all()
	for i in BAYS:
		wheels[i].rotation.y = TAU*head[i]/5
		wheels[i].rotation.x = 0 if mains[i] else PI*0.5
		scales[i].text = ("열림" if mains[i] else "잠금")+"   %d"%head[i]
		scales[i].outline_modulate = Color(RED if mains[i] else SEA)
		signs[i].text = "✓" if volume[i]>=1 else "수압 %d    %d%%"%[required_head(i),floori(volume[i]*100)]
		signs[i].outline_modulate = Color(SEA if sound(i) else RED)
		riser[i].rotation.z = PI/2 if state[i]==RESTING else 0
		riser[i].rotation.y = PI/2 if state[i]==RESTING else 0
		for q in 2:
			var idx := i*2+q
			var on := (lamps[i]&(1<<q))!=0
			bulbs[idx].material_override = game.paint("fff59a" if on else INK)
			jets[idx].visible = volume[i]<1 and outlets[i]&(1<<q)!=0
			buckets[idx].visible = volume[i]>0
			buckets[idx].position.y = (1.066 if alt else 0.597)+volume[i]*0.192
	for n in seals.size():
		seals[n].visible = state[n+BAYS]!=STOWED
	for k in spin.size():
		var pos := k%TILES
		tubes[k].rotation.y = -PI*0.5*spin[k]
		var pad := false
		for pn in 2:
			if game.acting[pn] and distance(here(pn),socket(k/TILES,pos))<1.65:
				pad = true
		bolts[k].material_override = game.paint(SEA if nuts[k] else "ffe599" if pad else RED)
		for part in sides[k]:
			part.material_override = game.paint("c47a48" if broken(k) else SKY if wet[k] else IRON)
		droplets[k].visible = leak[k]!=0
		if leak[k]:
			droplets[k].position = socket(k/TILES,pos)
			for d in 4:
				if leak[k]&(1<<d):
					droplets[k].position += DIR[d]*1.26
					break
			droplets[k].scale.y = 0.93+0.33*sin(game.elapsed*9.73+k)
			droplets[k].rotation.y = game.elapsed*1.56+k

func tally(pn: int) -> String:
	return "%s   물 %d / %d   이음새 %d / %d    전등 %d / %d"%[label(current(pn)),volume.count(1.0),BAYS,nuts.count(1),TILES*BAYS,game.work_done-volume.count(1.0)-nuts.count(1)-state.count(STOWED),BAYS*2]

func pack_extra(f: PackedFloat32Array):
	for i in BAYS:
		f.append_array([mains[i]+(head[i]<<1)+(lamps[i]<<4),volume[i]])
	for k in range(0,spin.size(),6):
		var bits := 0
		for offset in mini(6,spin.size()-k):
			bits |= (spin[k+offset]+nuts[k+offset]*4)<<(offset*3)
		f.append(bits)
	f.append_array(climber)

func restore_extra(f: PackedFloat32Array,k: int):
	for i in BAYS:
		var data := int(f[k])
		mains[i] = data&1
		head[i] = clampi((data>>1)&7,1,5)
		lamps[i] = (data>>4)&3
		volume[i] = clampf(f[k+1],0.0,1.0)
		slot[i] = clampi(slot[i],0,1) if state[i]==RESTING else -1
		k += 2
	for n in range(0,spin.size(),6):
		for offset in mini(6,spin.size()-n):
			var bits := int(f[k])>>(offset*3)
			spin[n+offset] = bits&3
			nuts[n+offset] = (bits>>2)&1
		k += 1
	for pn in 2:
		var j := clampi(int(f[k+pn]),-1,BAYS-1)
		climber[pn] = j if j>=0 and state[j]==RESTING else -1
	dirty = true
