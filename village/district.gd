extends Node3D
## Isolate editing work by chunk. Daylight, lamp positions and ride animation
## use the same world coordinates for residents, guests and the editor.
const L = preload("res://village/layout.gd")
const C = L.C
const Art = preload("res://village/landscape.gd")
const Y := Vector3.UP
var art: Art
var scene
var game
var blocks := {}
var bloom := {}
var clearings := {}
var spinning := {}
var light_points := {}
var lamps := []
var evening := false
var night_factor := -1.0
var next_check := -1.0

# The renderer still considers thousands of already out-of-range instances
# every frame. Only gate fixed meshes directly on the permanent land. A
# facade, a player edit, a label or a vehicle has its own visibility rules.
const DETAIL_RANGE := 120.
const BLOCK := 96.
const STEP := 24.
class Backdrop:
	var center: Vector2
	var wake := 0.
	var sleep := 0.
	var live := true
	var parts: Array[GeometryInstance3D] = []

var background: Array[Backdrop] = []
var last_eye := Vector2.INF

func index_background():
	var bins := {}
	for part in scene.land.get_children():
		if not (part is MultiMeshInstance3D or part is MeshInstance3D): continue
		if not part.visible or part.get_child_count() or part.get_script(): continue
		var end: float = part.visibility_range_end
		# Reactivating an instance can reset the engine's hysteresis.
		# Keep long views, road spans and tree lines on their original path.
		if end<=0. or end>=DETAIL_RANGE: continue
		var box: AABB = part.transform*part.get_aabb()
		var mid := box.get_center()
		var pos := Vector2(mid.x,mid.z)
		var reach: float = end+part.visibility_range_end_margin+box.size.length()*.5
		var key := Vector3i(floori(mid.x/BLOCK),ceili(reach/BLOCK),floori(mid.z/BLOCK))
		var group: Backdrop = bins.get(key)
		if not group:
			group = Backdrop.new()
			group.center = Vector2(key.x+.5,key.z+.5)*BLOCK
			background.append(group)
			bins[key] = group
		# Include the full batch bounds, Godot's margin, the next camera
		# step and a spare step. Do not change the renderer's own LOD.
		var radius := reach+pos.distance_to(group.center)+STEP*2.
		group.wake = maxf(group.wake,radius*radius)
		group.sleep = maxf(group.sleep,(radius+STEP)*(radius+STEP))
		group.parts.append(part)
	# Follow the final player, editor or viewfinder camera for this frame.
	process_priority = 100
	set_process(not background.is_empty())

func _process(_dt: float):
	if background.is_empty() or not is_visible_in_tree(): return
	var camera := get_viewport().get_camera_3d()
	if camera: show_nearby(scene.land.to_local(camera.global_position))

func show_nearby(eye: Vector3):
	var at := Vector2(eye.x,eye.z)
	if not at.is_finite() or at.distance_squared_to(last_eye)<STEP*STEP: return
	last_eye = at
	for group in background:
		var live := at.distance_squared_to(group.center)<=(group.sleep if group.live else group.wake)
		if live==group.live: continue
		group.live = live
		for part in group.parts: part.visible = live

func setup(s,source: Art):
	scene = s
	game = scene.game
	art = source
	if art.collection.enabled: index_background()
	else: set_process(false)
	spinning[&"fixed"] = []
	light_points[&"fixed"] = art.lights
	for rotor in art.rotors:
		rotate_prop(self,rotor[0],rotor[1],rotor[2],&"fixed")
	for i in 8:
		var light := OmniLight3D.new()
		light.omni_range = 9.4
		light.omni_attenuation = 1.36
		light.light_color = Color("ffbd6c")
		light.light_energy = 1.15
		light.shadow_enabled = false
		add_child(light)
		light.hide()
		lamps.append(light)
	rebuild([],[])
	daylight(1 if game.village.layout.night else 0)

