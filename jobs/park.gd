extends "res://jobs/field.gd"
## A complete revolution with locked, balanced pairs is the acceptance test.
## The same rotating frame carries a vertical wheel or a horizontal carousel.
var COUNT := 12
var pairs_needed := 6
var DELTA := TAU/COUNT
const RADIUS := 8.41
const DECK := Vector3(0,0,-0.57)
const CONTROL := Vector3(-5.94,0,4.71)
const SALVAGE := Vector3(7.42,0,7.47)
var locked := true
var trial := false
var lap := 0.0
var phase := 0.0
var angular := 0.0
var driver := -1
var paired := PackedInt32Array()
var suspended := []
var shells := []
var stripes := []
var tags := []
var fixes := []
var pupils := []
var balances := []
var rotor: Node3D
var crank: Node3D
var control_tag: Label3D
var deck_tag: Label3D

func offset(k: int) -> float:
	return (k*2-1)*1.89

func support(k: int) -> Vector3:
	return DECK+at(offset(k),0.74)

func shelf(j: int) -> Vector3:
	return at((j%4-1.5)*7.19,27.13+j/4*5.31)

func pattern(j: int) -> int:
	# Exactly one opposite match per axle, plus a matching counterweight.
	if COUNT==8: return [0,1,2,1,2,0,1,1][j]
	return [0,1,2,1,0,2,2,0,1,0,2,1][j]

func weight(j: int) -> int:
	return 27+4*pattern(j)

func colour(j: int) -> String:
	return [RED,SEA,GOLD][pattern(j)]

func dial_stock(k: int) -> Vector3:
	return at((-1 if k<pairs_needed/2 else 1)*(4.43+3.86*(k%(pairs_needed/2))),-36.32)

func base(k: int) -> Vector3:
	return at((-1 if k<pairs_needed/2 else 1)*13.34,-4.75+5.27*(k%(pairs_needed/2)))

func loaded(k: int) -> bool:
	for j in range(COUNT*2,goods.size()):
		if state[j]==FIXED and slot[j]==k:
			return true
	return false

func notch(k: int) -> int:
	return (k*3+1+int(alt))%4

func engaged() -> int:
	return posmod(-roundi(phase/DELTA),COUNT)

func fixed_at(k: int) -> bool:
	var j := paired[k]
	return j>=0 and int(amount[j])%4==3 and int(amount[j])/4==notch(k)

func balanced(k: int) -> bool:
	var a := paired[k]
	var b := paired[(k+pairs_needed)%COUNT]
	return a>=0 and b>=0 and pattern(a)==pattern(b)

func fixture(k: int) -> Vector3:
	var turn := k*DELTA
	return at(sin(turn)*RADIUS,cos(turn)*RADIUS) if alt else at(sin(turn)*RADIUS,0,-cos(turn)*RADIUS)

