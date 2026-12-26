extends "res://tests/showcase.gd"
## One six-second take per model. Only the starting scene and props are staged.
const IDS = [25,1,3,4,0,2,7,8,9,10,11,12,5,6,13,14,15,16,17,18,19,20,21,22,23,24]
const TASK = ["앞유리 와이퍼","짐칸 문 열기","팔레트 들어 올리기","굴착 · 버킷 말기와 선회","해치 열기","리프트 내리기","뒷문 열기","트레일러 분리와 제설판","방향 전환","발로 밀기","회전날 내리기","부두 출항","붐 연장과 선회","경사판과 윈치","사다리 상승과 연장","작업대 올리기","버킷 들기와 기울이기","적재함 기울이기","슈트 회전과 배출","방수포 조준과 분사","브러시 회전","다짐과 진동","블레이드 각도 조절","집게로 들어 올리기","드릴 회전과 굴착","들어 올려 압축하기"]
var k: int
var moving := 0.0
var load_id := -1

func start():
	super.start()
	g.started = true

func prepare():
	k = IDS[sequence]
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.acting = [false,false]
	load_id = -1
	if k==25:
		scene(0)
		r = g.truck
		g.driver = 0
		g.seat = [true,true]
		check(g.starter_model!=null and g.starter_model.panels.size()>0,"starter")
	elif k in [3,4]:
		machine(40,k)
		if k==4:
			# Leave a short approach to the rock at the test yard.
			r.translate_object_local(Vector3(0,0,1.72))
			r.force_update_transform()
			r.target_pose = r.transform
			g.site.reseat()
	elif k==12:
		scene(34)
		g.site.holes[0] = 63
		g.site.gauge[0] = 0.0
		g.site.stable[0] = g.site.LEVEL
		r = g.site.rigs[0]
	else:
		# Each demonstration begins with the same traffic and lanes. Cars
		# from the previous take must not conceal the next moving attachment.
		scene(41)
		g.site.bring_out(0,k)
		r = g.site.rigs[g.site.Fleet.FIRST]
		r.transform = Transform3D(Basis(Vector3.UP,-PI/2),Vector3(28,0,-12))
		r.target_pose = r.transform
		r.force_update_transform()
		if k==8:
			r.trailer_yaw = r.rotation.y
			r.trail.rotation.y = r.rotation.y
			r.trail.position = r.trailer_center()
		if k==16:
			g.site.mount_item(r,0,0)
		if k in [15,22,24]:
			for j in g.site.goods.size():
				if g.site.can_grip(r,j) and g.site.state[j] in [g.site.LOOSE,g.site.RACK,g.site.RESTING]:
					load_id = j
					break
	if k!=25:
		check((r.pickup!=null if k==1 else r.fleet_model!=null) and r.kind==k,"GLB "+str(k))
	if k not in [3,4,25]:
		place(21,-6)
		if k==10:
			r.rider = 0
		else:
			r.pilot = 0
			if r.two_seats():
				r.rider = 1
		g.site.reseat()
	here = r.position
	moving = 0
	caption.show()
	line.text = "%02d / 26     %s   ·   %s"%[sequence+1,"기본 이사 트럭" if k==25 else r.NAMES[k],TASK[sequence]]
	caption.size.x = 42+line.get_minimum_size().x

