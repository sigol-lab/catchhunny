extends Node3D
const Space = preload("res://jobs/space.gd")
const Catalog = preload("res://furniture.gd")
const Screens = preload("res://jobs/dividers.gd")
const Hillside = preload("res://jobs/hillside.gd")
var style := 0
var roadside := false
var ivy := false
var hill: Hillside
var screens: Screens
const AREA := Rect2(-16,-75,32,95)
const START_CENTER := Vector3(0,0,-3)
const END_CENTER := Vector3(0,0,-58)
const ROOMS_Z := [4.5,14.5,-54.5,-64.5]
const ROAD := "b99577"
const FENCE := "ffecc1"
var g
var ground := StaticBody3D.new()
var labels := []
var walls := Node3D.new()
var cutaways := []
var tinted := {}
var room_build := false
var receiver := []
var gates := []
var room_fronts := []
var panels: Array[StaticBody3D] = []
var shattered := 0
var removed := 0
# Street variants reuse the cached house. Leave the original wall intact
# outside the scaffold job and reserve the *last* bit for its extra pane.
var courtyard_wall: CollisionShape3D
var courtyard_face: MeshInstance3D
var courtyard_trim: StaticBody3D
var courtyard_index := -1
var courtyard_open := false
var fragments := []
var glass := StandardMaterial3D.new()
const OPENINGS := [-0.84,-1.94,1.64,-1.55]
const WIDTHS := [2.28,2.08,1.91,1.84]
var start_map := []
var target_map := []
var signs := []
var badge_font := SystemFont.new()

func sign_text(owner: Node3D, where: Vector3, text: String, tint: String, size := 0.0056) -> Label3D:
	var tag := Label3D.new()
	owner.add_child(tag)
	tag.font = badge_font
	tag.text = text
	tag.font_size = 52
	tag.pixel_size = size
	tag.modulate = Color("fffaf3")
	tag.outline_modulate = Color(tint)
	tag.outline_size = 18
	tag.position = where
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.visibility_range_end = 19
	tag.no_depth_test = false
	return tag

func barrier(pos: Vector3, size: Vector3, color: String, draw_mesh := true) -> CollisionShape3D:
	var hull: CollisionShape3D = g.solid(ground,pos,size)
	if draw_mesh:
		g.box(walls if room_build else self,pos,size,color,0.066)
	return hull

func room_z(index: int, end: bool) -> float:
	var z: float = ROOMS_Z[index/2+(2 if end else 0)]
	return -119.0-z if ivy and end else z

func room_coordinates(i: int, end: bool) -> Vector3:
	var room := floori(i/5.0)
	var s := -1 if room%2==0 else 1
	var depth := room_z(room,end)
	# Deliberately exchange the positions of small and large items at the new address.
	var j: int = [1,0,3,2,4][i%5] if end else i%5
	var x: float = [8.86,13.26,8.86,13.26,11.04][j]
	var z: float = [-2.31,-2.31,2.31,2.31,0.18][j]
	if end and j==4:
		x += 0.36
	return Vector3(x*s,Hillside.rise(s<0,end) if hill else 0.0,depth+(-z if ivy and end else z))

func surface(pos: Vector3) -> float:
	return hill.surface(pos) if hill else 0.0

func build(game, design := 0) -> void:
	for step in begin_build(game,design):
		step.call()

# Share the construction order between an immediate start and a preview.
# Only the preview keeps the remaining steps, and drops them on cancel.
func begin_build(game,design: int) -> Array[Callable]:
	g = game
	roadside = game.street_plot
	style = design
	ivy = design==1
	if design==2:
		hill = Hillside.new()
		add_child(hill)
	name = "MillHill" if hill else "IvyCourt" if ivy else "HunnyCrossing"
	if ivy:
		screens = Screens.new()
		add_child(screens)
	badge_font.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR"])
	add_child(ground)
	add_child(walls)
	glass.albedo_color = Color("73dce290")
	glass.roughness = 0.21
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	barrier(Vector3(0,-0.52,-27.5),Vector3(32 if g.street_plot else 180,1.04,95 if g.street_plot else 204),"7cb86e").set_meta(&"base_floor",true)
	var steps: Array[Callable] = [build_edge.bind(-1),build_edge.bind(1),build_road]
	for n in 8: steps.append(build_section.bind(n))
	steps.append(build_receivers)
	if hill:
		for side in [-1,1]:
			var mill := Vector3(side*10.6,0,-12.65 if side<0 else -43.4)
			steps.append(hill.mill_house.bind(g,mill,side))
			steps.append(hill.pond.bind(self,mill,side))
			steps.append(hill.waterwheel.bind(g,mill))
	steps.append(finish_build)
	return steps