func rotate_prop(parent: Node3D,pose: Transform3D,kind: int,dye: int,tile):
	var spin: Node3D = game.group(parent)
	spin.transform = pose.translated_local(Art.HINGES[kind][0])
	var hinges := art.moving_parts(spin,kind,Transform3D.IDENTITY,dye)
	art.compile(spin)
	spinning[tile].append([spin,kind,spin.transform,hinges])

func rebuild(before: Array,after: Array):
	var dirty := {}
	if before.is_empty() and after.is_empty():
		for tile in blocks:
			dirty[tile] = true
		for row in game.village.layout.rows:
			if row[L.OUT]:
				dirty[art.cell(L.pose(row).origin)] = true
	for row in [before,after]:
		if row and row[L.OUT]:
			dirty[art.cell(L.pose(row).origin)] = true
	for tile in dirty:
		bake(tile)
	replant(before,after)
	evening = game.village.layout.night
	game.calendar.needs_render = true
	next_check = -1

# Ground and parking can both cover wildflowers. Re-evaluate from the final
# layout, including the adjoining cell when a long rotated piece crosses a seam.
func clear_patch(id: String,at: Vector2,half: Vector2):
	if clearings.get(id)==[at,half]: return
	var dirty := {}
	var zones := [[at,half]]
	if clearings.has(id): zones.append(clearings[id])
	for a in zones:
		var lo := art.cell(Vector3(a[0].x-a[1].x-1.,0,a[0].y-a[1].y-1.))
		var hi := art.cell(Vector3(a[0].x+a[1].x+1.,0,a[0].y+a[1].y+1.))
		for x in range(lo.x,hi.x+1):
			for z in range(lo.y,hi.y+1):
				var tile := Vector2i(x,z)
				if art.wildflowers.has(tile): dirty[tile] = true
	clearings[id] = [at,half]
	grow(dirty)

func cleared(p: Vector2) -> bool:
	for name0 in clearings:
		var a: Array = clearings[name0]
		var d: Vector2 = (p-a[0]).abs()-a[1]
		if d.x<.68 and d.y<.68: return true
	return false

func replant(before: Array,after: Array):
	var dirty := {}
	if not before and not after:
		for tile in art.wildflowers:
			dirty[tile] = true
	for row in [before,after]:
		if not row or not row[L.OUT]:
			continue
		var center := L.pose(row).origin
		var margin := Vector3.ONE*(L.extent(row).length()+0.948)
		var low := art.cell(center-margin)
		var high := art.cell(center+margin)
		for x in range(low.x,high.x+1):
			for z in range(low.y,high.y+1):
				var tile := Vector2i(x,z)
				if art.wildflowers.has(tile):
					dirty[tile] = true
	grow(dirty)

func grow(dirty: Dictionary):
	for tile in dirty:
		if bloom.has(tile):
			bloom[tile].free()
		var batch := Node3D.new()
		add_child(batch)
		bloom[tile] = batch
		for patch in art.wildflowers[tile]:
			if cleared(patch[0]): continue
			if patch.size()==3:
				if not game.village.index.covered(patch[0],0.948):
					if not art.planted(batch,patch[0],patch[2]):
						art.verge(patch[0],patch[1],patch[2])
			elif not game.village.index.covered(patch[0],.787):
				art.sprout(batch,patch[0],patch[1])
		art.collection.flush()
		art.compile(batch,false,null,art.TILE,true)
		for child in batch.get_children():
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			child.visibility_range_end = 62
			child.visibility_range_end_margin = 6