func setup():
	if game.light_order:
		COUNT = 8
		pairs_needed = COUNT/2
		DELTA = TAU/COUNT
	await build_land(26,44,"e3bc8f" if not alt else "d9a999","town")
	if discarded: return
	controls = "F 부품·레버   Q 축·잠금   G 핀·시험   E 높이   R 복구   N 지도"
	pad(at(0,2.21),22.73,11.3,"b7846f")
	pad(at(0,32.58),32.77,15.56,"a87960")
	marker(at(-15.37,25.77),"부품 창고",SEA)
	pad(SALVAGE,4.31,4.19,"927164")
	marker(SALVAGE+at(1.89,-2.13),"헌 부품",IRON)
	marker(at(-14.37,0),"별사탕" if alt else "노을바퀴",RED)
	for side in [-1,1]:
		if slice_until and await build_pause(): return
		fence(at(side*16.63,-25),at(side*16.63,12.33),OAT)
		for k in 5:
			var pos := at(side*20.17,11-k*8.21)
			shack(pos,-side*PI/2,OAT,PALETTE[(k+2)%6])
			for n in 4:
				var pt := pos+at(side*(-2.42-0.42*sin(k+n)),cos(n*2),1.59+n*0.32)
				post(land,pt,0.023,3.66,PLANK)
				orb(land,pt+Vector3.UP*1.83,Vector3(0.92,1.16,0.96),PALETTE[(n+k)%6])
		for i in 3:
			fence(at(side*(8.37+i*3.8),11.57),at(side*(8.37+i*3.8),17.29),RED if i%2 else OAT)
	pad(DECK+at(0,0.63),5.71,2.82,"78586e",GOLD)
	deck_tag = sign_at(self,DECK+at(0,0.21,3.74),"",INK,0.0077)
	for k in 2:
		var pt := support(k)
		post(land,pt+Vector3.UP*0.12,0.53,0.24,INK)
		fixes.append(post(self,pt+Vector3.UP*0.269,0.42,0.13,GOLD))
		pupils.append(sign_at(self,pt+Vector3.UP*0.92,"",INK,0.0054))
	post(land,CONTROL+Vector3.UP*0.46,0.53,0.92,IRON)
	post(land,CONTROL+Vector3.UP*0.98,0.64,0.25,GOLD)
	crank = group(CONTROL+Vector3.UP*1.15)
	post(crank,Vector3.UP*0.22,0.072,0.48,INK)
	orb(crank,Vector3.UP*0.53,Vector3.ONE*0.37,RED)
	control_tag = sign_at(self,CONTROL+Vector3.UP*2.12,"",INK,0.0065)
	pins.append([CONTROL,"레버",GOLD])
	paired.resize(COUNT)
	paired.fill(-1)
	attraction()
	for i in COUNT:
		if slice_until and await build_pause(): return
		var j := item(shelf(i),Vector3(2.09,0.93,0.9),weight(i),"","%d kg"%weight(i),RACK)
		var part: Node3D = skin[j]
		box(part,Vector3.DOWN*0.24,Vector3(2.06,0.41,0.93),colour(i),0.13)
		box(part,at(0,-0.29,0.135),Vector3(2.07,0.69,0.34),colour(i),0.114)
		for k in [-1,1]:
			box(part,at(k*0.93,0),Vector3(0.144,0.72,0.93),OAT)
			if alt:
				orb(part,at(k*0.51,0,0.24),Vector3(0.73,0.49,0.72),OAT)
	for i in COUNT:
		var j := item(DECK+at(0,1.05),Vector3(1.04,0.51,0.69),16.1,IRON,"헌 부품",STOWED)
		for k in [-1,1]:
			box(skin[j],at(k*0.37,0),Vector3(0.141,0.59,0.78),"77503c")
	for i in pairs_needed:
		if slice_until and await build_pause(): return
		pad(base(i),2.42,2.61,"86646c")
		var stock := dial_stock(i)
		var u := item(stock,Vector3(0.92,1.22,0.93),23.81,"","장식축" if alt else "균형추",RACK)
		post(skin[u],Vector3.ZERO,0.46,0.96,colour(i))
		for k in [-1,1]:
			post(skin[u],Vector3.UP*k*0.48,0.49,0.18,GOLD)
		post(skin[u],Vector3.ZERO,0.47,0.23,OAT)
		if alt:
			orb(skin[u],Vector3.UP*0.58,Vector3.ONE*0.56,colour(i))
		var stamp := sign_at(self,base(i)+Vector3.UP*1.69,"",INK,0.006)
		balances.append(stamp)
		post(land,base(i)+Vector3.UP*0.146,0.68,0.25,IRON)
	pad(at(0,-36.6),29.83,4.28,"b97961")
	marker(at(0,-37.43),"축 창고" if alt else "추 창고",SEA)
	pair_start(at(0,8.36),1.92)
	progress(0,COUNT*3+pairs_needed+1)