func build_edge(s: int):
	barrier(Vector3(s*16.24,1.25,-27.5),Vector3(0.48,2.5,95),FENCE,false)
	var access: bool = g.street_plot and s>0
	if access:
		for wing in [-1,1]:
			barrier(Vector3(wing*12.1,1.25,20.25),Vector3(7.8,2.5,0.5),FENCE,false)
			g.box(self,Vector3(wing*12.1,0.7,20),Vector3(7.8,0.23,0.16),FENCE)
	else:
		barrier(Vector3(0,1.25,-27.5+s*47.75),Vector3(32,2.5,0.5),FENCE,false)
		g.box(self,Vector3(0,0.7,-27.5+s*47.5),Vector3(32,0.23,0.16),FENCE)
	g.box(self,Vector3(s*16,0.7,-27.5),Vector3(0.16,0.23,95),FENCE)
	for z in range(-74,21,3):
		g.box(self,Vector3(s*16,0.56,z),Vector3(0.24,1.19,0.24),FENCE)
		if z%2==0:
			g.tree(Vector3(s*18.8,0,z),self)
	for x in range(-15,16,3):
		if access and abs(x)<=9:
			continue
		g.box(self,Vector3(x,0.56,-27.5+s*47.5),Vector3(0.24,1.19,0.24),FENCE)
		if x%2==0:
			g.tree(Vector3(x,0,-27.5+s*50),self)

func build_road():
	if not g.street_plot and g.field_art.enabled: g.field_art.skyline(self,16.,47.5,false,false,Vector3(0,0,-27.5))
	g.field_art.pave(g.box(self,Vector3(0,0.002,-27),Vector3(12,0.017,94),ROAD,0),g.field_art.TAR,"737a76")
	for i in range(-71,18,3):
		g.box(self,Vector3(0,0.017,i),Vector3(0.12,0.015,1.65),FENCE,0)
	for z in [5,-60]:
		g.field_art.pave(g.box(self,Vector3(0,0.016,z),Vector3(31.97,0.016,29),"d2aa83",0),g.field_art.BRICK,"c49b78")
	for z in [-21,-32,-41]:
		var s := -1 if z==-32 else 1
		barrier(Vector3(10.25*s,0.6,z),Vector3(11.5,1.2,1.2),"518346",false)
		for k in 7:
			g.field_art.stamp(self,"garden","privet",g.field_art.pose(Vector3((5.18+1.73*k)*s,0.,z),0.,Vector3(.936,1.233,1.022)),114.)
		for k in range(-4,5):
			g.box(self,Vector3(k,0.026,z),Vector3(0.95,0.02,0.73),"ffca5b" if k%2 else "fff2cf",0)
		for k in 3:
			var x := (1.32+k*1.3)*s
			g.box(self,Vector3(x,0.38,z),Vector3(1.24,0.76,0.77),g.RED,0.075)
			g.box(self,Vector3(x,0.43,z),Vector3(1.25,0.18,0.78),FENCE)
		barrier(Vector3(2.63*s,0.5,z),Vector3(3.89,1,0.79),FENCE,false)
	for s in [-1,1]:
		for k in range(5):
			var z := -12-k*8
			if hill and ((s<0 and k==0) or (s>0 and k==4)):
				continue
			g.tree(Vector3(s*(11.7+k%2),0,z),self)
			for j in 3:
				g.field_art.stamp(self,"garden","azalea" if j%2 else "hydrangea",g.field_art.pose(Vector3(s*(10+j),0.,z+2.6),j),81.)
		for z in [-9,-47]:
			g.box(self,Vector3(5.5*s,2.57,z),Vector3(0.18,5.14,0.18),g.WOOD)
			g.box(self,Vector3(4.81*s,4.76,z),Vector3(1.79,0.84,0.21),g.TEAL)
			for side in [-1,1]:
				var road_sign := sign_text(self,Vector3(4.81*s,4.79,z+0.126*side),"출발" if z==-9 else "새집",g.TEAL,0.0085)
				road_sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
				road_sign.rotation.y = PI if side<0 else 0.0
				road_sign.double_sided = false
				road_sign.visibility_range_end = 30

