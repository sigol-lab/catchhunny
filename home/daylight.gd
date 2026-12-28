extends RefCounted
## The window sees one moving sun. A single local batch holds the slanted
## six-pane projections and their soft shafts. No lightmaps in a mutable yard.
const L = preload("res://home/layout.gd")
const CAST = preload("res://village/windowlight.gdshader")
const LIMIT := 14
const LIGHTS := 8
var windows := {}
var fixtures := {}
var screens := {}
var paint: ShaderMaterial
var mm: MultiMesh
var count := 0
var axis := Vector3.ZERO
var changed := true
var last := -1.
var eye := Vector3.INF
var detail := -1
var lit := false
var cover: MeshInstance3D

func quad(st: SurfaceTool,lo: Vector3,hi: Vector3,beam: bool):
	var width := Vector3.RIGHT*.782
	var points := [lo-width,lo+width,hi+width,hi-width]
	var uv := [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]
	for id in [0,1,2,0,2,3]:
		st.set_color(Color(0,int(beam),0))
		st.set_uv(uv[id])
		st.set_normal(Vector3.UP)
		st.add_vertex(points[id])

func setup(s,g):
	# The open cellar has its own design view. Cover only the view through
	# its ground cut-out while editing the separate, original garden.
	cover = g.box(s,Vector3(-22,-.042,0),Vector3(16,.071,16),"8abb73",0)
	g.field_art.pave(cover,g.field_art.MEADOW,"77a762")
	cover.visibility_range_end = 125.
	cover.hide()
	if not g.field_art.enabled: return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	quad(st,Vector3(0,0,.626),Vector3(0,0,2.073),false)
	for h in [.974,1.408,1.84]:
		quad(st,Vector3(0,0,h),Vector3(0,h,0),true)
	var node := MultiMeshInstance3D.new()
	node.name = "WindowSun"
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.use_custom_data = true
	mm.instance_count = LIMIT
	mm.visible_instance_count = 0
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-18,-1,-24),Vector3(45,6,44))
	paint = ShaderMaterial.new()
	paint.shader = CAST
	paint.render_priority = 2
	node.material_override = paint
	s.add_child(node)

func forget(uid: int):
	windows.erase(uid)
	fixtures.erase(uid)
	screens.erase(uid)
	changed = true

func remember(uid: int,k: int,b: StaticBody3D):
	if k in L.SCREENS: screens[uid] = b
	if k==21: windows[uid] = b
	if k in L.LAMPS: fixtures[uid] = b
	changed = true

func nearest(nodes: Dictionary,origin: Vector3,cap: int) -> Array:
	if nodes.size()<=cap: return nodes.keys()
	var order := []
	var costs := []
	for id in nodes:
		var dist: float = nodes[id].position.distance_squared_to(origin)
		var idx := costs.bsearch(dist,false)
		if idx>=cap: continue
		costs.insert(idx,dist)
		order.insert(idx,id)
		if costs.size()>cap:
			costs.pop_back()
			order.pop_back()
	return order

func sync_lamps(s,origin: Vector3):
	# Keep steady assignments. A ninth light can take the place of a
	# removed lamp, or one now in a distant room. Reuse its light node.
	var keys := nearest(fixtures,origin,LIGHTS)
	var free_lamps := []
	for id in s.lamps.keys():
		if id not in keys:
			free_lamps.append(s.lamps[id])
			s.lamps.erase(id)
	for id in keys:
		if s.lamps.has(id): continue
		var lamp: OmniLight3D
		if free_lamps.is_empty():
			lamp = OmniLight3D.new()
			fixtures[id].add_child(lamp)
		else:
			lamp = free_lamps.pop_back()
			lamp.reparent(fixtures[id],false)
		var k: int = s.rows[id][L.KIND]
		lamp.position = Vector3(0,L.LAMPS[k][0],L.extent(k).z*.5+.225 if k in [44,47,57] else 0.)
		lamp.light_color = Color(L.LAMPS[k][1])
		lamp.omni_range = 2.28 if k==100 else (3.26 if k in [71,99,101,110] else 4.5)
		lamp.light_energy = .61 if k in [71,99,101,110] else 1.34
		lamp.visible = lit
		s.lamps[id] = lamp
	for light in free_lamps: light.queue_free()

func update(s,g,force:=false):
	var pos: Vector3 = g.players[g.my].position
	var level: int = g.life.preferences.effects() if g.life else 1
	var t: float = g.calendar.seconds
	if not force and not changed and level==detail and absf(t-last)<.21: return
	last = t
	if force or changed or eye.distance_squared_to(pos)>.51:
		sync_lamps(s,pos)
		eye = pos
	detail = level
	changed = false
	if not mm: return
	count = 0
	if s.visible and not s.decorating and not lit and not windows.is_empty() and g.day_sun:
		project(s,g,pos)
	mm.visible_instance_count = count

func project(s,g,pos: Vector3):
	var c = g.calendar
	var ray: Vector3 = -g.day_sun.global_basis.z
	if ray.y>=-.22: return
	var slope := Vector3(ray.x,0,ray.z)/(-ray.y)
	axis = slope
	var warmth: float = maxf(c.amber,1.-smoothstep(17.,282.,c.offset()))
	var clouds: float = c.intensity() if c.weather() in [c.RAIN,c.MIST,c.SNOW] else 0.
	paint.set_shader_parameter("strength",(1.-clouds*.86)*(.83+warmth*.51))
	paint.set_shader_parameter("tint",Color("fff0bf").lerp(Color("ffab63"),warmth))
	var cap: int = [4,8,LIMIT][detail]
	var physics: PhysicsDirectSpaceState3D = s.get_world_3d().direct_space_state
	# Only light through a window facing the sun. Stop at an opaque wall
	# or a cupboard rather than painting disconnected light behind it.
	for id in nearest(windows,pos,cap*2):
		var b: StaticBody3D = windows[id]
		var d := b.position.distance_to(pos)
		if d>18.: continue
		var flat := absf(b.basis.z.dot(slope))
		if flat<.187: continue
		var anchor := Vector3(b.position.x,.072,b.position.z)
		var query := PhysicsRayQueryParameters3D.create(anchor+Vector3.UP*1.37,anchor+slope*1.37,1,[b.get_rid()])
		var hit := physics.intersect_ray(query)
		if hit and hit.position.y>.17: continue
		var fade := smoothstep(.187,.62,flat)*(1.-smoothstep(11.,18.,d))
		mm.set_instance_transform(count,Transform3D(Basis(b.basis.x,Vector3.UP,slope),anchor))
		mm.set_instance_custom_data(count,Color(fade,fmod(id*.317,1.),float(detail>0),1.))
		count += 1
		if count>=cap: break
