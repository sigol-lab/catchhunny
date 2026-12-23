extends "res://tests/drive_film.gd"
## Staged approach angles and spectator camera. Motion after the marks uses
## the same player inputs, vehicle sweeps and street contacts as the game.
const STEPS = preload("res://tests/drive_steps.gd")
const SCENES := [
	["street",312,"마을길     ·     멈추고 다시 출발하는 차"],
	["walker",220,"산책길     ·     어깨가 닿으면 잠깐 휘청"],
	["cab",255,"마주 오는 차     ·     뒤가 비었을 때만 후진"],
	["dog",302,"강아지     ·     쓰다듬고 안아 주기"]]
var s
var car
var walker
var dog
var shift := 0.
var saw := false
var petted := false

func start():
	if "--tour" not in g.args: g.args.append("--tour")
	super.start()

func person(i: int,p: Vector3,yaw: float):
	STEPS.stand(g,i,p)
	g.players[i].rotation.y = yaw
	g.players[i].velocity = Vector3.ZERO
	g.hit[i] = 0.

func stage(i: int,at: Vector2,velocity: float):
	s.contacts.users[i].retire()
	var sim = s.traffic
	sim.phase[i] = sim.paths[i].closest(at)
	sim.pace[i] = velocity
	sim.elapsed = 0.
	sim.locate(i)

func marks(key: String):
	scene(41)
	g.work_ui()
	g.hud.hide()
	g.room_ui.hide()
	g.minimap.hide()
	g.calendar.restore(473.+sequence*280.)
	s = g.site
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.acting = [false,false]
	car = s.contacts.users[0]
	walker = s.contacts.users[28]
	dog = s.pets.animals[0]
	saw = false
	shift = 0.
	caption.show()
	line.text = SCENES[sequence][2]
	caption.size.x = 44+line.get_minimum_size().x
	g.cam.fov = 43.
	match key:
		"street":
			person(0,Vector3(18.7,0,-10.28),-1.57)
			person(1,Vector3(19.9,0,-6.08),-2.7)
			stage(0,Vector2(9.4,-10.28),6.57)
		"walker":
			person(0,Vector3(-70.,0,-5.26),PI)
			person(1,Vector3(-67.29,0,-5.44),-2.5)
			stage(28,Vector2(-70,-7.),0.)
		"cab":
			r = s.rigs[3]
			var origin := Vector3(42.,0,-10.28)
			person(1,origin+Vector3(0,0,4.88),-3.08)
			stage(0,Vector2(origin.x,origin.z),0.)
			r.transform = Transform3D(Basis(Y,PI*.5),origin+X*8.91)
			s.Space.place_vehicle(r)
			r.update_gear()
			r.pilot = 0
			s.reseat()
			r.speed = 6.23
		"dog":
			person(0,Vector3(-70.,0,-1.19),PI)
			person(1,Vector3(-68.25,0,-2.87),-1.72)
			dog.pos = Vector2(-70.,-3.)
			dog.home = dog.pos
			dog.yaw = 0.
			dog.dir = Vector2.ZERO
			dog.left = 5.
			dog.pace = 0.
	print("Mark ",key," ",total," humans ",g.players[0].position," ",g.players[1].position)

func controls(key: String):
	g.motion[0] = Vector2.ZERO
	match key:
		"street":
			if frame>=85 and frame<142: g.motion[0] = Vector2.DOWN
		"walker":
			if frame>=5 and frame<39: g.motion[0] = Vector2.UP
			if frame>=62 and frame<92: g.motion[0] = Vector2(.75,.45)
		"cab":
			if frame<74 and not saw: g.motion[0] = Vector2.UP
		"dog":
			if frame>=19 and frame<44: g.motion[0] = Vector2.UP
			if frame==62: g.decide(0,"pet")
			if frame==122: g.decide(0,"liftpet")
			if frame>=139 and frame<187: g.motion[0] = Vector2(.35,.36)
			if frame==231: g.decide(0,"liftpet")

func follow(key: String,t: float):
	match key:
		"street":
			saw = saw or (frame>12 and s.traffic.pace[0]<.1)
			var x := clampf(car.position.x,12.,21.)
			view(Vector3(13.12+x*.31,.86,-8.67),Vector3(-3.8+2.1*t,4.6,-10.28))
		"walker":
			shift = maxf(shift,walker.lean.length())
			var center: Vector3 = g.players[0].position.lerp(walker.position,.63)
			center.y = .87
			view(center,Vector3(-4.28-.52*t,1.43,.47+1.30*t))
		"cab":
			saw = saw or (car.backing>0. and car.lean.length()>.05)
			var center: Vector3 = car.position.lerp(r.position,.512)
			center.y = .78
			view(center,Vector3(-2.92+4.3*t,3.8,-8.86))
		"dog":
			shift = maxf(shift,s.contacts.users[s.traffic.N].lean.length())
			petted = petted or s.pets.stroking[0]==0
			saw = saw or s.pets.carried[0]==0
			var center: Vector3 = g.players[0].position
			center.y = .86
			center.x += .36
			center.z -= .42
			var rot := smoothstep(.32,.8,t)
			view(center,Vector3(-4.22*cos(rot*1.98),1.24+.45*sin(t*PI),4.22*sin(rot*1.98-.12)))

func finish_scene(key: String):
	print("end ",key," seen ",saw," peak ",shift," positions ",g.players[0].position," and ",g.players[1].position)
	match key:
		"street": check(saw and car.position.x>19.5,"stop and restart "+str(car.position))
		"walker": check(shift>.06,"walked into a pedestrian")
		"cab": check(saw and car.position.x<41.,"bump then back "+str([r.position,car.position,r.speed]))
		"dog": check(shift>.06 and petted and saw and s.pets.carried[0]<0,"physical contact, lift and release "+str(dog.pos))

func step():
	if out: return
	if sequence>=SCENES.size():
		out = true
		g.sound.stop_all()
		g.online = false
		g.started = false
		g.queue_free()
		await process_frame
		await process_frame
		if not errors: print("PASS street film ",total," physics frames")
		quit(mini(1,errors))
		return
	var key: String = SCENES[sequence][0]
	var count: int = SCENES[sequence][1]
	if frame==0: marks(key)
	controls(key)
	g.calendar.advance(DT)
	g.tick(DT)
	g._process(DT)
	follow(key,float(frame)/count)
	if "--stills" in g.args and frame in [10,34,72,131,188,249]:
		still(key+"_"+str(frame))
	frame += 1
	total += 1
	if frame==count:
		finish_scene(key)
		sequence += 1
		frame = 0

func still(label: String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://.tests/streets_"+label+".jpg",.94)