func build_section(n: int):
	var room := n%4
	var destination := n>=4
	room_build = true
	if hill:
		build_raised_room(room,destination)
	else:
		build_room(room,destination)
	room_build = false
	if room==3:
		var dock_z := END_CENTER.z if destination else START_CENTER.z
		for s in [-1,1]:
			g.box(self,Vector3(3*s,0.034,dock_z),Vector3(0.14,0.015,8.5),FENCE,0)
			g.box(self,Vector3(0,0.034,dock_z+4.24*s),Vector3(6,0.015,0.14),FENCE,0)

func build_receivers():
	if courtyard_wall: build_courtyard()
	for i in 20:
		start_map.append(room_coordinates(i,false))
		target_map.append(room_coordinates(i,true))
		var dest: Vector3 = target_map[i]
		var patch: Node3D = g.group(self,dest)
		receiver.append(patch)
		var size: Vector3 = Catalog.DATA[i][2]
		var color: String = Catalog.COLORS[i/5]
		g.box(patch,Vector3(0,0.047,0),Vector3(size.x+0.3,0.014,size.z+0.3),color,0)
		g.box(patch,Vector3(0,0.059,0),Vector3(size.x+0.17,0.014,size.z+0.17),FENCE,0)
		var label := sign_text(patch,Vector3(0,0.19,0),"%02d"%[i+1],color,0.0046)
		label.visibility_range_end = 13.0
		labels.append(label)
	if ivy:
		g.batch_props(screens)
		assert(screens.leaves.size()==Screens.COUNT)

func finish_build():
	if hill: g.batch_props(hill)
	g.batch_props(self)
	for piece in walls.get_children():
		if piece.position.y<0.16 or piece.get_aabb().size.y<0.04:
			continue
		var material: StandardMaterial3D = piece.material_override
		if not tinted.has(material):
			var tint: StandardMaterial3D = material.duplicate()
			tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tint.albedo_color.a = 0.17
			tinted[material] = tint
		var aabb: AABB = piece.transform*piece.get_aabb()
		cutaways.append([piece,aabb.grow(0.35),material,tinted[material],false])

func sightline(camera: Camera3D) -> void:
	# Fade only the nearby geometry between the camera and the hands/players.
	# Physics bodies and all other players' views are unchanged.
	var points: Array[Vector3] = []
	for i in 2:
		var person: Vector3 = g.players[i].position
		if g.seat[i] or person.distance_to((camera.position-global_position))>14.4:
			continue
		points.append(person+Vector3.UP*0.44)
		points.append(person+Vector3.UP*1.34)
		if g.moving_job() and g.grabbing[i]>=0:
			points.append(g.loads[g.grabbing[i]].position)
			points.append(g.grip_world(g.grabbing[i],g.grip_side[i]))
	if ivy:
		screens.sightline(camera,points)
	for item in cutaways:
		var block: AABB = item[1]
		if block.get_center().distance_squared_to((camera.position-global_position))>420:
			continue
		var fade := false
		for point in points:
			if block.intersects_segment((camera.position-global_position),point)!=null:
				fade = true
				break
		if item[4]!=fade:
			item[0].material_override = item[3] if fade else item[2]
			item[4] = fade

func build_raised_room(idx: int, destination: bool) -> void:
	var height := Hillside.rise(idx%2==0,destination)
	# The room owns wall meshes, shapes, signs and separate glass bodies.
	# Raise them together before batching and computing camera cutaways.
	var containers := [walls,ground,self]
	var first := [walls.get_child_count(),ground.get_child_count(),get_child_count()]
	build_room(idx,destination)
	for k in containers.size():
		var parent: Node3D = containers[k]
		for j in range(first[k],parent.get_child_count()):
			parent.get_child(j).position.y += height
	room_fronts[-1].y = height
	gates[-1].y = height
	hill.add_wing(self,idx,destination)

