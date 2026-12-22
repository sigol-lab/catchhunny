extends SceneTree
# Reproducible views of the actual game. No player profile is loaded.
const Game = preload("res://yard.gd")
var g := Game.new()
var args := OS.get_cmdline_user_args()

func _initialize():
	call_deferred("start")

func shot(title: String):
	for i in 3:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("res://.tests/"+title+".png")
	print("Captured ",title)

func aim(target: Vector3,eye: Vector3):
	g.cam.position = target+eye
	g.cam.look_at(target)
	g.animate(1.0/60)

func start():
	root.add_child(g)
	g.set_physics_process(false)
	g.book.path = "res://.tests/field_capture_%d.json"%OS.get_process_id()
	g.online = true
	g.enter()
	g.album.folder = "res://.tests/album"
	for arg in args:
		if not arg.is_valid_int():
			continue
		var id := int(arg)
		g.set_process(true)
		g.configure_work(id,false)
		await physics_frame
		g.cam.follow(g,1.0)
		g.field_ui(8)
		await shot("field%d"%id)
		if id==40:
			g.minimap.enlarged = true
			await shot("track_map")
			g.minimap.enlarged = false
			g.toggle_board()
			g.pick_district(1)
			await shot("district")
			g.pick_district(2)
			await shot("district2")
			g.toggle_board()
		g.set_process(false)
		g.hud.hide()
		g.room_ui.hide()
		aim(Vector3(0,0,0),Vector3(0,39.0,24.1) if not g.site else Vector3(0,g.site.area.y*1.83,g.site.area.y*1.28))
		await shot("aerial%d"%id)
		if id==40:
			var r = g.site.rigs[4]
			g.players[0].position = r.position+Vector3(2,0,0)
			g.act(0,"ride")
			g.act(0,"strap")
			r.yaw_arm = 0.27
			r.update_gear()
			g.players[1].position = r.position+Vector3(1.96,0,1.95)
			g.players[1].rotation.y = -0.79
			aim(r.position+Vector3(0.23,1.06,1.83),Vector3(7.7,3.65,5.87))
			await shot("excavator")
			aim(Vector3(3,0.96,12.4),Vector3(-3,4.8,-10))
			await shot("farm_rigs")
			aim(Vector3(-10.5,0.98,-12.4),Vector3(-4,5.2,14))
			await shot("trucks")
		g.hud.show()
		g.room_ui.show()
		g.online = true
	quit()