func attraction():
	var axle := DECK+(at(0,-RADIUS,1.64) if alt else Vector3.UP*(1.76+RADIUS))
	rotor = group(axle)
	if not alt:
		for k in [-1,1]:
			for z in [-1,1]:
				var column := cord(land,SEA,0.56)
				stretch(column,axle+at(0,0.91*z),at(5.83*k,-2.51+1.23*z))
		block(at(0,-3.58,0.46),Vector3(14.41,0.91,0.89),SEA)
		for k in [-1,1]:
			post(rotor,Vector3.BACK*1.51*k,1.55,0.58,RED).rotation.x = PI/2
			post(rotor,Vector3.BACK*1.84*k,1.24,0.23,OAT).rotation.x = PI/2
			post(rotor,Vector3.BACK*2.02*k,1.02,0.21,GOLD).rotation.x = PI/2
		sign_at(self,axle+Vector3.BACK*2.21,"HUNNY",RED,0.0085)
	else:
		post(land,axle+Vector3.DOWN*1.77,9.81,0.35,"906358")
		block(axle+Vector3.UP*0.49,Vector3(3.17,4.25,3.16),SEA)
		post(rotor,Vector3.UP*1.31,2.38,5.41,GOLD)
		post(rotor,Vector3.UP*3.62,9.97,0.56,RED)
		post(rotor,Vector3.UP*4.02,9.17,0.36,OAT)
		for k in 8:
			post(rotor,Vector3.UP*(4.32+0.37*k),8.81-k*1.08,0.43,GOLD if k%2 else RED)
		orb(rotor,Vector3.UP*7.68,Vector3.ONE*1.37,GOLD)
		for k in 24:
			var angle := TAU*k/24
			var pt := at(sin(angle)*9.69,cos(angle)*9.69,3.49)
			orb(rotor,pt,Vector3(2.71,1.63,0.93),OAT if k%2 else RED).rotation.y = angle
			orb(rotor,pt+Vector3.DOWN*0.63,Vector3.ONE*0.49,GOLD)
	for i in COUNT:
		var pos := fixture(i)
		var edge := fixture((i+1)%COUNT)
		if alt:
			post(rotor,pos+Vector3.UP*0.87,0.132,4.86,GOLD)
		else:
			for z in [-1,1]:
				var back: Vector3 = Vector3.BACK*z*1.03
				var rod := cord(rotor,GOLD if i%2==0 else "e89464",0.154)
				stretch(rod,back,pos+back)
				stretch(cord(rotor,RED,0.253),pos+back,edge+back)
				for k in 4:
					orb(rotor,pos.lerp(edge,k*0.25)+back*1.12,Vector3.ONE*0.23,OAT)
			post(rotor,pos,0.126,2.64,IRON).rotation.x = PI/2
		var cabin := group()
		suspended.append(cabin)
		var panel := group(Vector3.ZERO,cabin)
		shells.append(panel)
		var parts := []
		stripes.append(parts)
		if not alt:
			for s in [-1,1]:
				for t in [-1,1]:
					post(cabin,at(s*0.986,t*0.753,-0.58),0.061,1.52,IRON)
			box(cabin,Vector3.UP*0.26,Vector3(2.49,0.26,1.94),OAT,0.116)
			parts.append(box(panel,Vector3.UP*0.376,Vector3(2.38,0.19,1.85),RED,0.089))
			parts.append(box(panel,Vector3.DOWN*1.13,Vector3(2.29,0.631,1.72),RED,0.13))
			box(panel,Vector3.DOWN*0.82,Vector3(2.36,0.123,1.79),OAT,0.051)
			post(panel,at(0,0.861,-1.09),0.23,0.17,GOLD).rotation.x = PI/2
			box(panel,at(0,-0.727,-0.49),Vector3(1.84,0.74,0.143),SEA)
		else:
			orb(panel,Vector3.DOWN*0.33,Vector3(2.07,1.13,1.09),OAT)
			parts.append(orb(panel,Vector3.UP*0.09,Vector3(0.97,0.56,1.14),RED))
			parts.append(orb(panel,at(-1.07,0,-0.47),Vector3(0.56,0.98,0.66),RED))
			orb(panel,at(0.79,0,0.19),Vector3(0.58,1.39,0.77),OAT).rotation.z = -0.28
			orb(panel,at(1.098,0,0.68),Vector3(1.04,0.66,0.73),OAT)
			for k in [-1,1]:
				orb(panel,at(1.12,0.36*k,0.72),Vector3(0.137,0.18,0.085),INK)
				orb(panel,at(0.79,0.22*k,0.97),Vector3(0.19,0.48,0.19),OAT)
				for t in [-1,1]:
					orb(panel,at(t*0.57,k*0.33,-0.96),Vector3(0.31,0.84,0.31),OAT).rotation.z = t*0.31
					parts.append(orb(panel,at(t*0.69,k*0.33,-1.24),Vector3(0.37,0.37,0.39),RED))
			for k in 5:
				parts.append(orb(panel,at(0.75-0.058*k,0,0.9-0.161*k),Vector3(0.44,0.43,0.6),RED))
		tags.append(sign_at(cabin,at(0,1.024,1.3 if alt else 0.94),"",INK,0.006))