func bake(tile: Vector2i):
	if blocks.has(tile):
		blocks[tile].free()
		blocks.erase(tile)
		spinning.erase(tile)
		for point in light_points[tile]:
			art.hearths.erase(point)
		light_points.erase(tile)
	var rows := []
	for a in game.village.layout.rows:
		if a[L.OUT] and art.cell(L.pose(a).origin)==tile:
			rows.append(a)
	if rows.is_empty():
		return
	var body := StaticBody3D.new()
	add_child(body)
	body.collision_layer = 1
	var ids := []
	blocks[tile] = body
	spinning[tile] = []
	light_points[tile] = []
	for a in rows:
		var k: int = a[L.KIND]
		var trans := L.pose(a)
		art.hearth(body,trans,k)
		if k in [43,47,84,88]:
			rotate_prop(body,trans,k,a[L.DYE],tile)
		for f in C.feet(k):
			var pos: Vector3 = trans*(L.Town.point(f[0])+Y*f[2]*0.5)
			var size := Vector3(f[1].x,f[2],f[1].y)
			ids.append(a[L.ID])
			game.solid(body,pos,size).basis = trans.basis
		if k in [73,74]:
			var glow := trans*(Y*(.64 if k==73 else 1.28))
			light_points[tile].append(glow)
			art.hearths[glow] = 1. if k==73 else .36
		elif k<8:
			light_points[tile].append(trans*(Y*float(C.DATA[k][C.HEIGHT])*0.803))
	body.set_meta("plots",ids)
	for a in rows:
		if not art.improved_landmark(a[L.KIND],L.pose(a),body,a[L.DYE]):
			art.add(art.model(a[L.KIND],a[L.DYE]),L.pose(a))
	art.collection.flush()
	art.compile(body,true)

func daylight(fraction: float,leaving:=false):
	night_factor = fraction
	# Keep a full-detail shadow pass around the crew. Repeating the entire
	# town's caster list in four cascades is expensive on a laptop.
	game.day_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if leaving else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	game.day_sun.directional_shadow_split_1 = 0.1 if leaving else 0.263
	var depth := 52. if leaving else 58.
	game.day_sun.directional_shadow_max_distance = game.life.preferences.depth(depth) if "life" in game else depth
	for lamp in lamps:
		lamp.light_energy = 2.45*night_factor

func spin_now(dt: float):
	var t: float = scene.town_time()
	for group in spinning.values():
		for row in group:
			var n: Node3D = row[0]
			var initial: Transform3D = row[2]
			match row[1]:
				-1:
					var phase := t*.135
					n.basis = initial.basis*Basis(Vector3.BACK,phase)
					# The suspension follows its pin while the floor stays level.
					var upright := Basis(Vector3.BACK,-phase)
					for cabin in row[3]: cabin.basis = upright
				43: n.basis = initial.basis*Basis(Vector3.RIGHT,sin(t*2.062)*0.299)
				47: n.basis = initial.basis*Basis(Y,t*0.56)
				84: n.basis = initial.basis*Basis(Vector3.BACK,t*0.586)
				88: n.basis = initial.basis*Basis(Vector3.BACK,t*3.24)
	# Share the existing eight nearest lights with streets and buildings.
	# Campfires can flicker without allocating a light for every hearth.
	if night_factor>0.02:
		for light in lamps:
			if light.visible and art.hearths.has(light.position):
				var phase: float = light.position.x*.32+light.position.z*.21
				light.light_energy = art.hearths[light.position]*night_factor*(3.27+.52*sin(10.3*t+phase)+.38*sin(16.4*t-phase))
	next_check -= dt
	if next_check>0.0:
		return
	next_check = 0.24
	var near := []
	if night_factor>0.02:
		var focus: Vector3 = game.players[game.my].position+scene.datum
		if game.get("town_editor") and game.town_editor.active:
			focus = game.town_editor.focus
		for list in light_points.values():
			for p in list:
				if focus.distance_squared_to(p)<2304:
					near.append(p)
		near.sort_custom(func(a,b): return focus.distance_squared_to(a)<focus.distance_squared_to(b))
	for i in lamps.size():
		lamps[i].visible = i<near.size()
		if lamps[i].visible:
			lamps[i].position = near[i]
			var flame := art.hearths.has(near[i])
			lamps[i].light_color = Color("ff8937" if flame else "ffbd6c")
			lamps[i].omni_range = 4.65 if flame else 9.4
			if not flame:
				lamps[i].light_energy = 2.45*night_factor
