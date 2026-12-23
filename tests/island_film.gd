extends "res://tests/showcase.gd"
## Chapter cuts stage the location and clock. Steering, dealer purchase,
## album capture, draft validation, frame rendering and saves use the live game.
const Coast := preload("res://village/coast.gd")
const Driver := preload("res://tests/live_drive.gd")
const CHAPTERS := [
	["plaza",180],["map",210],["dealer",450],["wheat",330],
	["bridge",270],["sunset",330],["night",330],["morning",240],["album",630]]
const DT := 1.0/60
var driver := Driver.new()
var points: PackedVector2Array
var next := 0
var look := Vector3.ZERO
var shot_key := ""
var start_position := Vector3.ZERO
var gpu := DisplayServer.get_name()!="headless"
var photo_open := false
var draft_saved := false

func start():
	super.start()
	g.started = true
	g.album.folder = "res://.tests/chapter_album_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.album.frame_style = 1
	g.book.calendar = g.calendar
	caption.hide()
	scene(41)
	g.hud.show()
	g.calendar.restore(0.0)
	g.panel_hold = 1.89
	g.cam.fresh = true
	points = Coast.roads[0]
	r = g.site.rigs[2]

func stage_drive(target: Vector2,seconds: float,distance: int):
	var index := points.find(target)
	check(index>distance,"road point "+str(target))
	index -= distance
	var tangent := points[index].direction_to(points[index+1])
	r.transform = Transform3D(Basis(Vector3.UP,atan2(-tangent.x,-tangent.y)),g.site.D.point(points[index]))
	r.target_pose = r.transform
	r.force_update_transform()
	start_position = r.position
	r.pilot = 0
	r.rider = 1
	r.light = true
	r.controls_cab.lights = true
	r.speed = 5.8
	g.site.reseat()
	g.site.goal = Vector3.INF
	g.cam.fresh = true
	g.panel_hold = 0
	g.calendar.restore(seconds)
	next = index+1

func prepare():
	shot_key = CHAPTERS[sequence][0]
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	print("Chapter ",shot_key," at ",total*DT)
	match shot_key:
		"plaza":
			place(0,6.94,1.73)
		"map":
			g.toggle_map()
			check(g.minimap.enlarged and g.minimap.atlas.regional,"region")
		"dealer":
			g.minimap.atlas.click(Vector2(873,26),MOUSE_BUTTON_LEFT)
			if not gpu:
				g.minimap.enlarged = false
			g.players[0].position = g.site.D.point(g.site.Fleet.ENTRY)+Vector3(-0.69,0.043,0.41)
			g.players[1].position = g.players[0].position+Vector3.RIGHT*1.45
			g.cam.fresh = true
		"wheat":
			check(g.site.rigs[g.site.Fleet.FIRST].kind==4 and g.book.data.cash==700 and g.book.data.rows.size()==2,"purchase")
			g.motor_desk.close()
			stage_drive(Coast.STOPS[0][1],522.0,3)
		"bridge":
			stage_drive(Vector2(87,Coast.SOUTH),960.0,-1)
		"sunset":
			stage_drive(Coast.STOPS[1][1],1770.0,3)
		"night":
			stage_drive(Coast.STOPS[4][1],1850.0,3)
		"morning":
			stage_drive(Coast.STOPS[3][1],2398.0,2)
		"album":
			check(g.calendar.date_text()=="1월 2일","next day")
			r.pilot = -1
			r.rider = -1
			r.speed = 0
			g.site.reseat()
			place(-1.975,6.9,1.51)
			g.players[0].rotation.y = PI/2
			g.players[1].rotation.y = -PI/2
			g.cam.fresh = true
			g.decide(0,"pose/14")

