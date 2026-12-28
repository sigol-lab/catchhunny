extends "res://tests/render_route.gd"
## Drive from outside the prefetch radius toward a village job. This
## windowed test times every rendered frame, including streaming work.
## Add --through-gate for a full keyboard approach to a removal (3, 10, 11).
var first_seen := false
var cold_frame := -1
var warm_frame := -1
var address := 14
var car
var origin := Vector3.ZERO

func post():
	var before := last
	super.post()
	if not watch or not before: return
	var now: int = Engine.get_physics_frames()
	if g.visit.preview and not first_seen:
		first_seen = true
		cold_frame = now
		print("approach first preview ",address," at ",now," duration_us ",last-before," pos ",car.position," speed ",car.speed)
	if g.visit.preview and not g.visit.preview.streaming and warm_frame<0:
		warm_frame = now
		print("approach field ",address," at ",now," duration_us ",last-before," distance ",g.site.distance(car.position,g.site.gate()))

func start():
	if DisplayServer.get_name()=="headless":
		print("FAIL window required")
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.is_valid_int(): address = arg.to_int()
	if "--cold-control" in OS.get_cmdline_user_args(): preload("res://village/paint_start.gd").loaded = true
	set_meta("practice_job",41)
	set_meta("practice_layout",Layout.FREE)
	var enter := "--through-gate" in OS.get_cmdline_user_args()
	if enter and address not in [3,10,11]:
		print("FAIL select removal 3, 10 or 11 for --through-gate")
		quit(1)
		return
	var t := Time.get_ticks_msec()
	root.add_child(g)
	if not "--cold-control" in OS.get_cmdline_user_args():
		var warm: SubViewport = g.cam.get_node_or_null("InitialSurfaces")
		check(warm!=null,"shader pass")
		if warm:
			check(warm.world_3d!=g.get_world_3d() and warm.get_camera_3d()!=null,"separate lighting scene")
			check(warm.render_target_update_mode==SubViewport.UPDATE_ONCE and warm.msaa_3d==root.msaa_3d,"one draw with matching MSAA")
			var lamp := 0
			var beam := 0
			var road := 0
			var tracks := 0
			var glass := 0
			var ornaments := 0
			var cabinets := 0
			var panes := 0
			for node in warm.get_children():
				if node is OmniLight3D: lamp = node.light_cull_mask
				if node is SpotLight3D: beam = node.light_cull_mask
				if node is MultiMeshInstance3D and node.material_override==preload("res://village/passers.gd").windscreen():
					if node.multimesh.use_colors and not node.multimesh.use_custom_data: glass |= node.layers
				if node is GeometryInstance3D and node.material_override is ShaderMaterial:
					var program: Shader = node.material_override.shader
					if program==preload("res://village/clearcoat.gdshader"):
						if node is MeshInstance3D: cabinets |= node.layers
						if node is MultiMeshInstance3D and not node.multimesh.use_colors and not node.multimesh.use_custom_data:
							panes |= node.layers
					if node is MultiMeshInstance3D and program==preload("res://village/keepsake.gdshader"):
						if node.multimesh.use_colors and not node.multimesh.use_custom_data: ornaments |= node.layers
					if node is MeshInstance3D and program==preload("res://village/paving.gdshader"):
						road |= node.layers
					if node is MultiMeshInstance3D and node.multimesh.use_custom_data and program==preload("res://village/track.gdshader"):
						tracks |= node.layers
			check(lamp!=0 and beam!=0 and lamp!=beam and (lamp&beam)!=0,"street lamps and vehicle beams")
			check(cabinets==3 and ornaments==3 and panes==3,"single and batched glass, painted props with sun and lamps")
			check(road==15 and tracks==15 and glass==15,"pavement, tread and windscreens in all four lighting combinations")
	await RenderingServer.frame_post_draw
	load_ms = Time.get_ticks_msec()-t
	await ticks(12)
	check(not g.cam.has_node("InitialSurfaces"),"warmup released")
	check(g.solo and g.book.memory_only and not g.link.active and not g.cloud,"isolated")
	g.solo.follow = false
	var s = g.site
	car = s.rigs[3]
	var road: Vector2 = s.Roads.road(address)
	var direction := -1. if road.x>0. else 1.
	if absf(road.x)>408.: direction *= -1.
	origin = Vector3(road.x-direction*263.,0,road.y+direction*1.84)
	Layout.place(car,origin,-direction*PI/2.)
	Layout.near_door(g,0,car,-1)
	g.players[1].position = origin+Vector3.BACK*4.2
	g.players[1].force_update_transform()
	s.new_ticket(address)
	await ticks(44)
	check(not g.visit.preview,"before streaming")
	await tap(KEY_F)
	check(car.pilot==0,"driver")
	await ticks(46)
	RenderingServer.frame_post_draw.connect(post)
	watch = true
	record("outside")
	await ticks(42)
	record("approach")
	if enter:
		await through_gate(s,road,direction)
	else:
		pedal(KEY_W,true)
		await ticks(336)
		pedal(KEY_W,false)
		await ticks(40)
		record("coast")
		await ticks(102)
	watch = false
	RenderingServer.frame_post_draw.disconnect(post)
	stats()
	var travelled: float = (car.position+g.visit.centre).distance_to(origin)
	print("approach site ",address," travelled ",travelled," duration_frames ",warm_frame-cold_frame)
	if address==45 and g.visit.preview:
		var set_lights = g.visit.preview.site
		for l in set_lights.lights:
			check(not l.visible and l.light_energy==0.,"preview light")
		# Stand the isolated preview worker at the first pole and compare
		# the first repair with an immediate switch-off beyond its radius.
		var bulb: OmniLight3D = set_lights.lights[0]
		set_lights.actor(0).position = bulb.position
		set_lights.fixes[0] = 1.
		var before := Time.get_ticks_usec()
		set_lights.refresh()
		check(bulb.visible and bulb.light_energy>.0,"lit lantern")
		await RenderingServer.frame_post_draw
		print("light_first_us ",Time.get_ticks_usec()-before)
		set_lights.actor(0).position += Vector3.RIGHT*20.
		set_lights.refresh()
		check(not bulb.visible,"distant lantern")
		set_lights.fixes[0] = 0.
		set_lights.refresh()

	check(travelled>48. and first_seen and warm_frame>=0,"route and field")
	if enter:
		check(g.street_plot and g.job==address and transition>0,"registered at the requested house")
		check(g.seat[0] and g.street()==s and g.visit.centre==s.Roads.origin(address),"driver kept")
	if not errors: print("PASS rendered road approach in solo, job ",address)
	g.close_game()

