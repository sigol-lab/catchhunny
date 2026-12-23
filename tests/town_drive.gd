extends "res://tests/showcase.gd"
## Godot Movie Maker. Scripted inputs, 60 Hz physics, a camera operator and
## cuts between the plaza, two practice yards and the working warehouse.
const Pilot = preload("res://tests/live_split.gd")
const D = preload("res://tests/drive_steps.gd")
const SHOTS := [
	["cart",1014,"광장에서 출발","골프 카트"],
	["fork",267,"팔레트를 들어 올려요","지게차"],
	["digger",257,"버킷을 기울여 짐을 옮겨요","굴삭기"],
	["laddertruck",238,"한 명은 조종하고 한 명은 별을 켜요","사다리차"],
	["timber",224,"통나무를 집어서 반대편으로","집게차"],
	["dispatch",1110,"이사와 세차, 따로 출동하는 날","픽업트럭"],
	["river",573,"강변에서 집으로 돌아가는 길","전동 킥보드"],
	["hug",198,"저녁이 되면 광장에서 다시 만나요","Catch hunny"]]
var shot_id := 0
var pilot := [Pilot.new(),Pilot.new()]
var path := [0,0]
var badge: Panel
var name_tag: Label
var msg := ""

func start():
	super.start()
	caption.position = Vector2(32,625)
	caption.size.y = 61
	line.position = Vector2(36,0)
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge = g.panel(41,634,113,43)
	name_tag = g.label_at(badge,"",0,0,18,"fff9ea")
	name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	g.started = true
	# The recording has its own book. No user preferences, album or save.
	g.album.enabled = false
	g.sound.state = 0

func title(short_text: String,more: String):
	if msg==more:
		return
	msg = more
	name_tag.text = short_text
	badge.size.x = 27+name_tag.get_minimum_size().x
	badge.get_theme_stylebox("panel").bg_color = Color("27685d" if shot_id%2==0 else "b25432")
	name_tag.size = badge.size
	line.text = more
	line.size = Vector2(line.get_minimum_size().x,61)
	line.position.x = 27+badge.size.x
	caption.size.x = line.position.x+line.size.x+22
	caption.show()
	badge.show()

func start_take(key: String):
	g.ui.show()
	g.waybill.hide()
	g.village.parking = {}
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.acting = [false,false]
	g.my = 0
	print("Shot ",key," at ",total/60.0)
	if key=="cart":
		scene(41)
		place(0,5.8)
		r = g.site.rigs[0]
		g.decide(0,"pose/14")
		pilot[0].way = 0
	elif key=="dispatch":
		scene(41)
		for p in 2:
			var friend = g.site.residents[D.D.resident(3+p)]
			D.stand(g,p,friend.global_position+Vector3.BACK*1.675)
			g.decide(p,"take/"+str(3+p))
			pilot[p].way = 0
		check(g.roster.count(g)==2,"both residents")
		for p in 2:
			var slot = g if not p else g.roster.second
			park(p,slot.street().counter()-Vector3.BACK*0.86)
			g.players[p].rotation.y = 0.0
		path = [0,0]
	elif key=="river":
		g.roster.clear(g)
		scene(41)
		r = g.site.rigs[4]
		place(81.1,65.26,1.63)
		g.decide(0,"town/night")
		g.site.avenue.daylight(1.0)
		g.decide(1,"pose/1")
	elif key=="hug":
		scene(41)
		place(0,6.8)
		if not g.village.layout.night:
			g.decide(0,"town/night")
		g.site.avenue.daylight(1.0)
		g.decide(0,"pose/13")
	else:
		for i in CUT.size():
			if CUT[i][0]==key:
				sequence = i
				super.shot(key)
				break
	title(SHOTS[shot_id][3],SHOTS[shot_id][2])

func park(p: int,point: Vector3):
	for unit in [g,g.roster.second]:
		D.stand(unit,p,point)
		unit.players[p].velocity = Vector3.ZERO

func walk_to(p: int,point: Vector3) -> bool:
	var d: Vector3 = point-g.players[p].position
	if Vector2(d.x,d.z).length()<0.19:
		g.motion[p] = Vector2.ZERO
		return true
	g.motion[p] = (Vector2(d.x,d.z)*2.42).limit_length(0.884)
	return false

func buggy():
	if frame<116:
		return
	if frame<270:
		for p in [1,0]:
			if g.seat[p]:
				continue
			if walk_to(p,r.position+Vector3(-1.52,0,-0.61+1.29*p)) or (frame>234 and frame%10==0):
				g.decide(p,"ride")
		return
	if frame==270:
		check(g.seat==[true,true],"cart passengers "+str(g.players[0].position)+" / "+str(g.players[1].position))
		title("골프 카트","강을 건너 마을 동쪽으로")
	g.my = maxi(r.pilot,0)
	pilot[0].east(g,r,238.62)
	g.my = 0
	if frame==960:
		check(r.position.x>67,"bridge "+str(r.position))