# Two connected wings around the loading court. The party walls have a
# second doorway. The glass verandas create an optional shorter way out.
func build_room(idx: int, destination: bool) -> void:
	var s := -1 if idx%2==0 else 1
	var z := room_z(idx,destination)
	var tint: String = Catalog.COLORS[idx]
	var x := s*11.1
	var reverse := destination and not ivy
	var inward := -1 if (idx<2)==reverse else 1
	var offset: float = OPENINGS[idx]*(-1 if reverse else 1)
	var gate: float = WIDTHS[idx]
	room_fronts.append(Vector3(s*6.34,0,z))
	gates.append(Vector3(s*6.34,0,z+offset))
	g.box(walls,Vector3(x,0.03,z),Vector3(9.6,0.021,9.83),Catalog.LIGHTS[idx],0)
	for k in range(-4,5):
		g.box(walls,Vector3(x,0.041,z+k*1.03),Vector3(9.46,0.003,0.021),"c59973",0)
	barrier(Vector3(s*15.77,1.41,z),Vector3(0.4,2.82,9.98),tint)
	for side in [-1,1]:
		var wall_z: float = z+side*4.92
		if side==inward:
			partition(6.26,11.53,wall_z,s,tint)
			partition(13.64,15.91,wall_z,s,tint)
		else:
			partition(6.26,15.91,wall_z,s,tint)
		var edge: float = offset+side*gate*0.5
		var half: float = (4.95-edge*side)*0.5
		var front := barrier(Vector3(s*6.34,1.13,z+edge+side*half),Vector3(0.25,2.26,half*2),tint)
		if roadside and style==0 and idx==0 and not destination and side>0:
			courtyard_wall = front
			courtyard_face = walls.get_child(-1)
		g.box(walls,Vector3(s*6.34,1.35,z+edge+side*0.06),Vector3(0.38,2.7,0.23),FENCE)
		# Recessed windows with a sill and a slatted sun shade.
		var pos := Vector3(s*15.53,1.75,z+side*2.46)
		g.box(walls,pos,Vector3(0.22,1.54,2.28),FENCE)
		g.box(walls,pos-Vector3.RIGHT*0.14*s,Vector3(0.11,1.38,2.12),"87babc")
		g.box(walls,pos-Vector3.RIGHT*0.21*s,Vector3(0.12,1.39,0.082),FENCE)
		g.box(walls,pos-Vector3.RIGHT*0.23*s,Vector3(0.12,0.09,2.14),FENCE)
		g.box(walls,pos-Vector3(s*0.16,0.79,0),Vector3(0.47,0.14,2.4),FENCE)
		for k in [-1,1]:
			g.box(walls,pos+Vector3(-s*0.19,0,k*1.28),Vector3(0.22,1.58,0.39),tint,0.09)
		if (idx!=0 or ivy) and (side==-inward or idx==3):
			var len_z := 2.33 if idx==0 else 3.16 if idx==1 else 3.68
			var wall := Vector3(s*11.04,1.02,z+side*(4.85-len_z/2))
			barrier(wall,Vector3(0.26,2.04,len_z),tint)
			g.box(walls,wall+Vector3.UP*1.04,Vector3(0.34,0.09,len_z+0.12),FENCE)
	# No solid lintel over the high furniture. Trim frames the opening.
	g.box(walls,Vector3(s*6.34,2.8,z+offset),Vector3(0.44,0.25,gate+0.58),FENCE)
	var tag := sign_text(self,Vector3(s*6.34,3.19,z+offset),("새집 " if destination else "")+Catalog.ROOMS[idx],tint,0.0051)
	tag.visibility_range_begin = 5.2
	tag.visibility_range_end = 15.0
	signs.append(tag)
	if ivy or idx in [1,3] or (idx==2 and destination):
		var at := Vector3(s*3.56,0,z+offset)
		if hill:
			# On the incline, the glass follows the height of the ramp.
			at.y = -Hillside.rise(s<0,destination)*(Hillside.TOP-absf(at.x))/Hillside.RUN
		else:
			g.box(walls,at+Vector3(s*1.33,0.034,0),Vector3(2.81,0.02,5.63),"d3b38f",0)
		for k in [-1,1]:
			var foot := Hillside.rise(s<0,destination)+at.y if hill else 0.0
			barrier(at+Vector3(0,1.03-foot*0.5,k*1.94),Vector3(0.24,2.06+foot,1.65),tint)
			g.box(walls,at+Vector3(0,2.09,k*1.94),Vector3(0.32,0.09,1.71),FENCE)
		if ivy:
			var turn := signi(int(offset*100))
			var corner := at+Vector3(1.42*s,1.03,turn*2.67)
			barrier(corner,Vector3(2.81,2.06,0.23),tint)
			g.box(walls,corner+Vector3.UP*1.06,Vector3(2.92,0.09,0.31),FENCE)
			if idx!=1:
				screens.make(g,at,s,-turn,tint)
			else:
				build_glass(at)
			if idx<2:
				build_glass(Vector3(12.58*s,0,z+inward*5),true)
		else:
			build_glass(at)

func partition(a: float,b: float,z: float,s: int,color: String) -> void:
	var pos := Vector3((a+b)*0.5*s,0.93,z)
	barrier(pos,Vector3(b-a,1.86,0.2),color)
	g.box(walls,pos+Vector3.UP*0.94,Vector3(b-a+0.06,0.1,0.24),FENCE)

