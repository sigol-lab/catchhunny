extends Node3D
const L = preload("res://home/layout.gd")
const Art = preload("res://home/decor.gd")
const AREA := Rect2(-14,-12.5,28,26.5)
const WOOD := "91613f"
const MILK := "ffefc6"
const LEAF := "689565"
const TRUCK_START := Vector3(8,0,-5.05)
var game
var base := StaticBody3D.new()
var pieces := {}
var rows := {}
var pictures := {}
var lamps := {}
var welcome: Node3D
var rafters: Node3D
var barn_roof: Node3D
var labels := []
var night := false
var decorating := false
var mint := false
var frame_image: Texture2D
var light_cache := []
var faded := {}

func setup(g) -> void:
	game = g
	name = "Home"
	add_child(base)
	g.solid(base,Vector3(0,-0.53,0),Vector3(33,1.06,31))
	g.box(self,Vector3(0,-0.068,0),Vector3(146,0.125,130),"8abb73",0)
	g.box(self,Vector3(0,0.009,0),Vector3(24,0.016,20),"9aba63",0)
	g.box(self,Vector3(7.97,0.015,4.18),Vector3(6.0,0.021,22),"c99f74",0)
	g.box(self,Vector3(0,0.019,11.81),Vector3(112,0.029,4.4),"c29b76",0)
	g.box(self,Vector3(-3.51,0.038,-5.46),Vector3(16.28,0.02,6.51),"996644",0)
	for x in 16:
		for j in 4:
			var px := -11.48+(x+0.5)
			var z := -8.57+1.6*(j+0.5)
			var color: String = ["d99961","e6aa75","e8b67d","e1ad74"][(x+3*j)%4]
			if x>7:
				color = ["ae7e52","ad7850","af8055","b98758"][(x+j)%4]
			g.box(self,Vector3(px,0.046,z),Vector3(0.986,0.019,1.582),color,0.007)
	g.box(self,Vector3(8.07,0.034,-4.49),Vector3(6.76,0.044,8.76),"8d9796",0)
	for i in 4:
		for j in 5:
			g.box(self,Vector3(5.535+1.688*i,0.054,-7.98+1.74*j),Vector3(1.669,0.018,1.727),"adb7b2",0)
	for i in 8:
		g.box(self,Vector3(-7.25+0.99*i,0.055,-1.82),Vector3(0.97,0.023,0.63),WOOD)
	for i in 17:
		g.box(self,Vector3(7.98,0.034,-1.0+i*0.63),Vector3(5.46,0.012,0.041),"c29268",0)
	for s in [-1,1]:
		g.solid(base,Vector3(14.24*s,0.98,0.74),Vector3(0.48,2,26.5))
		g.solid(base,Vector3(0,0.98,0.75+13.5*s),Vector3(28,2,0.5))
		g.box(self,Vector3(14*s,0.69,0),Vector3(0.15,0.13,24.91),MILK)
		g.box(self,Vector3(0,0.72,0.75+s*13.21),Vector3(28,0.15,0.14),MILK)
		for k in 13:
			g.box(self,Vector3(14*s,0.51,k*2-12),Vector3(0.17,1.03,0.17),MILK)
			if k%2==0:
				g.tree(Vector3((15.9+(k%3)*0.69)*s,0,k*2-12),self)
				g.ball(self,Vector3(13.45*s,0.36,k*2-11.4),Vector3(1.52,1.42,1.64),LEAF)
		for i in 15:
			g.box(self,Vector3(i*2-14,0.52,0.75+s*13.21),Vector3(0.179,1.06,0.179),MILK)
			if i%2==0:
				g.tree(Vector3(i*2-14,0,16.44*s),self)
	for k in 21:
		var angle := k*TAU/21
		var d := Vector3(cos(angle),0,sin(angle))
		g.ball(self,d*44-Vector3.UP*6,Vector3(39,25+9*sin(angle*5),42),"7ca085" if k%2 else "93b085")
		for i in 3:
			g.ball(self,d*44+Vector3(i*3,13+k%4,0),Vector3(6.28,3.12+(i%2)*3.2,4.11),"fff3da")
	# Timber carport. The solid beams and roof lift out of view indoors.
	rafters = g.group(self)
	for x in [4.83,11.28]:
		for z in [-8.75,-0.3]:
			g.box(self,Vector3(x,1.68,z),Vector3(0.21,3.36,0.21),WOOD)
			g.solid(base,Vector3(x,1.68,z),Vector3(0.23,3.36,0.23))
		g.box(rafters,Vector3(x,3.32,-4.5),Vector3(0.28,0.23,8.95),WOOD)
		g.box(rafters,Vector3(8.04,3.36,-8.8 if x<6 else -0.3),Vector3(7.45,0.29,0.27),WOOD)
	for i in 16:
		g.box(rafters,Vector3(4.57+0.462*i,3.61,-4.46),Vector3(0.485,0.21,9.5),"437171" if i%2 else "376862",0.088)
	barn_roof = g.group(self)
	for side in [-1,1]:
		var tilt: float = -side*0.375
		g.box(barn_roof,Vector3(0.52,3.19,-5.41+side*1.801),Vector3(8.44,0.226,4.1),"a14e3f").rotation.x = -tilt
		for i in 13:
			g.box(barn_roof,Vector3(-3.45+0.66*i,3.27,-5.41+side*1.812),Vector3(0.12,0.163,4.13),"ce6b4c").rotation.x = -tilt
		g.box(barn_roof,Vector3(0.52,2.41,-5.41+side*3.69),Vector3(8.57,0.31,0.2),MILK)
	g.box(barn_roof,Vector3(0.52,3.998,-5.41),Vector3(8.66,0.286,0.34),WOOD)
	for x in [-3.31,4.34]:
		g.box(barn_roof,Vector3(x,1.31,-2.38),Vector3(0.21,2.62,0.23),WOOD)
	g.box(barn_roof,Vector3(0.51,2.94,-1.61),Vector3(3.72,0.93,0.213),"297b76",0.09)
	make_sign(barn_roof,Vector3(0.51,2.98,-1.49),"심부름센터",0.011)
	make_sign(rafters,Vector3(8.03,3.35,-0.08),"차 고",0.008)
	welcome = g.group(self,Vector3(-2.34,0,6.23))
	for s in [-1,1]:
		g.box(welcome,Vector3(s*1.24,0.85,0),Vector3(0.156,1.7,0.16),WOOD)
	g.box(welcome,Vector3(0,1.47,0),Vector3(3.06,0.88,0.211),"d6814c",0.063)
	make_sign(welcome,Vector3(0,1.51,0.126),"Catch hunny",0.0081)
	for i in 11:
		var x := -3.29+i*0.76
		var y := 2.38-0.24*sin(i*PI/10)
		g.box(barn_roof,Vector3(x,y,-1.83),Vector3(0.81,0.038,0.04),WOOD).rotation.z = -0.1*cos(i*PI/10)
		g.ball(barn_roof,Vector3(x,y-0.16,-1.83),Vector3(0.19,0.24,0.19),["ffe484","fffac8","ea8653"][i%3])
	g.batch_props(self)
	g.batch_props(rafters)
	g.batch_props(barn_roof)
	for pos in [Vector3(0.53,2.43,-3.07),Vector3(8.1,2.9,-3.15),Vector3(-7.24,2.31,-5.3),Vector3(-2.6,1.85,4.95)]:
		var lamp := OmniLight3D.new()
		add_child(lamp)
		lamp.light_color = Color("ffc78c")
		lamp.position = pos
		lamp.light_energy = 2.26
		lamp.omni_range = 8.2
		light_cache.append(lamp)
	enable(false)