func together():
	for p in 2:
		var slot = g if p==0 else g.roster.second
		var s = slot.street()
		var side := p*2-1
		var car = s.rigs[s.HIRES] if s.rigs.size()>s.HIRES else null
		if frame==24:
			g.decide(p,"grab")
		if frame==54:
			check(car!=null,"hire "+str(p))
		if not car or frame<60:
			continue
		var near: Vector3 = car.position-Vector3.RIGHT*side*2.073
		var box: Vector3 = s.case_spot(p)
		match path[p]:
			0:
				if walk_to(p,box+Vector3(side*0.46,0,0.83)):
					g.decide(p,"grab")
					check(s.hand[p]==s.FIRST_KIT+p,"get "+str(p)+" "+str(s.hand))
					path[p] += 1
			1:
				if walk_to(p,near+Vector3.BACK*1.387):
					g.decide(p,"grab")
					check(s.owner_id[s.FIRST_KIT+p]==s.HIRES,"load "+str(p))
					path[p] += 1
			2:
				if walk_to(p,near-Vector3.BACK*0.727):
					g.decide(p,"ride")
					path[p] += 1
			3:
				if frame>(319 if p==1 else 330):
					g.my = p
					pilot[p].east(g,car,299)
					g.my = 0
		if frame==310:
			check(car.pilot==p,"driver "+str(p)+" "+str(g.players[p].position))
		if frame==1091:
			check(car.position.x>64.0,"truck on road "+str(p)+" "+str(car.position))
	if frame==309:
		title("픽업트럭","창고를 나서서 각자의 현장으로")

func scooter():
	if frame==31:
		g.decide(0,"ride")
	if not g.seat[0] or frame<58:
		return
	var z: float = r.position.z
	if z<82.87 and r.position.x>77.52:
		pilot[0].go(g,r,Vector2(79.16,86),7.7 if z<78 else 4.6)
	else:
		pilot[0].go(g,r,Vector2(r.position.x-6.65,86),9.7)
	if frame==558:
		check(r.position.x<65,"riverside "+str(r.position))

func shot_camera(key: String,t: float):
	if key=="cart":
		var target: Vector3 = (g.players[0].position+g.players[1].position)*0.5+Vector3.UP*0.98
		if frame<270:
			var w := smoothstep(0.0,245.0,frame)
			var point := target.lerp(r.position+Vector3.UP*0.93,0.04+w*0.43)
			view(point,Vector3(-2.34-2.0*w,1.27+3.08*w,5.17+3.04*w))
		elif frame<373:
			view(r.position+Vector3.UP*1.08,Vector3(-4.34,4.35,8.21))
		elif frame<692:
			var w := smoothstep(490.0,692.0,frame)
			view(r.position+Vector3.UP*0.98,Vector3(-0.6+4.25*w,1.69+1.21*w,-6.71))
		elif frame<827:
			var w := smoothstep(692.0,827.0,frame)
			view(r.position+Vector3(0.51,0.89,0),Vector3(3.21-6.7*w,2.65+0.65*w,5.89))
		else:
			var w := smoothstep(827.0,1014.0,frame)
			view(r.position+Vector3(1.72,0.83,0),Vector3(-8.2,6.7-2.85*w,4.3))
	elif key=="dispatch":
		var s = g.street()
		var b = g.roster.second.street()
		if frame<310:
			var site: Vector3 = s.depot_point()
			view(site+Vector3(0.68,1.12,1.82-5.5*t),Vector3(1.05-2.9*t,11.2-3.27*t,-14.8))
		elif frame<588:
			var both: Vector3 = (s.rigs[10].position+b.rigs[0].position)*0.5
			var w := smoothstep(311.0,588.0,frame)
			view(both+Vector3.UP,Vector3(-3.96+8.3*w,9.65-1.326*w,11.77))
		elif frame<861:
			var truck = b.rigs[0]
			var w := smoothstep(588.0,861.0,frame)
			view(truck.position+Vector3(-2.9,1.11,0),Vector3(7.48-3.17*w,3.23,9.93))
		else:
			var w := smoothstep(861.0,1110.0,frame)
			view(s.rigs[10].position+Vector3(4.8,1.237,0),Vector3(-11.3,6.43+4.87*w,6.86+1.25*w))
	elif key=="river":
		if frame<246:
			view(r.position+Vector3.UP*1.01,Vector3(4.33-1.7*t,2.665,5.42))
		else:
			view(r.position+Vector3(-0.63,1.07,0),Vector3(4.12+3.7*t,2.58+3.23*t,-5.63))
	else:
		super.frame_camera(key,t)
	if g.street():
		g.street().art.belt.sightline(g.cam.position,g.players[0].position)

func step():
	if out:
		return
	if shot_id==SHOTS.size():
		out = true
		g.sound.stop_all()
		if not errors:
			print("PASS village drive ",total," frames")
		g.started = false
		g.free()
		quit(mini(1,errors))
		return
	var key: String = SHOTS[shot_id][0]
	if frame==0:
		start_take(key)
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	g.acting = [false,false]
	if key=="cart":
		buggy()
	elif key=="dispatch":
		together()
	elif key=="river":
		scooter()
	else:
		super.input(key)
	g.tick(1.0/60)
	g.animate(1.0/60)
	g.sound.hear(g.current(0))
	if key=="dispatch":
		g.compact = true
		g.hud.show()
		g.hud.size.x = 400
		g.waybill.update()
		g.hud.hide()
	var duration: int = SHOTS[shot_id][1]
	shot_camera(key,float(frame)/duration)
	if frame%120==0 and key in ["cart","dispatch","river"]:
		print("At ",frame," ",g.players[0].position," / ",g.players[1].position," step ",path)
	frame += 1
	total += 1
	if frame>=duration:
		shot_id += 1
		frame = 0