func needs_clearance() -> bool:
	for pn in 2:
		if alt:
			var d := distance(here(pn),rotor.position)
			if absf(d-RADIUS)<1.78:
				return true
		elif absf(here(pn).z-DECK.z)<1.39 and absf(here(pn).x)<6.16:
			return true
	return false

func dial(pn: int):
	if trial:
		return
	if locked:
		if not needs_clearance():
			locked = false
			latch(pn)
	elif absf(angular)<0.245 and absf(wrapf(phase,-DELTA/2,DELTA/2))<0.086:
		locked = true
		angular = 0
		phase = snappedf(phase,DELTA)
		latch(pn)

func ready_for_test() -> bool:
	for k in COUNT:
		if state[COUNT+k]!=FIXED or not fixed_at(k) or not balanced(k) or not loaded(k%pairs_needed):
			return false
	return true

func walk_override(pn: int,_dt: float) -> bool:
	if driver!=pn:
		return false
	game.hit[pn] = maxf(0,game.hit[pn]-_dt)
	game.punch[pn] = maxf(0,game.punch[pn]-_dt)
	actor(pn).rotation.y = PI
	actor(pn).velocity = Vector3.ZERO
	return true

func unhold(pn: int):
	if pn==driver:
		driver = -1
	super.unhold(pn)

func recover(pn: int):
	if driver==pn:
		driver = -1
		return
	super.recover(pn)

func drop(pn: int,j: int) -> bool:
	if j>=COUNT*2:
		for i in pairs_needed:
			if distance(goods[j].position,base(i))>1.71 or not balanced(i) or loaded(i):
				continue
			if pattern(j-COUNT*2)!=pattern(paired[i]):
				continue
			pin(j,FIXED,Transform3D(Basis.IDENTITY,base(i)+Vector3.UP*0.88))
			slot[j] = i
			latch(pn)
			return true
		return false
	if j>=COUNT:
		if distance(goods[j].position,SALVAGE)<2.38:
			var k := j-COUNT
			var loc := SALVAGE+at(k%3*1.17-1.17,k/3*0.93-1.38,0.38)
			pin(j,FIXED,Transform3D(Basis.IDENTITY,loc))
			latch(pn)
			return true
		return false
	var k := engaged()
	var origin := goods[j].position
	if locked and state[COUNT+k]!=STOWED and paired[k]<0 and distance(origin,DECK)<2.14 and absf(goods[j].basis.x.x)>0.82:
		paired[k] = j
		amount[j] = 0
		store(j)
		latch(pn)
		return true
	return false