func make_sign(parent: Node3D,where: Vector3,text: String,size: float) -> void:
	var label := Label3D.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR"])
	label.font = font
	label.font_size = 48
	label.pixel_size = size
	label.text = text
	label.position = where
	label.outline_modulate = Color("604332")
	label.outline_size = 9
	parent.add_child(label)
	labels.append(label)

func obstacles() -> Array:
	var shapes := []
	for p in 2:
		if game.seat[p]:
			continue
		var pos: Vector3 = game.players[p].position
		shapes.append(L.rectangle(Vector2(pos.x,pos.z),Vector3(0.83,1,0.83),0))
	var t: Node3D = game.truck
	shapes.append(L.rectangle(Vector2(t.position.x,t.position.z),Vector3(2.95,1,5.37),t.rotation.y))
	for x in [4.83,11.28]:
		for z in [-8.75,-0.3]:
			shapes.append(L.rectangle(Vector2(x,z),Vector3(0.21,1,0.21),0))
	return shapes

func enable(on: bool):
	visible = on
	decorating = false
	base.collision_layer = 1 if on else 0
	for b in pieces.values():
		b.collision_layer = 1 if on else 0
	mood(on and night)

func mood(evening: bool) -> void:
	game.day_env.ambient_light_color = Color("bac7ff" if evening else "fffbff")
	game.day_env.ambient_light_energy = 0.25 if evening else 0.46
	game.day_sun.light_energy = 0.115 if evening else 0.30
	game.day_sun.light_color = Color("d3ccff" if evening else "ffffff")
	game.daylight.sky_top_color = Color("3b3963" if evening else "559bc6")
	game.daylight.sky_horizon_color = Color("db879e" if evening else "ffeecc")
	game.daylight.ground_horizon_color = game.daylight.sky_horizon_color
	game.day_env.fog_light_color = Color("896e99" if evening else "ffefdf")
	for source in light_cache+lamps.values():
		source.visible = evening

