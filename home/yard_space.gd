extends Node3D
const L = preload("res://home/layout.gd")
const Art = preload("res://home/decor.gd")
const MARGINS := Vector4(2,2.5,2,4)
const WOOD := "91613f"
const MILK := "ffefc6"
const LEAF := "689565"
const TRUCK_START := Vector3(8,0,-5.05)
var game
var base := StaticBody3D.new()
var ground_surface: Node3D
var floor_shape: CollisionShape3D
var fence: StaticBody3D
var foundation: Node3D
var wings := -1
var area: Rect2
var pieces := {}
var moving := {}
var rows := {}
var pictures := {}
var lamps := {}
var welcome: Node3D
var rafters: Node3D
var barn_roof: Node3D
var attic: Node3D
var ceiling_supported := false
# Local bounds above the eaves. They never participate in physics.
const COTTAGE := AABB(Vector3(-11.69,2.451,-9.04),Vector3(8.29,2.69,7.59))
const WORKSHOP := AABB(Vector3(-3.47,2.27,-9.17),Vector3(7.98,2.308,7.93))
const BAY := AABB(Vector3(4.306,3.03,-9.346),Vector3(7.583,1.329,9.84))
var labels := []
var night := false
var decorating := false
var mint := false
var frame_image: Texture2D
var daylight := preload("res://home/daylight.gd").new()
var light_cache := []
var faded := {}

func setup(g) -> void:
	game = g
	name = "Home"
	add_child(base)
	ground_surface = g.group(self)
	floor_shape = g.solid(base,Vector3(6.75,-.53,0),Vector3(41.5,1.06,50))
	# Leave a physical 16 x 16 m opening to the west for the new cellar.
	for part in [[29.5,0.,87.,130.],[-51.5,0.,43.,130.],[-22.,-36.5,16.,57.],[-22.,36.5,16.,57.]]:
		g.field_art.pave(g.box(ground_surface,Vector3(part[0],-.068,part[1]),Vector3(part[2],.125,part[3]),"8abb73",0),g.field_art.MEADOW,"77a762")
	g.field_art.pave(g.box(ground_surface,Vector3(7.97,0.015,4.18),Vector3(6.0,0.021,22),"c99f74",0),g.field_art.BRICK,"c39a72")
	g.field_art.pave(g.box(ground_surface,Vector3(0,0.019,11.81),Vector3(112,0.029,4.4),"c29b76",0),g.field_art.DIRT,"af8b68")
	g.box(ground_surface,Vector3(-3.51,0.038,-5.46),Vector3(16.28,0.02,6.51),"996644",0)
	for x in 16:
		for j in 4:
			var px := -11.48+(x+0.5)
			var z := -8.57+1.6*(j+0.5)
			var color: String = ["d99961","e6aa75","e8b67d","e1ad74"][(x+3*j)%4]
			if x>7:
				color = ["ae7e52","ad7850","af8055","b98758"][(x+j)%4]
			g.field_art.pave(g.box(ground_surface,Vector3(px,0.046,z),Vector3(0.986,0.019,1.582),color,0.007),g.field_art.BOARDS,color)
	g.box(ground_surface,Vector3(8.07,0.034,-4.49),Vector3(6.76,0.044,8.76),"8d9796",0)
	for i in 4:
		for j in 5:
			g.field_art.pave(g.box(ground_surface,Vector3(5.535+1.688*i,0.054,-7.98+1.74*j),Vector3(1.669,0.018,1.727),"adb7b2",0),g.field_art.SLAB,"98a59f")
	for i in 8:
		g.box(ground_surface,Vector3(-7.25+0.99*i,0.055,-1.82),Vector3(0.97,0.023,0.63),WOOD)
	g.batch_props(ground_surface)
	if g.field_art.enabled: g.field_art.skyline(self,27.5,25.,false,false)
	rafters = g.group(self)
	barn_roof = g.group(self)
	attic = g.group(self)
	welcome = g.group(self,Vector3(-2.34,0,6.23))
	for x in [4.83,11.28]:
		for z in [-8.75,-0.3]:
			g.solid(base,Vector3(x,1.68,z),Vector3(0.23,3.36,0.23))
	if g.field_art.enabled:
		build_roofs(g)
	else:
		simple_roofs(g)
	g.batch_props(self)
	g.batch_props(rafters)
	g.batch_props(barn_roof)
	daylight.setup(self,g)
	for pos in [Vector3(0.53,2.43,-3.07),Vector3(8.1,2.9,-3.15),Vector3(-7.24,2.31,-5.3),Vector3(-2.6,1.85,4.95)]:
		var lamp := OmniLight3D.new()
		add_child(lamp)
		lamp.light_color = Color("ffc78c")
		lamp.position = pos
		lamp.light_energy = 1.36 if pos.z>0. else 2.26
		lamp.omni_range = 6.45 if pos.z>0. else 8.2
		light_cache.append(lamp)
	enable(false)