func custom(pn: int,key: String) -> bool:
	# The paid attraction no longer steps. A late click must not pin
	# a worker to its crank or unlock the restored seats afterwards.
	if game.finished or hand[pn]>=0:
		return false
	if driver==pn:
		if key in ["grab","ride"]:
			driver = -1
		elif key=="strap":
			dial(pn)
		elif key=="punch" and locked and ready_for_test() and not needs_clearance():
			trial = true
			locked = false
			lap = 0.0
			latch(pn)
		return true
	if key=="grab" and driver<0 and distance(CONTROL,here(pn))<1.69:
		game.pulling = [false,false]
		driver = pn
		latch(pn)
		return true
	if not locked or key not in ["strap","punch"]:
		return false
	var k := engaged()
	var old := k+COUNT
	var j := paired[k]
	var peg := int(here(pn).x>0)
	if distance(support(peg),here(pn))>1.43:
		return false
	if key=="strap" and j>=0:
		if fixed_at(k):
			paired[k] = -1
			for u in range(COUNT*2,goods.size()):
				if slot[u]==k%pairs_needed:
					pin(u,RACK,goods[u].transform)
			pin(j,RACK,Transform3D(Basis.IDENTITY,DECK+at(0,1.04,0.56)))
			amount[j] = 0
		else:
			amount[j] = ((int(amount[j])/4+1)%4)*4
		latch(pn)
		return true
	if key=="punch":
		if state[old]==STOWED:
			amount[old] = int(amount[old])|(1<<peg)
			if int(amount[old])==3:
				return_item(old)
		elif j>=0 and int(amount[j])/4==notch(k):
			var other := 1-pn
			if distance(support(1-peg),here(other))<1.58 and game.acting[other] and hand[other]<0:
				amount[j] = int(amount[j])|(1<<peg)
		game.punch[pn] = 0.38
		latch(pn)
		return true
	return false

func hand_point(pn: int,k: int) -> Vector3:
	if driver==pn:
		return Space.point(self,crank,at(0.14*(2*k-1),0,0.43))
	if game.acting[pn] and hand[pn]<0:
		var where := support(int(here(pn).x>0))
		if distance(here(pn),where)<1.56:
			return where+at(-signf(where.x)*0.706,0.22*k-0.09,0.81)
	return super.hand_point(pn,k)

func step(dt: float):
	if not locked:
		var target := 0.0
		if trial:
			target = 0.46 if alt else 0.356
		elif driver>=0:
			target = game.motion[driver].x*(0.83 if alt else 0.68)
		if needs_clearance():
			angular = 0.0
		else:
			angular = move_toward(angular,target,dt*(1.19 if is_zero_approx(target) else 0.83))
		var delta := angular*dt
		phase = wrapf(phase+delta,-PI,PI)
		if trial:
			lap += delta
			if lap>=TAU:
				phase = snappedf(phase,DELTA)
				locked = true
				trial = false
				angular = 0
				driver = -1
	var done := 0
	for k in COUNT:
		done += int(fixed_at(k))+int(balanced(k))+int(state[k+COUNT]==FIXED)
	for n in pairs_needed:
		done += int(loaded(n))
	progress(done+int(lap>=TAU),COUNT*3+pairs_needed+1)

func arm_hint(k: int) -> String:
	var id := paired[k]
	if id<0:
		return "빈칸" if state[k+COUNT]!=STOWED else "분리"
	if fixed_at(k):
		return "✓" if balanced(k) else "반대편"
	return "◆".repeat(int(amount[id])/4+1)+"  /  "+"◆".repeat(notch(k)+1)

