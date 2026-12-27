extends "res://village/festival.gd"
## No lease, countdown to the next season or forced camera changes.
## Temporary rounds use the room authority. A successful outing leaves
## a permanent shared stamp even if it was played out of season.

func local_action(p: int,key: String) -> String:
	if key!="grab": return ""
	var i := closest(p)
	return "go/%d/%d"%[i,level[i]] if i>=0 else ""

func strength() -> float:
	return .5-.5*cos(charge*2.7)

func cue(p: int) -> String:
	var i := closest(p)
	if i<0: return ""
	var a: int = level[i]
	var info: String = HIT[i]
	if a==8: return NAMES[i]+"   ·   "+("도장  ✓" if i>=SOUTH else "완성  ✓")
	match i:
		ICE:
			info = ["돌 놓기","밀기  %d%%"%roundi(strength()*100.),"이동 중","다시 놓기"][a]
		BODY:
			if a: return "눈덩이를 굴려요   ·   %d%%"%roundi(snow*100.)
		BUNCH,TREE,FLOOD,MARKET: info += "   %d / 3"%count3(a)
		VOW:
			if a: info = "약속 취소" if a==p+1 else "반지 받기"
		VOLLEY:
			if a: info = "공 넘기기   %d / 3"%size0
		BUCKET: info += "  %d%%"%roundi(water*100.)
		CHESTNUT:
			if a: info = "꺼내기  ·  "+("덜 익었어요" if remaining[i]>3.32 else "노릇노릇" if remaining[i]>1.22 else "앗, 뜨거워!")
		FRUIT:
			if a: return "사과가 떨어져요   ·   %d / 3"%tries
		LUNCH:
			if a: info = "나눠 먹기"
	if i==ICE and a==2: return NAMES[i]+"   ·   "+info
	return NAMES[i]+"   ·   왼쪽 클릭  "+info

func act(p: int,a: PackedStringArray):
	if a.size()!=3 or a[0]!="go" or not a[1].is_valid_int() or not a[2].is_valid_int(): return
	var i := int(a[1])
	if i<0 or i>=COUNT or closest(p)!=i or cooldown[p]>.0: return
	var status: int = level[i]
	if status==8:
		if i>=SOUTH: say(p,GUIDE[i])
		return
	# Progress at independent ornaments and ball contacts may cross in flight.
	if int(a[2])!=status and i not in [BUNCH,TREE,FLOOD,MARKET,BUCKET,VOW]: return
	cooldown[p] = .19
	var at := pos(p,i)
	match i:
		ICE:
			if status in [0,3]:
				charge = 0.
				level[i] = 1
				stone = home
				remaining[i] = 32.
			elif status==1:
				swing = p
				glide = Vector2(-clampf(at.x,-2.,2.)*.249,-1.).normalized()*(3.4+4.3*strength())
				level[i] = 2
				remaining[i] = 8.
		BODY:
			if status==0:
				snow = 0.
				level[i] = 1
				rolling.fill(Vector2.INF)
				remaining[i] = 90.
		BUNCH,TREE,FLOOD,MARKET:
			var j := choice(i,at)
			if j<0:
				say(p,GUIDE[i])
				return
			if status&(1<<j): return
			level[i] |= 1<<j
			remaining[i] = 150.
			if i==MARKET: say(p,["단호박 수프","밤 양갱","달콤한 군고구마"][j])
			if level[i]==7: effect(p,i,18.)
		LUNCH:
			if status==0:
				level[i] = 1
				remaining[i] = 45.
				say(p,"샌드위치 반쪽을 남겨 뒀어요.")
			else: effect(p,i)
		VOW:
			if status==p+1:
				if int(a[2])!=status: return
				level[i] = 0
				remaining[i] = 0.
			elif status:
				if closest(1-p)!=VOW or int(a[2])!=status:
					say(p,"나란히 서서 서로의 반지를 받아 주세요.")
					return
				effect(p,i,26.)
				game.life.broadcast("오늘부터 매년 이 꽃이 피면 여기서 만나자!")
			else:
				level[i] = p+1
				remaining[i] = 70.
				game.life.broadcast(game.CREW[p]+"가 꽃길에서 반지를 건넸어요.")
		VOLLEY:
			if not status:
				size0 = 0.
				level[i] = 1
				ball = Vector3(clampf(at.x,-3.,3.),1.22,clampf(at.y,2.,5.6))
			elif momentum.z<=0. or ball.y>2.34 or Vector2(ball.x,ball.z).distance_to(at)>2.25: return
			else: size0 += 1.
			remaining[i] = 21.
			# Rebound off the backboard. An off-centre hit changes the spin.
			momentum = Vector3(clampf((ball.x-at.x)*1.67-ball.x*.26,-3.6,3.6)+.92*sin(1.35+size0*3.1),5.89,-(ball.z+4.45)*1.601)
			swing = p
			if size0>=3.: effect(p,i)
		BUCKET:
			water = minf(1.,water+.216)
			level[i] = 1
			remaining[i] = 11.
			if water>=.99: effect(p,i,5.)
		CHESTNUT:
			if status==0:
				level[i] = 1
				remaining[i] = 5.76
			elif remaining[i]>1.22 and remaining[i]<3.32: effect(p,i)
			else:
				say(p,"조금 덜 익었어요." if remaining[i]>=3.32 else "껍질만 새까매졌어요.")
				reset(i)
		FRUIT:
			if status>0: return
			level[i] = 1
			remaining[i] = 65.
			tries = 0
			next_drop()
		_: effect(p,i,23.)
	dirty = true

func next_drop():
	drop = 2.24
	apple = Vector2([-3.23,2.86,-1.71,3.32][(tries+points[FRUIT])%4],1.21*sin(float(tries*2+1)))