func build_roofs(g):
	var art = g.field_art
	art.stamp(rafters,"homestead","plot_canopy",art.pose(Vector3(8.055,3.36,-4.525)),116.)
	for x in [4.83,11.28]:
		for z in [-8.75,-0.3]:
			art.stamp(self,"homestead","plot_bolster",art.pose(Vector3(x,0.,z)),112.)
	art.stamp(barn_roof,"homestead","plot_gambrel",art.pose(Vector3(.51,2.499,-5.401)),117.)
	art.stamp(attic,"homestead","plot_attic",art.pose(Vector3(-7.57,2.526,-5.4)),118.)
	art.stamp(welcome,"homestead","plot_bee",Transform3D.IDENTITY,98.)
	# Light hardware stays with its roof. Posts and conduits never vanish
	# through the open sides, even when the roof is cut away.
	for z in [-3.31,-5.56,-7.665]:
		art.stamp(barn_roof,"living","room_beam",art.pose(Vector3(.51,3.014,z)),36.)
		art.stamp(barn_roof,"living","room_pendant",art.pose(Vector3(.51,2.945,z)),31.)
	for x in [6.422,9.701]:
		for z in [-6.755,-3.41]:
			art.stamp(rafters,"living","room_batten",art.pose(Vector3(x,3.41-.071*(z+4.525),z)),41.)
	for x in [4.83,11.28]:
		art.stamp(self,"living","room_wire",art.pose(Vector3(x,0.,-8.75)),31.)
	g.box(attic,Vector3(-7.57,2.959,-5.4),Vector3(6.512,.145,.146),WOOD,.014)
	for x in [-9.2,-5.92]:
		art.stamp(attic,"living","room_pendant",art.pose(Vector3(x,2.898,-5.4)),35.)
	make_sign(barn_roof,Vector3(.51,2.933,-1.429),"심부름센터",.011)
	make_sign(rafters,Vector3(8.055,3.291,.399),"차 고",.008)
	make_sign(welcome,Vector3(0,1.5,.129),"Catch hunny",.0081)

func simple_roofs(g):
	# Timber carport. The solid beams and roof lift out of view indoors.
	for x in [4.83,11.28]:
		for z in [-8.75,-0.3]:
			g.box(self,Vector3(x,1.68,z),Vector3(0.21,3.36,0.21),WOOD)
		g.box(rafters,Vector3(x,3.32,-4.5),Vector3(0.28,0.23,8.95),WOOD)
		g.box(rafters,Vector3(8.04,3.36,-8.8 if x<6 else -0.3),Vector3(7.45,0.29,0.27),WOOD)
	for i in 16:
		g.box(rafters,Vector3(4.57+0.462*i,3.61,-4.46),Vector3(0.485,0.21,9.5),"437171" if i%2 else "376862",0.088)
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
	for s in [-1,1]:
		g.box(welcome,Vector3(s*1.24,0.85,0),Vector3(0.156,1.7,0.16),WOOD)
	g.box(welcome,Vector3(0,1.47,0),Vector3(3.06,0.88,0.211),"d6814c",0.063)
	make_sign(welcome,Vector3(0,1.51,0.126),"Catch hunny",0.0081)
	for i in 11:
		var x := -3.29+i*0.76
		var y := 2.38-0.24*sin(i*PI/10)
		g.box(barn_roof,Vector3(x,y,-1.83),Vector3(0.81,0.038,0.04),WOOD).rotation.z = -0.1*cos(i*PI/10)
		g.ball(barn_roof,Vector3(x,y-0.16,-1.83),Vector3(0.19,0.24,0.19),["ffe484","fffac8","ea8653"][i%3])

