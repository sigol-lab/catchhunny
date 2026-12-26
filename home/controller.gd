extends RefCounted

const Layout = preload("res://home/layout.gd")
const Space = preload("res://home/yard_space.gd")
const HOME := 6
const WIRE := "home/"
var game
var space: Space
var layout := Layout.initial()
var editor := Layout.new()
var seated := [-1,-1]
var seat_side := [0,0]
var image_path := ""
var online_photo: Image
signal replied(text: String, ok: bool)
signal changed

func display(image: Image):
	online_photo = image
	if space:
		space.show_photo(image)

func reset() -> void:
	begin_session()
	layout = Layout.initial()
	editor = Layout.new()
	seated = [-1,-1]
	seat_side = [0,0]

func refresh_equipment() -> void:
	game.equipment = 0
	for r in layout.rows:
		if r[Layout.OUT] and r[Layout.KIND] in [29,30,31,33,34]:
			game.equipment |= 1<<(int(r[Layout.KIND])-28)

func enter(g) -> void:
	game = g
	if g.my==0 and g.book.data.has("plot"):
		layout = g.book.data.plot
	refresh_equipment()
	seated = [-1,-1]
	seat_side = [0,0]
	if g.job!=HOME:
		if space:
			space.enable(false)
		return
	if g.my==0:
		if not g.book.data.has("plot"):
			g.book.data.plot = Layout.initial()
		layout = g.book.data.plot
	if not space:
		space = Space.new()
		g.add_child(space)
		space.setup(g)
		if online_photo:
			space.show_photo(online_photo)
		elif image_path!="":
			space.photo(image_path)
	space.enable(true)
	space.apply(layout)
	g.training_area.hide()
	g.training_ground.collision_layer = 0
	g.bounds = space.area
	g.truck.transform = Transform3D(Basis.IDENTITY,Space.TRUCK_START)
	for p in 2:
		g.players[p].position = Vector3(g.SIDES[p]*0.98,0.05,3.2)
		g.players[p].rotation.y = PI
	transmit()

# Negotiate on the reliable room stream. Older peers keep receiving full
# snapshots. A fresh connection never inherits a previous peer's cursor.
var compact := false
var received := -1
var awaiting_full := false
var next_reload := 0
var reload_requested := false

func begin_session():
	compact = false
	received = -1
	awaiting_full = false
	next_reload = 0
	reload_requested = false

func control(action: String) -> bool:
	if action=="home/updates":
		compact = true
		return true
	if action=="home/refresh":
		compact = false
		reload_requested = true
		serve_reload(Time.get_ticks_msec())
		return true
	return false

func serve_reload(now: int):
	if not reload_requested or not game.online or now<next_reload: return
	reload_requested = false
	next_reload = now+750
	transmit()

func transmit(edit:=false) -> void:
	if not game.online or game.my!=0 or (game.job!=HOME and not game.book.data.has("plot")): return
	var d := {"type":"home","plot":layout,"updates":1}
	if edit and compact and layout.rev%32!=0:
		var rows := []
		for r in layout.rows:
			if r[Layout.REV]==layout.rev: rows.append(r)
		d = {"type":"home_update","wings":layout.wings,"night":layout.night,
			"rev":layout.rev,"total":layout.rows.size(),"rows":rows}
	if d.type=="home": reload_requested = false
	game.link.send("W",JSON.stringify(d).to_utf8_buffer())

func receive(payload: PackedByteArray) -> void:
	if payload.size()<=40000:
		read_packet(JSON.parse_string(payload.get_string_from_utf8()))

func read_packet(d: Variant) -> void:
	if not d is Dictionary or not d.has("type"): return
	if d.type=="reply":
		if d.has_all(["ok","text"]) and d.ok is bool and d.text is String and d.text.length()<90:
			replied.emit(d.text,d.ok)
		return
	var incoming := {}
	if d.type=="home" and d.has("plot"):
		incoming = Layout.clean(d.plot)
		if incoming.is_empty() or incoming.rev<received: return
		if d.get("updates")==1 and game and game.my==1 and game.online and (not compact or awaiting_full):
			game.link.send("A","home/updates".to_ascii_buffer())
			compact = true
		awaiting_full = false
		if incoming.rev==received: return
	elif d.type=="home_update":
		if not compact or awaiting_full: return
		if Layout.number(d.get("rev"),0,received): return
		incoming = Layout.patched(layout,d)
		if incoming.is_empty():
			awaiting_full = true
			game.link.send("A","home/refresh".to_ascii_buffer())
			return
	else:
		return
	layout = incoming
	received = layout.rev
	refresh_equipment()
	if space and space.visible:
		space.apply(layout)
	changed.emit()

func issue(p: int,key: String) -> void:
	var before: int = layout.rev
	var funds: int = game.book.data.cash
	var message := editor.transact(game.book,p,key,space.obstacles(),seated)
	layout = game.book.data.plot
	var ok: bool = layout.rev!=before
	if ok:
		refresh_equipment()
		space.apply(layout)
		if game.book.data.cash!=funds:
			game.sync_book()
		transmit(true)
		changed.emit()
	if p==0:
		replied.emit(message,ok)
	elif game.online:
		game.link.send("W",JSON.stringify({"type":"reply","text":message,"ok":ok}).to_utf8_buffer())