func sightline(pos: Vector3) -> void:
	rafters.visible = not decorating and (pos.x<2.25 or pos.z>1.98)
	barn_roof.visible = not decorating and (pos.x< -5.31 or pos.x>6.25 or pos.z>0.72) and pos.z> -9.0
	welcome.visible = not decorating and pos.z>7.1

func see_inside(camera: Camera3D, people: Array) -> void:
	if decorating:
		for uid in faded:
			if pieces.has(uid):
				pieces[uid].show()
		faded.clear()
		return
	var blocked := {}
	for p in people:
		if p.position.distance_to(camera.position)>13.6:
			continue
		for height in [0.61,1.54]:
			var goal: Vector3 = p.position+Vector3.UP*height
			var ray := PhysicsRayQueryParameters3D.create(camera.position,goal,1)
			var skip: Array[RID] = []
			for n in 4:
				ray.exclude = skip
				var hit := get_world_3d().direct_space_state.intersect_ray(ray)
				if not hit or not hit.collider.has_meta("piece"):
					break
				var id: int = hit.collider.get_meta("piece")
				if rows[id][L.KIND] in [20,21,22,23]:
					blocked[id] = true
				skip.append(hit.collider.get_rid())
	# A lintel or adjacent wall can obscure the player without a solid ray hit.
	for uid in rows:
		var row: Array = rows[uid]
		if row[L.KIND] not in [20,21,22,23]:
			continue
		var node: Node3D = pieces[uid]
		for p in people:
			var start := node.to_local(p.position+Vector3.UP*0.08)
			var end := node.to_local(camera.position)
			if start.z*end.z>=0:
				continue
			var cross := start.lerp(end,-start.z/(end.z-start.z))
			if cross.y<2.7 and absf(cross.x)<L.extent(row[L.KIND]).x*0.5+0.66:
				blocked[uid] = true
	for uid in faded:
		if not blocked.has(uid) and pieces.has(uid):
			pieces[uid].show()
	for uid in blocked:
		pieces[uid].hide()
	faded = blocked

func remove_piece(uid: int) -> void:
	var node: StaticBody3D = pieces[uid]
	node.collision_layer = 0
	node.hide()
	node.queue_free()
	pieces.erase(uid)
	rows.erase(uid)
	pictures.erase(uid)
	lamps.erase(uid)

func put(r: Array):
	var uid: int = r[L.ID]
	var k: int = r[L.KIND]
	var b := StaticBody3D.new()
	add_child(b)
	b.collision_layer = 1 if visible else 0
	b.set_meta("piece",uid)
	b.position = world_position(r)
	b.rotation.y = L.spin(r)
	pieces[uid] = b
	rows[uid] = r.duplicate()
	Art.decorate(game,b,k,r[L.DYE])
	Art.collider(game,b,k)
	game.batch_props(b)
	if k==32:
		var photo := Sprite3D.new()
		photo.position = Vector3(0,1.326,0.206)
		photo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.add_child(photo)
		pictures[uid] = photo
		hang(photo)
	if k in [3,36] and lamps.size()<8:
		var lamp := OmniLight3D.new()
		b.add_child(lamp)
		lamp.position.y = 2.12 if k==36 else 1.35
		lamp.light_color = Color("ffb666")
		lamp.omni_range = 4.5
		lamp.light_energy = 1.34
		lamps[uid] = lamp

func hang(sprite: Sprite3D):
	sprite.texture = frame_image
	sprite.visible = frame_image!=null
	if frame_image:
		sprite.pixel_size = 1.62/frame_image.get_width()

func photo(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var image := Image.load_from_file(path)
	if not image or image.is_empty():
		return
	image.resize(768,528,Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	frame_image = ImageTexture.create_from_image(image)
	for picture in pictures.values():
		hang(picture)

func apply(plot: Dictionary) -> void:
	var change_cover: bool = mint!=(1 in game.book.data.owned)
	mint = 1 in game.book.data.owned
	night = plot.night
	for uid in pieces.keys():
		if uid>plot.rows.size() or not plot.rows[uid-1][L.OUT]:
			remove_piece(uid)
	for r in plot.rows:
		var uid: int = r[L.ID]
		if not r[L.OUT]:
			continue
		if pieces.has(uid):
			if not change_cover or r[L.KIND]!=0:
				if rows[uid]==r:
					continue
				if rows[uid][L.KIND]==r[L.KIND] and rows[uid][L.DYE]==r[L.DYE]:
					pieces[uid].position = world_position(r)
					pieces[uid].rotation.y = L.spin(r)
					rows[uid] = r.duplicate()
					continue
			remove_piece(uid)
		put(r)
	mood(visible and night)

static func world_position(r: Array) -> Vector3:
	var point := L.point(r)
	return Vector3(point.x,[0.077,0.124,0.085][L.layer(r[L.KIND])],point.y)