func reset(i: int):
	level[i] = 0
	remaining[i] = 0.
	match i:
		ICE:
			stone = home
			glide = Vector2.ZERO
		BODY: snow = 0.
		FRUIT: tries = 0
		BUCKET: water = 0.
		VOLLEY:
			ball = Vector3.ZERO
			momentum = Vector3.ZERO
			size0 = 0.
	dirty = true

func ice_step(dt: float):
	if level[ICE]==1:
		charge = fposmod(charge+dt,TAU/2.7)
	elif level[ICE]==2:
		var slowed := glide.move_toward(Vector2.ZERO,dt*1.842)
		stone += (glide+slowed)*(.5*dt)
		glide = slowed
		if absf(stone.x)>3.73:
			stone.x = signf(stone.x)*3.73
			glide.x *= -.623
		if stone.y< -6.62:
			stone.y = -6.62
			glide.y *= -.44
		if glide.length()<.04:
			if authority() and swing>=0:
				if stone.distance_to(Vector2(0,-4.85))<=1.44:
					effect(swing,ICE,6.52)
				else:
					level[ICE] = 3
					remaining[ICE] = 7.
					say(swing,"원에서 %.1f m   ·   다시 한 번?"%stone.distance_to(Vector2(0,-4.85)))
					dirty = true

func volley_step(dt: float):
	if level[VOLLEY]!=1: return
	momentum.y -= 9.81*dt
	ball += momentum*dt
	if ball.z< -4.45:
		momentum.z = absf(momentum.z)
		ball.z = -8.9-ball.z
	if absf(ball.x)>4.18:
		ball.x = signf(ball.x)*4.17
		momentum.x *= -.88
	if ball.y<.21 or ball.z>8.:
		if authority():
			say(swing,"다음 공은 조금 더 일찍 받아 봐요.")
			reset(VOLLEY)
		else:
			momentum = Vector3.ZERO
			ball.y = .21

func active_rounds(dt: float,host: bool):
	if level[ICE] in [1,2]: ice_step(dt)
	if level[VOLLEY]==1: volley_step(dt)
	if level[BUCKET]==1: water = maxf(0.,water-dt*.134)
	if level[FRUIT]==1:
		drop = maxf(0.,drop-dt)
		if host and drop<=.0:
			for p in 2:
				if closest(p)==FRUIT and pos(p,FRUIT).distance_to(apple)<1.77:
					tries += 1
					if tries>=3: effect(p,FRUIT)
					break
			next_drop()
			dirty = true
	if host:
		if level[BODY]==1:
			for p in 2:
				if closest(p)!=BODY:
					rolling[p] = Vector2.INF
					continue
				var q := here(p)
				var distance: float = rolling[p].distance_to(q) if rolling[p].is_finite() else 0.
				rolling[p] = q
				if distance>dt*12.+.09: continue
				snow = minf(1.,snow+distance*.068)
				if snow>=1.:
					effect(p,BODY,18.)
					break
		if level[VOW] in [1,2] and closest(level[VOW]-1)!=VOW: reset(VOW)

func advance(dt: float):
	if places.size()!=COUNT or not is_instance_valid(area): return
	var host := authority()
	streaming -= dt
	active_at += dt
	if streaming<=0.:
		streaming = .165
		view.stream(self)
	if cooldown[0]>0.: cooldown[0] -= dt
	if cooldown[1]>0.: cooldown[1] -= dt
	for i in COUNT:
		if not level[i]: continue
		remaining[i] = maxf(0.,remaining[i]-dt)
		if host and remaining[i]<=0.: reset(i)
	active_rounds(dt,host)
	if host:
		var frequent: bool = level[ICE] in [1,2] or level[VOLLEY]==1
		var periodic: bool = level[BODY]==1 or level[FRUIT]==1 or level[CHESTNUT]==1
		beat -= dt
		if dirty or (beat<=0. and (frequent or periodic)):
			send()
			beat = .217 if frequent else .61
			dirty = false
	if not view.loaded.is_empty(): view.animate(self,dt)

func pack() -> Dictionary:
	if level.size()!=COUNT: return {}
	var data := [charge,stone.x,stone.y,glide.x,glide.y,snow,
		ball.x,ball.y,ball.z,momentum.x,momentum.y,momentum.z,water,size0,apple.x,apple.y,drop]
	var ms := []
	for v in remaining: ms.append(roundi(v*1000.))
	for i in data.size(): data[i] = roundi(data[i]*1000.)
	return {"act":level.duplicate(),"ms":ms,"wins":points.duplicate(),"motion":data,"n":tries}

func read(v: Dictionary):
	if not ints(v.get("act"),COUNT,0,8) or not ints(v.get("ms"),COUNT,0,151000) or not ints(v.get("wins"),COUNT,0,9999): return
	if not ints(v.get("motion"),17,-60000,60000) or not number(v.get("n"),0,3): return
	var steps := to_ints(v.act)
	if steps[ICE] not in [0,1,2,3,8] or steps[VOW] not in [0,1,2,8]: return
	var state: Array = v.motion.map(func(k): return .001*k)
	if level.is_empty(): begin()
	level = steps
	points = to_ints(v.wins)
	for i in COUNT: remaining[i] = v.ms[i]*.001
	charge = state[0]
	stone = Vector2(state[1],state[2])
	glide = Vector2(state[3],state[4])
	snow = clampf(state[5],0.,1.)
	ball = Vector3(state[6],state[7],state[8])
	momentum = Vector3(state[9],state[10],state[11])
	water = clampf(state[12],0.,1.)
	size0 = state[13]
	apple = Vector2(state[14],state[15])
	drop = state[16]
	tries = int(v.n)