func sit(i: int) -> bool:
	var body: Node3D = game.players[i]
	var nearest := 1.58
	var location := -1
	var side := 0
	for uid in space.pieces:
		var k: int = space.rows[uid][Layout.KIND]
		if k not in Layout.SEATS:
			continue
		var thing: Node3D = space.pieces[uid]
		for s in ([0] if k in Layout.SINGLE else [-1,1]):
			if seated[1-i]==uid and seat_side[1-i]==s:
				continue
			var at := thing.to_global(Vector3(s*0.51,0,0.79 if k==42 else 0.28))
			var dist := at.distance_to(body.position)
			if dist<nearest:
				var ray := PhysicsRayQueryParameters3D.create(body.position+Vector3.UP*1.15,at+Vector3.UP*1.16,1|2)
				ray.exclude = [thing.get_rid()]
				if not body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
					continue
				nearest = dist
				location = uid
				side = s
	if location<=0:
		return false
	seated[i] = location
	seat_side[i] = side
	game.players[i].collision_layer = 0
	game.impulses[i] = Vector3.ZERO
	game.pulling = [false,false]
	return true

func stand(i: int) -> void:
	if seated[i]<1:
		return
	var player: CharacterBody3D = game.players[i]
	var origin := player.position
	origin.y = 0.08
	for distance in [0.94,1.22,1.8,2.7,3.55]:
		for j in 12:
			var goal: Vector3 = origin+player.basis.z.rotated(Vector3.UP,j*PI/6)*distance
			var pose := Transform3D(player.basis,goal)
			if game.bounds.grow(-0.37).has_point(Vector2(goal.x,goal.z)) and game.clear_pose(player,pose):
				player.position = goal
				player.collision_layer = 8
				seated[i] = -1
				return
	player.position = Vector3(0.98*game.SIDES[i],0.08,3.2)
	player.collision_layer = 8
	seated[i] = -1

func consume(p: int,key: String) -> bool:
	if key.begins_with("buy"):
		return false
	if key.begins_with(WIRE):
		issue(p,key.trim_prefix(WIRE))
		return true
	if key=="strap":
		issue(p,"night")
		return true
	if seated[p]>=0:
		if key in ["grab","jump","ride"]:
			stand(p)
		return true
	if key=="grab" and not game.seat[p] and game.hit[p]<0.2:
		sit(p)
		return true
	if key in ["punch","pull"] and not game.playtime.protects(1-p) and seated[1-p]>0 and game.players[p].position.distance_to(game.players[1-p].position)<2.1:
		stand(1-p)
	return false

func tick(dt: float) -> void:
	game.steer_truck(dt)
	for i in 2:
		if seated[i]<0:
			game.walk(i,dt)
			continue
		attach_rider(i)

# Reliable furniture edits may trail the player datagram. Until the piece
# arrives, the guest keeps its normal player interpolation as a fallback.
func attach_rider(i: int) -> bool:
	if not space or not space.pieces.has(seated[i]):
		return false
	var uid: int = seated[i]
	var piece: Node3D = space.pieces[uid]
	var kind: int = space.rows[uid][Layout.KIND]
	var pose := Vector3(seat_side[i]*0.51,0.29,0.31)
	if kind==42:
		pose = Vector3(seat_side[i]*.51,.53,.85)
	elif kind==43:
		pose = Vector3(0,.218,.19)
	elif kind==60:
		var pivot := Vector3.UP*2.157
		pose.y = .35
		pose = pivot+(pose-pivot).rotated(Vector3.RIGHT,space.Art.Collection.swing_angle(game.calendar.seconds,true))
	elif kind in [106,110]:
		pose.y = .306 if kind==106 else .345
		pose.z = .319
	elif kind==16:
		pose.y = 0.57
	elif kind==14:
		pose.y = 0.51
	var player: Node3D = game.players[i]
	player.global_position = piece.to_global(pose)
	player.rotation.y = piece.rotation.y
	return true

func animate() -> void:
	for uid in space.lamps:
		var lamp: OmniLight3D = space.lamps[uid]
		var k: int = space.rows[uid][Layout.KIND]
		if lamp.visible and k in [44,100,105]:
			var t: float = game.calendar.seconds
			var base := .57 if k==100 else (1.22 if k==105 else 1.61)
			lamp.light_energy = base*(1.+.101*sin(t*9.37+uid)+.079*cos(t*16.43+uid*.796))
	for uid in space.moving:
		var kind: int = space.rows[uid][Layout.KIND]
		if kind>=61:
			space.Art.Props.pose_prop(space.moving[uid],kind,game.calendar)
		else:
			space.Art.Collection.pose(space.moving[uid],game.calendar.seconds,uid in seated)
	for i in 2:
		if seated[i]<0:
			continue
		var doll: Dictionary = game.dolls[i]
		doll.root.rotation.x = -0.13
		for k in 2:
			doll.boots[k].position = Vector3(game.SIDES[k]*0.22,0.34,0.47)