func build_edge(next: int) -> void:
	if next==wings:
		return
	wings = next
	if fence:
		fence.collision_layer = 0
		fence.hide()
		fence.queue_free()
		foundation.hide()
		foundation.queue_free()
	fence = StaticBody3D.new()
	add_child(fence)
	foundation = game.group(ground_surface)
	var yard := L.land(wings)
	area = yard.grow_individual(MARGINS.x,MARGINS.y,MARGINS.z,MARGINS.w)
	var mid := area.get_center()
	var center := yard.get_center()
	game.field_art.pave(game.box(foundation,Vector3(center.x,0.009,center.y),Vector3(yard.size.x,0.016,yard.size.y),"9aba63",0),game.field_art.MEADOW,"8db463")
	for s in [-1,1]:
		var x: float = mid.x+s*area.size.x/2
		var z: float = mid.y+s*area.size.y/2
		if s<0:
			for edge in [[area.position.y,1.0],[7.,area.end.y]]:
				var m: float = (edge[0]+edge[1])*.5
				game.solid(fence,Vector3(x-.24,1.5,m),Vector3(.48,4.,edge[1]-edge[0]))
				game.box(fence,Vector3(x,.69,m),Vector3(.15,.13,edge[1]-edge[0]),MILK)
		else:
			game.solid(fence,Vector3(x+s*.24,.98,mid.y),Vector3(.48,2,area.size.y))
			game.box(fence,Vector3(x,.69,mid.y),Vector3(.15,.13,area.size.y),MILK)
		game.solid(fence,Vector3(mid.x,0.98,z+s*0.25),Vector3(area.size.x,2,0.5))
		game.box(fence,Vector3(mid.x,0.72,z),Vector3(area.size.x,0.15,0.14),MILK)
		for k in range(1,int(area.size.y),2):
			var at := area.position.y+k
			if s<0 and at> -8. and at<8.: continue
			game.box(fence,Vector3(x,0.51,at),Vector3(0.17,1.03,0.17),MILK)
			if k%4==1:
				game.tree(Vector3(x+(1.9+(k%3)*0.69)*s,0,at),fence)
				game.field_art.stamp(fence,"garden","hydrangea" if k%8==1 else "azalea",game.field_art.pose(Vector3(x-0.55*s,0.01,at+0.6),PI*.5),97.)
		for k in range(0,int(area.size.x)+1,2):
			var at := area.position.x+k
			game.box(fence,Vector3(at,0.52,z),Vector3(0.179,1.06,0.179),MILK)
			if k%4==0:
				game.tree(Vector3(at,0,z+2.93*s),fence)
	# The new land has a flush, buildable workshop slab and a second apron.
	if wings & L.NORTH:
		for i in 8:
			for j in 3:
				var tile := Vector3(-10.5+i*2.9,0.03,-10.95-j*1.92)
				game.field_art.pave(game.box(foundation,tile,Vector3(2.885,0.037,1.905),"c79f79",0),game.field_art.BRICK,"b38962" if (i+j)%2 else "bd9673")
	if wings & L.EAST:
		for i in 4:
			for j in 5:
				var tile := Vector3(12.98+i*1.92,0.028,-8.91+j*1.94)
				game.field_art.pave(game.box(foundation,tile,Vector3(1.9,0.036,1.92),"a7afab",0),game.field_art.SLAB,"9ca8a5" if (i+j)%2 else "97a3a1")
		for i in [12.44,19.03]:
			game.box(foundation,Vector3(i,0.052,-4.9),Vector3(0.13,0.01,8.9),MILK,0)
	game.batch_props(fence)
	game.batch_props(foundation)
	area = area.grow_side(SIDE_LEFT,16.)
	fence.collision_layer = 1 if visible else 0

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
	# Always leave the return parking bay clear, even when the truck is away.
	shapes.append(L.rectangle(Vector2(TRUCK_START.x,TRUCK_START.z),Vector3(2.95,1,5.37),0))
	var t: Node3D = game.truck
	shapes.append(L.rectangle(Vector2(t.position.x,t.position.z),Vector3(2.95,1,5.37),t.rotation.y))
	for x in [4.83,11.28]:
		for z in [-8.75,-0.3]:
			shapes.append(L.rectangle(Vector2(x,z),Vector3(0.21,1,0.21),0))
	if game.get("life") and game.life.bound and game.life.extended:
		var build = game.life.studio
		for row in build.rows():
			if row[build.K.FLOOR]!=0 and not build.K.shaft(row): continue
			var k: int = row[build.K.MODEL]
			if build.K.deck(k) or k in build.K.MARKS or k in [35,36]: continue
			shapes.append(build.K.rectangle(row))
	return shapes

func enable(on: bool):
	visible = on
	if game.get("life")!=null:
		game.life.annex.model.enable(on)
		if game.home.space==self: game.life.studio.set_enabled(on)
	decorating = false
	daylight.cover.hide()
	daylight.changed = true
	base.collision_layer = 1 if on else 0
	if fence:
		fence.collision_layer = base.collision_layer
	for b in pieces.values():
		b.collision_layer = 1 if on else 0
	mood(on and night)

func mood(evening: bool) -> void:
	if daylight.lit!=evening:
		daylight.changed = true
	daylight.lit = evening
	for source in light_cache+lamps.values():
		source.visible = evening