func operate():
	var t := frame
	g.motion[0] = Vector2.UP if t<91 else Vector2.ZERO
	g.acting[0] = false
	if k==25:
		if t in [30,45]:
			g.decide(0,"dash/%d/-1/1/wipe"%g.round_id)
		return
	if k==3:
		input("fork")
		if t>=252 and t<=316:
			g.motion[0] = Vector2(-0.13,0.63)
		return
	if k==4:
		if t<63:
			g.motion[0] = Vector2.UP
		elif t<98:
			g.motion[0] = Vector2.ZERO
		else:
			if t==98:
				g.act(0,"strap")
			frame -= 98
			input("digger")
			frame = t
		return
	if k in [9,12,10,11,19,20,21]:
		g.motion[0] = Vector2(0.098 if t>95 and t<159 else 0.0,-0.61) if t<228 else Vector2.ZERO
		if k==10 and t in [2,64,120]:
			g.decide(0,"strap")
		if k in [11,19,20,21] and t==91:
			g.decide(0,"strap")
		if k in [20,21] and t==171:
			g.decide(0,"grab")
		return
	if t==186:
		g.decide(0,"strap")
	if t==0 and k in [15,22,24] and load_id>=0:
		var target: Vector3 = r.tool.tip_position()+Vector3.RIGHT*{15:6.89,22:7.73,24:7.5}[k]
		target.y = g.site.dims[load_id].y*0.5
		g.site.pin(load_id,g.site.RACK,Transform3D(Basis.IDENTITY,target))
	if k==22 and load_id>=0 and t>=91 and t<175:
		# Traffic can interrupt the roll-out of the truck. Approach the
		# actual crate with the throttle, allowing room to coast to a stop.
		var gap: float = (g.site.goods[load_id].position-r.tool.tip_position()).x
		if gap>.18+maxf(0.,r.speed)*absf(r.speed)/13.:
			g.motion[0].y = -clampf(gap*.22,.12,.85)
	if t==198 and k in [15,22,24]:
		g.decide(0,"grab")
		check(r.snare>=0,"grip "+str(k))
	if t==222 and k==8:
		g.decide(0,"strap")
	if t==246 and k==16:
		g.decide(0,"grab")
	if t==295 and k==24:
		g.decide(0,"punch")
	if t<201:
		return
	match k:
		5,13,14,15,16,22,24:
			g.motion[0] = Vector2.UP
			if k==13:
				g.acting[0] = t>271
			if k==15 and t>291:
				g.motion[0] = Vector2.LEFT
			if k in [5,22] and t>242:
				g.motion[0].x = 0.65
				g.acting[0] = k==5
		6,23:
			g.motion[0] = Vector2.DOWN
			g.acting[0] = k==23 or t>294
		17,18:
			g.motion[0] = Vector2(0.33 if t<278 else -0.48,0)
			g.acting[0] = true

func shoot():
	if k in [3,4]:
		frame_camera("fork" if k==3 else "digger",smoothstep(0,350,frame))
		return
	var t := smoothstep(95,214,frame)
	var rear := k in [0,1,2,7,8,5,6,13,16,17,22,23,24]
	var radius := 8.0 if k not in [7,9,10,11] else 4.55
	var center := Vector3(0,1.19,0)
	if k in [2,6,13,17,22,23]:
		center.y += 0.76
		radius += 1.35
	if k in [5,23]:
		center.y += 1.36
		radius += 2.17
	if k==8:
		center.z = 1.
		radius = 9.47
	if k==15:
		center.z = -1.36
		radius = 10.64
	if k in [2,17]:
		center.z += t*0.85
	if k in [13,14]:
		center.y += t*0.72
		radius += 1.54*t
	var angle := lerpf(-0.81,0.66 if rear else -0.49,t)
	if k in [13,14,16,22,5]:
		radius += t*4.5
		center.y += t*1.53
	if k in [5,6,8,13,17,22,23,24]:
		center.z += t*1.94
	if k in [5,22,23]:
		radius = maxf(radius,12.32)
		center.y = maxf(center.y,2.61)
		center.z += .77
	if k in [18,15,21,19]:
		center.z -= t*(3.5 if k==18 else 1.42)
		radius += t*(4.5 if k==18 else 0.9)
	view(r.to_global(center),r.basis*Vector3(cos(angle)*(-1 if k in [9,10,11,18,19,20,21] else 1),0.37+0.12*t,sin(angle))*radius)

func step():
	if out:
		return
	if sequence>=IDS.size():
		out = true
		g.sound.stop_all()
		if not errors:
			print("PASS all 26 fleet drives and equipment")
		quit(mini(1,errors))
		return
	if not frame:
		prepare()
	operate()
	g.tick(1.0/60)
	g.animate(1.0/60)
	g.sound.hear(g)
	shoot()
	moving = maxf(moving,r.position.distance_to(here))
	frame += 1
	total += 1
	if frame==360:
		print("take ",k," distance ",snappedf(moving,0.01)," ",[g.controls_cab.bits()] if k==25 else [r.operating,r.open,r.blade_down,r.height,r.reach,r.snare])
		check(moving>1.0,"drive "+str(k))
		match k:
			25: check(g.controls_cab.wipe==2,"wipers")
			0,1,2,7: check(r.open,"cargo")
			3: check(r.operating and r.snare==0 and r.height>1.1,"mast")
			4: check(r.operating and r.snare<0 and absf(r.yaw_arm)>0.5,"boom")
			8: check(r.blade_down and not r.attached,"plow")
			5,6: check(r.operating and r.reach>2.5,"extension")
			11,17,18,19,20,21,23: check(r.blade_down,"active "+str(k))
			13,14,15,16,22,24: check(r.operating and r.height>0.5,"lift "+str(k))
		sequence += 1
		frame = 0