func build_courtyard():
	# Keep the same extents on both sides of an actual 2.24 m opening.
	# Frame strips belong to the variant, not the static scenery batch.
	courtyard_index = panels.size()
	courtyard_trim = StaticBody3D.new()
	courtyard_trim.collision_mask = 0
	add_child(courtyard_trim)
	var center := courtyard_wall.position
	var width: float = (courtyard_wall.shape.size.z-2.24)*.5
	var size := Vector3(.25,2.26,width)
	for sign0 in [-1.,1.]:
		var pos: Vector3 = center+Vector3.BACK*sign0*(1.12+width*.5)
		g.solid(courtyard_trim,pos,size)
		g.box(courtyard_trim,pos,size,Catalog.COLORS[0],.066)
	build_glass(Vector3(center.x,.0,center.z),false,courtyard_trim)
	use_courtyard(false)

func use_courtyard(on: bool):
	if courtyard_index<0: return
	courtyard_open = on
	courtyard_wall.disabled = on
	courtyard_face.visible = not on
	courtyard_trim.visible = on
	courtyard_trim.collision_layer = 1 if on and visible else 0
	set_glass(shattered,false)

func panel_active(i: int) -> bool:
	return i>=0 and i<panels.size() and (i!=courtyard_index or courtyard_open)

func build_glass(at: Vector3, across := false, trim: Node3D = null) -> void:
	if not trim: trim = self
	var pane := StaticBody3D.new()
	add_child(pane)
	pane.position = at
	if across:
		pane.rotation.y = PI/2
	panels.append(pane)
	g.solid(pane,Vector3(0,1.03,0),Vector3(0.1,2.06,2.24))
	var face: MeshInstance3D = g.box(pane,Vector3(0,1.03,0),Vector3(0.09,2.06,2.24),FENCE)
	face.material_override = glass
	for k in [-1,1]:
		g.box(trim,at+pane.basis.z*k*1.16+Vector3.UP*1.08,Vector3(0.19,2.16,0.1),FENCE).rotation.y = pane.rotation.y
		g.box(pane,Vector3(0,1.25,k*0.55),Vector3(0.118,0.68,0.088),"e2fffc").rotation.x = 0.62
	g.box(trim,at+Vector3(0,2.12,0),Vector3(0.26,0.13,2.44),FENCE).rotation.y = pane.rotation.y

func hit_glass(pos: Vector3, reach: float) -> bool:
	for i in panels.size():
		if not panel_active(i) or (shattered|removed) & (1<<i):
			continue
		var gap := Space.local(self,panels[i],pos)
		if absf(gap.x)<reach and absf(gap.z)<1.17 and gap.y<2.2 and gap.y> -0.82:
			set_glass(shattered|(1<<i),true)
			return true
	return false

func set_glass(bits: int, effects: bool) -> void:
	for i in panels.size():
		var pane := panels[i]
		if effects and panel_active(i) and (bits & (1<<i)) and not (shattered & (1<<i)):
			var level: int = g.life.preferences.detail if "life" in g else 1
			var shards: int = [6,16,24][level]
			for n in shards:
				var k := n*16/shards
				var p := Space.point(self,pane,Vector3(0,0.3+0.45*(k/4),-0.84+0.56*(k%4)))
				var piece := preload("res://jobs/impact_fx.gd").splinter(self,p,n,true)
				var velocity := Vector3(sin(n*3.73)*2.7,1.35+cos(n*2.17),sin(n*1.1))
				fragments.append([piece,velocity,0.95])
		pane.visible = panel_active(i) and not ((bits|removed) & (1<<i))
		pane.collision_layer = 1 if pane.visible and visible else 0
	shattered = bits

func _process(dt: float) -> void:
	for i in range(fragments.size()-1,-1,-1):
		var a: Array = fragments[i]
		var n: Node3D = a[0]
		a[1].y -= dt*11.0
		n.position += a[1]*dt
		n.rotation += Vector3(2,5,9)*dt
		var floor_y := surface(n.position)+0.1
		if n.position.y<floor_y:
			n.position.y = floor_y
			a[1].y = absf(a[1].y)*0.35
		a[2] -= dt
		n.scale = Vector3.ONE*clampf(a[2]*3,0.01,1.0)
		if a[2]<=0:
			n.queue_free()
			fragments.remove_at(i)

func enable(on: bool) -> void:
	visible = on
	if courtyard_open: use_courtyard(false)
	ground.collision_layer = 1 if on else 0
	if ivy:
		screens.reset(on,g.guest_view)
	removed = 0
	set_glass(0,false)
	for a in fragments:
		a[0].queue_free()
	fragments.clear()