func actions():
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	match shot_key:
		"plaza":
			if frame<46:
				g.motion = [Vector2(0,-0.45),Vector2(0,-0.45)]
		"dealer":
			if frame==94:
				check(g.talk_here() and g.motor_desk.menu.visible,"talk to dealer")
			if frame==154:
				g.motor_desk.select(3)
			if frame==229:
				g.motor_desk.select(4)
			if frame==350:
				g.motor_desk.submit()
		"wheat","bridge","sunset","night","morning":
			if g.site.flat(r.position).distance_to(points[next])<3.54:
				next += 1
			driver.go(g,r,points[next],7.94)
		"album":
			if not gpu:
				return
			var album = g.album
			if frame==57:
				album.manual()
			if frame>=118 and not album.busy and not photo_open:
				album.toggle()
				photo_open = true
				check(album.file_list.size()==1,"fresh capture")
			if frame==220:
				album.date_field.text = "2026-01-01"
				album.preview_edit("")
			if frame==294:
				album.time_field.text = "17:30:00"
				album.preview_edit("")
			if frame>=348 and frame<=438 and frame%6==0:
				album.memo_field.text = "따치와 뭉치의 첫 해안 드라이브".left(2+(frame-348)/6)
				album.preview_edit("")
			if frame==482:
				album.save_edit()
				draft_saved = true

func camera():
	var t: float = float(frame)/CHAPTERS[sequence][1]
	match shot_key:
		"plaza":
			view(Vector3(0,1.15,3.15),Vector3(2.6-2.6*t,3.51-t,8.41-1.455*t))
		"dealer":
			if frame<94:
				view(g.site.dealer.position+Vector3(0,1.01,0.665),Vector3(-3.54+1.827*t,2.52,5.82))
		"wheat","sunset","night":
			if shot_key=="night" and t>=0.5:
				var eye: Vector3 = r.to_global(Vector3(-5.84+(t-0.5)*1.28,2.215,-9.46))
				# Hold a view of the crescent behind the truck as it rounds the bay.
				g.cam.position = eye
				g.cam.look_at(r.position+Vector3.UP*1.94)
				return
			var loc := 0 if shot_key=="wheat" else 1 if shot_key=="sunset" else 4
			var landmark: Vector3 = g.site.D.point(Coast.STOPS[loc][2])
			var forward: Vector3 = r.position+Vector3.UP*1.374-r.basis.z*1.1
			var aim: Vector3 = forward+(landmark-forward).limit_length(33.0)*0.064
			var lift := 4.51-0.89*t if loc!=4 else 3.714
			g.cam.position = r.to_global(Vector3(1.8+1.155*t,lift,9.65))
			g.cam.look_at(aim)
		"bridge":
			view(r.position+Vector3.UP*1.21,r.basis*Vector3(-6.93+t*1.18,3.06+t*1.982,-7.6))
		"morning":
			view(r.position+Vector3.UP*1.28,r.basis*Vector3(3.639,3.961,8.861))
		"album":
			view(Vector3(-1.975,1.215,6.91),Vector3(-0.735,0.771,-4.2))

func step():
	if out:
		return
	if sequence>=CHAPTERS.size():
		end()
		return
	if frame==0:
		prepare()
	actions()
	g.calendar.advance(DT)
	g.tick(DT)
	g._process(DT)
	camera()
	frame += 1
	total += 1
	if frame==CHAPTERS[sequence][1]:
		if sequence in [3,4,5,6,7]:
			check(start_position.distance_to(r.position)>20 and g.seat==[true,true] and r.broken==0,"drive "+shot_key)
		frame = 0
		sequence += 1

func end():
	out = true
	if gpu:
		var a = g.album
		check(draft_saved and not a.busy and a.details.get("date")=="2026-01-01 17:30:00" and a.details.get("memo")=="따치와 뭉치의 첫 해안 드라이브","saved album")
	g.sound.stop_all()
	g.started = false
	g.online = false
	if not errors:
		print("PASS sunrise to sunrise, road clips, map and dealer, album rendered=",gpu)
	quit(mini(1,errors))