func refresh():
	if alt:
		rotor.rotation.y = phase
	else:
		rotor.rotation.z = phase
	var k := engaged()
	for i in COUNT:
		var cabin: Node3D = suspended[i]
		var j := paired[i]
		cabin.position = Space.point(self,rotor,fixture(i))
		var turn := phase+DELTA*i
		if alt:
			cabin.position.y += sin(turn*3.0)*0.292
			cabin.rotation.y = turn
		else:
			cabin.rotation.z = 0.28*angular*sin(turn)+0.056*sin(game.elapsed*2.37+i)
		shells[i].visible = j>=0 or state[COUNT+i]==STOWED
		var tone := colour(j) if j>=0 else "9c7965"
		for node in stripes[i]:
			node.material_override = game.paint(tone)
		tags[i].text = ("%02d "%(i+1))+(("%d kg"%weight(j)) if j>=0 else "×" if shells[i].visible else "○")
		tags[i].outline_modulate = Color(SEA if balanced(i) else INK)
		tags[i].visible = not trial and (alt or cabin.position.y<6.17 or driver>=0)
	for peg in 2:
		var index := paired[k] if paired[k]>=0 else k+COUNT
		var done := bool(int(amount[index])&(1<<peg))
		fixes[peg].material_override = game.paint(SEA if done else GOLD)
		var p := 0 if distance(here(0),support(peg))<distance(here(1),support(peg)) else 1
		var active: bool = distance(here(p),support(peg))<1.58 and game.acting[p]
		pupils[peg].text = ("✓" if done else "●" if active else "○") if locked else ""
	for n in pairs_needed:
		var fit := balanced(n)
		var column: Label3D = balances[n]
		column.text = "✓" if loaded(n) else ("%02d + %02d"%[n+1,n+1+pairs_needed] if fit else "○")
		column.outline_modulate = Color(colour(paired[n]) if fit else INK)
	crank.rotation.z = angular*0.84
	var opposite := paired[(k+pairs_needed)%COUNT]
	var text := "반대편  %d kg"%weight(opposite) if opposite>=0 else ""
	deck_tag.text = ("%02d  "%(k+1))+arm_hint(k)+"   "+text if locked else ""
	var delta := wrapf(phase,-DELTA/2,DELTA/2)
	var mid := "●" if absf(delta)<0.086 else ("◀" if delta>0 else "▶")
	control_tag.text = ("잠금" if locked else "정지 구역" if needs_clearance() else mid+" %02d"%(k+1)) if not trial else "시험  %d%%"%int(lap*100/TAU)
	control_tag.outline_modulate = Color(SEA if locked else RED)

func keys(pn: int) -> String:
	if pn==driver:
		return "A·D 회전   Q 잠금   F 놓기   G 시험   V 시점"
	return super.keys(pn)

func tally(pn: int) -> String:
	if pn==driver and not trial:
		var delta := wrapf(phase,-DELTA/2,DELTA/2)
		var msg := "잠금" if locked else "발판" if needs_clearance() else "●" if absf(delta)<0.086 else "◀" if delta>0 else "▶"
		return "회전축 %02d     %s"%[engaged()+1,msg]
	var fitted := 0
	var pairs := 0
	var mounted := 0
	for i in COUNT:
		fitted += int(fixed_at(i))
		pairs += int(balanced(i))
	for i in pairs_needed:
		mounted += int(loaded(i))
	return "고정 %d/%d   균형 %d/%d   회수 %d/%d   %s %d/%d   시험 %d%%"%[fitted,COUNT,pairs/2,pairs_needed,state.count(FIXED)-mounted,COUNT,"축" if alt else "추",mounted,pairs_needed,mini(100,int(lap*100/TAU))]

func pack_extra(f: PackedFloat32Array):
	f.append_array([int(locked),int(trial),lap,phase,angular,driver])
	for v in paired:
		f.append(v)

func restore_extra(f: PackedFloat32Array,k: int):
	locked = bool(f[k])
	trial = bool(f[k+1])
	lap = f[k+2]
	phase = f[k+3]
	angular = f[k+4]
	driver = -1 if game.finished else clampi(int(f[k+5]),-1,1)
	for i in COUNT:
		paired[i] = clampi(int(f[k+6+i]),-1,COUNT-1)
