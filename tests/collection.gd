extends "res://tests/home.gd"
## New cabinet pages, real wallet, save codec, seating and animated parts.
## With --gallery (display required), check rendered extents and export a catalogue.
const X := [-900,-400,250,1275,1750]
const Z := [-1300,-600,75,725]
var gallery := false

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.path = "res://.tests/living_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.album.enabled = false
	g.online = true
	g.enter()
	g.started = true
	g.book.data.plot = {"v":1,"rev":0,"rows":[],"night":false,"wings":3}
	for p in 2:
		check(g.book.record(p,-1,3),"test income")
	g.configure_work(6,false)
	g.work_ui()
	var plot: Dictionary = g.home.layout
	var space := g.home.space
	var ui := g.planner
	gallery = "--gallery" in OS.get_cmdline_user_args()
	var kinds := []
	for page in L.KINDS:
		kinds.append_array(page)
	kinds.sort()
	check(kinds==range(111),"exactly one tab per object")
	ui.open()
	for i in 20:
		var k := i+41
		var j := i%10
		var group_id := 5+int(i/10.0)
		ui.category(group_id)
		check(ui.buttons[j].visible and ui.tabs[group_id].visible,"item visible "+L.title(k))
		ui.choose(j)
		ui.turn(1)
		ui.dye(1+i%6)
		check(ui.selection[L.KIND]==k and ui.selection[L.DYE]==1+i%6 and ui.preview.get_child_count()>4,"preview "+L.title(k))
		var x: int = X[i%5]
		var z: int = Z[int(i/5.0)]
		ui.clear_selection()
		var cmd := "home/set,0,%d,%d,%d,0,0,1,%d"%[k,x,z,i]
		g.decide(i%2,cmd)
		g.decide(1-i%2,cmd)
		if int(g.home.layout.rev)!=i+1 or not space.pieces.has(i+1):
			check(false,"rejected "+L.title(k))
			quit(1)
			return
		var part: StaticBody3D = space.pieces[i+1]
		check((part.find_children("*","CollisionShape3D",true,false).size()==1)==(k!=45),"rug walkable, solid furniture "+str(k))
		if gallery:
			envelope(part,k)
	plot = g.home.layout
	check(plot.rows.size()==20 and g.book.data.cash==290 and g.book.data.rows.size()==22,"20 purchases, no duplicate charges")
	check(L.clean(JSON.parse_string(JSON.stringify(plot)))==plot,"roundtrip 20 models")
	check(space.moving.size()==4 and space.lamps.size()==4,"moving parts, light sources")
	space.mood(true)
	for lamp in space.lamps.values():
		check(lamp.visible and lamp.light_energy>0,"glowing model")
	space.mood(false)
	if gallery:
		ui.choose(9)
		ui.pointer = g.cam.unproject_position(Vector3(-4,.08,3.5))
		ui.ghost()
		await capture("living20_ui")
	ui.close()
	for k in [41,42,43,60]:
		await seats(k)
	var row: Array = g.home.layout.rows[6]
	g.decide(0,"home/set,7,47,0,0,0,0,0,%d"%row[L.REV])
	check(L.stock(g.home.layout,47)==1 and not space.moving.has(7) and not space.lamps.has(7),"store aquarium")
	g.decide(1,"home/set,0,47,-400,-600,6,3,1,%d"%int(g.home.layout.rev))
	check(space.moving.has(7) and space.lamps.has(7) and g.book.data.cash==290 and g.home.layout.rows[6][L.DYE]==3,"reuse and recolor")
	var restored = g.Wallet.new()
	restored.path = g.book.path
	restored.load_book()
	check(restored.data.plot==g.home.layout and restored.data.cash==290,"reload all 20 and remaining coins")
	if gallery:
		await catalogue()
	g.sound.stop_all()
	g.online = false
	g.started = false
	if DisplayServer.get_name()!="headless":
		# Allow the audio mixer to release the loop playbacks in fixed-fps runs.
		OS.delay_msec(175)
	g.queue_free()
	await process_frame
	await process_frame
	if not failed:
		print("PASS 111 unique items, 20 purchases, 3910 shared coins, 4 moving parts, lighting, 7 seats, dye, storage and reload")
	else:
		print("FAIL ",failed," living checks")
	quit(0 if failed==0 else 1)