func sightline(pos: Vector3) -> void:
	if daylight.cover.visible!=decorating:
		daylight.cover.visible = decorating
		daylight.changed = true
	attic.visible = ceiling_supported and not decorating and (pos.x< -12.23 or pos.x> -2.84 or pos.z> -1.24 or pos.z< -9.14)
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
		# A second player can be in the garden while the first is inside.
		# Cut away just the roofs that cross an actual sight line.
		var eye := camera.position
		var head: Vector3 = p.position+Vector3.UP*1.59
		if attic.visible and COTTAGE.intersects_segment(eye,head)!=null: attic.hide()
		if barn_roof.visible and WORKSHOP.intersects_segment(eye,head)!=null: barn_roof.hide()
		if rafters.visible and BAY.intersects_segment(eye,head)!=null: rafters.hide()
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
				if rows[id][L.KIND] in L.SCREENS:
					blocked[id] = true
				skip.append(hit.collider.get_rid())
	# A lintel or adjacent wall can obscure the player without a solid ray hit.
	for uid in daylight.screens:
		var row: Array = rows[uid]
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
	daylight.forget(uid)
	lamps.erase(uid)
	moving.erase(uid)

# The same support set applies to every new object in this revision.
# Preserve table order for supports with touching edges.
static func supporting_tables(plot: Dictionary) -> Dictionary:
	var tables := []
	for row in plot.rows:
		if row[L.OUT] and row[L.KIND] in L.TOPS:
			tables.append(row)
	return {"rows":tables}

func put(r: Array,supports: Dictionary):
	var uid: int = r[L.ID]
	var k: int = r[L.KIND]
	var b := StaticBody3D.new()
	add_child(b)
	b.collision_layer = 1 if visible else 0
	b.set_meta("piece",uid)
	b.position = world_position(r,supports)
	b.rotation.y = L.spin(r)
	pieces[uid] = b
	rows[uid] = r.duplicate()
	Art.decorate(game,b,k,r[L.DYE])
	Art.collider(game,b,k)
	game.batch_props(b)
	if k in [44,47,53,60]:
		var child: Node3D = b.get_node({44:"Embers",47:"Fish",53:"Vinyl",60:"Swing"}[k])
		moving[uid] = child
	if k in [72,75,79,94,95]:
		moving[uid] = b.get_node("Motion")
	if k==32:
		var photo := Sprite3D.new()
		photo.position = Vector3(0,1.326,0.206)
		photo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.add_child(photo)
		pictures[uid] = photo
		hang(photo)
	daylight.remember(uid,k,b)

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
	show_photo(image)

func show_photo(source: Image):
	if not source:
		frame_image = null
		for picture in pictures.values():
			hang(picture)
		return
	var image := source.duplicate() as Image
	image.resize(768,528,Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	frame_image = ImageTexture.create_from_image(image)
	for picture in pictures.values():
		hang(picture)

# Keep the original floor fully editable. The cap belongs to four
# supported corners, not to item IDs or the initial version of the save.
func supports_attic() -> bool:
	var support := 0
	for uid in rows:
		var entry: Array = rows[uid]
		if entry[L.KIND]<20 or entry[L.KIND]>23: continue
		var piece: Node3D = pieces[uid]
		var inverse := piece.transform.affine_inverse()
		var radius := L.extent(entry[L.KIND]).x*.5+.16
		for x in 2:
			for z in 2:
				var corner := Vector3(-11.5+8.*x,0.,-8.5+6.2*z)
				var rel := inverse*corner
				if absf(rel.z)<.185 and absf(rel.x)<radius:
					support |= 1<<(x+2*z)
		if support==15: return true
	return false

func apply(plot: Dictionary) -> void:
	build_edge(plot.wings)
	if visible:
		game.bounds = area
	var change_cover: bool = mint!=(1 in game.book.data.owned)
	mint = 1 in game.book.data.owned
	night = plot.night
	var supports := supporting_tables(plot)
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
					pieces[uid].position = world_position(r,supports)
					pieces[uid].rotation.y = L.spin(r)
					rows[uid] = r.duplicate()
					continue
			remove_piece(uid)
		put(r,supports)
	ceiling_supported = game.field_art.enabled and supports_attic()
	attic.visible = ceiling_supported and not decorating
	game.calendar.needs_render = true
	mood(visible and (night or game.calendar.darkness()>0.18))
	daylight.update(self,game,true)

static func world_position(r: Array,plot: Dictionary={}) -> Vector3:
	var point := L.point(r)
	var table := L.support(plot,r)
	var y: float = [0.077,0.124,0.085][L.layer(r[L.KIND])]
	if not table.is_empty():
		y += L.table_height(table,r)+.002
	return Vector3(point.x,y,point.y)