# Only the initial car, crew and ticket are staged. Use the keys to drive
# from outside the preview radius, brake, turn, cross and come to a stop.
func through_gate(s,road: Vector2,direction: float):
	var turn := false
	var held := [false,false,false]
	var keymap := [KEY_W,KEY_A,KEY_D]
	for step in 3850:
		if g.street_plot: break
		var spot: Vector3 = car.position+g.visit.centre
		var left := (road.x-spot.x)*direction
		if section=="approach" and left<95.: record("turnoff")
		if left<4.85: turn = true
		if turn and spot.z<road.y-9. and section!="gate": record("gate")
		var goal := Vector2(road.x,spot.z-7.) if turn else Vector2(spot.x+direction*7.,road.y+direction*1.8)
		var delta := goal-Vector2(spot.x,spot.z)
		var error := wrapf(atan2(-delta.x,-delta.y)-car.rotation.y,-PI,PI)
		var top := 4.15 if turn else 5. if left<28. else 9.5
		var next := [car.speed<top,error>.045,error< -.045]
		for i in 3:
			if next[i]!=held[i]: pedal(keymap[i],next[i])
		held = next
		await physics_frame
	for i in 3:
		if held[i]: pedal(keymap[i],false)
	print("arrival ",car.position," job ",g.job," on property ",g.street_plot," ticket ",s.ticket)
	await ticks(5)
	record("settle")
	await ticks(146)