func seats(k: int):
	var uid := k-40 if k<61 else k-60
	var b: Node3D = g.home.space.pieces[uid]
	for p in 2:
		g.players[p].global_position = b.to_global(Vector3((float(p)-.5)*1.04,.03,1.31))
		g.players[p].force_update_transform()
	await physics_frame
	for p in 2:
		check(g.home.sit(p)==(k not in L.SINGLE or not p),"seat #%d player %d"%[k,p])
	g.tick(1.0/60)
	g.animate(1.0/60)
	check(g.home.seated==[uid,-1 if k in L.SINGLE else uid],"seating "+str(k))
	if k==60:
		var before: Vector3 = g.players[0].position
		var old: int = g.home.layout.rev
		g.decide(0,"home/set,20,60,0,0,0,0,0,20")
		check(g.home.layout.rev==old,"occupied swing")
		for f in 55:
			g.calendar.advance(1.0/60)
			g.tick(1.0/60)
			g.animate(1.0/60)
		var swing: Node3D = g.home.space.moving[uid]
		check(before.distance_to(g.players[0].position)>.05,"swing moves both riders")
		for p in 2:
			var local := swing.to_local(g.players[p].global_position)
			check(absf(local.z-.31)<.001 and absf(absf(local.x)-.51)<.001,"rider tracks seat")
		# Even a delayed guest snapshot cannot pull the pair away from the
		# visible seat. A furniture update can also arrive after the packet.
		var target = g.target
		g.target = [Transform3D.IDENTITY,Transform3D.IDENTITY,g.truck.transform,g.sofa.transform]
		var original := g.home.seated.duplicate()
		g.home.seated[0] = 202
		check(not g.home.attach_rider(0),"no crash when the furniture packet is late")
		g.home.seated = original
		g.view.render(g,.25)
		check(absf(g.players[0].position.distance_to(g.players[1].position)-1.02)<.002,"guest swing spacing")
		check(absf(swing.to_local(g.players[1].position).z-.31)<.001,"guest attached while interpolating")
		g.target = target
		if gallery:
			hide_ui()
			g.cam.current = true
			g.cam.global_position = b.to_global(Vector3(1.38,1.88,3.84))
			g.cam.look_at(b.to_global(Vector3.UP*1.27))
			await capture("living20_swing")
	for p in 2:
		if g.home.seated[p]>0:
			g.decide(p,"jump")
	check(g.home.seated==[-1,-1],"stand up")

func envelope(part: Node3D,k: int):
	var bounds := AABB()
	for node in part.find_children("*","MultiMeshInstance3D",true,false):
		var mm: MultiMesh = node.multimesh
		var rel: Transform3D = part.global_transform.affine_inverse()*node.global_transform
		for i in mm.instance_count:
			bounds = bounds.merge(rel*mm.get_instance_transform(i)*mm.mesh.get_aabb())
	var size := L.extent(k)
	# The new kit has one continuous LOD mesh and, on some pieces, a
	# second rotating group. Measure both, ignoring fire particle proxies.
	for node in part.find_children("*","MeshInstance3D",true,false):
		if not node.mesh or not (node.mesh.resource_name.begins_with("room_") or node.name=="Glass"): continue
		var rel: Transform3D = part.global_transform.affine_inverse()*node.global_transform
		bounds = bounds.merge(rel*node.mesh.get_aabb())
	var room := AABB(Vector3(-size.x*.5,0,-size.z*.5),size).grow(.084)
	if not room.encloses(bounds):
		print("bounds ",k," ",bounds," vs ",size)
	check(room.encloses(bounds) and bounds.size.length()>.1,"model envelope "+L.title(k))

func hide_ui():
	g.hud.hide()
	g.room_ui.hide()
	g.minimap.hide()
	g.album.panel_buttons.hide()

func capture(tag: String):
	for j in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	check(img.save_png("res://.tests/%s.png"%tag)==OK,"save screenshot "+tag)

func catalogue(first:=41,count:=20,path:="res://.tests/collection20.png"):
	hide_ui()
	var stage := g.group(g,Vector3(0,75,0))
	var floor_mesh := g.box(stage,Vector3.DOWN*.13,Vector3(90,.09,90),"f3dcb8")
	var overlay := CanvasLayer.new()
	g.add_child(overlay)
	var name_tag := g.label_at(overlay,"",400,618,34,"372e33")
	name_tag.size = Vector2(480,48)
	name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var price := g.label_at(overlay,"",400,663,24,"824724")
	price.size = Vector2(480,38)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var sheet := Image.create(1800,360*ceili(count/5.),false,Image.FORMAT_RGB8)
	for i in count:
		var k := first+i
		name_tag.text = L.title(k)
		price.text = "%s    ·    %d 코인"%[L.GROUPS[5+int((k-41)/10.)],L.price(k)]
		var stand := g.group(stage)
		g.planner.Art.decorate(g,stand,k,0)
		var sz := L.extent(k)
		var width := maxf(sz.x+.25*sz.z,sz.y+.27*sz.z)
		var tint: String = ["f6e3bd","cee8d9","f5d1ba","e3d9ef","cce7ed"][(i+int(i/5.))%5]
		floor_mesh.material_override = g.paint(Color(tint).darkened(.145).to_html(false))
		g.cylinder(stand,Vector3.DOWN*.045,width*.535,.09,"fff3d5")
		g.cam.size = width*1.59
		var focus := stage.position+Vector3.UP*(sz.y*.495-.13*width)
		g.cam.global_position = focus+Vector3(2.8,9.5 if k in [45,74,78,108] else 3.65 if k>=61 else 2.7,6.82)
		g.cam.look_at(focus)
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var tile := img.get_region(Rect2i((img.get_width()-img.get_height())>>1,0,img.get_height(),img.get_height()))
		tile.convert(Image.FORMAT_RGB8)
		tile.resize(360,360,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(tile,Rect2i(0,0,360,360),Vector2i((i%5)*360,int(i/5.)*360))
		stand.free()
	check(sheet.save_png(path)==OK,"catalogue")
