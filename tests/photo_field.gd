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
		if id==41:
			g.minimap.enlarged = true
			await shot("village_map")
			g.minimap.enlarged = false
			g.players[0].position = g.site.residents[0].position+Vector3(-0.98,0.08,1.76)
			g.cam.follow(g,0.76)
			g.talk_here()
			await shot("conversation")
			g.dialogue.cancel()
			g.open_design()
			g.town_editor.choose_group(2)
			g.town_editor.choose(1)
			g.town_editor.focus = Vector3(5,0,14)
			g.town_editor.move_camera()
			await shot("town_edit")
			g.town_editor.close()
			var player_pos: Vector3 = g.players[0].position
			g.players[0].position = g.site.stall-Vector3.BACK*2.3
			g.book.data.cash = 1915
			g.talk_here()
			g.fair.random.seed = 644
			for mode in 3:
				g.elapsed += 4.0
				g.arcade.select_game(mode)
				g.arcade.start_round()
				g.arcade.elapsed = 3.2
				await shot("arcade%d"%mode)
			g.arcade.close()
			g.players[0].position = Vector3(-108.6,0.05,105.8)
			g.players[1].position = Vector3(-110.25,0.05,105.9)
			g.cam.follow(g,0.99)
			await shot("dealer")
			g.book.data.cash = 5135
			g.talk_here()
			for spec in g.motor_desk.ORDER:
				g.motor_desk.select(spec)
				await shot("spec%d"%spec)
				if spec==4:
					g.motor_desk.submit()
				elif spec==13:
					g.motor_desk.select_bay(1)
					g.motor_desk.submit()
			g.motor_desk.close()
			g.players[0].position = Vector3(-108.1,0.04,118.8)
			g.players[1].position = Vector3(-109.2,0.04,119.2)
			g.cam.follow(g,1)
			await shot("village_fleet")
			g.players[1].position = Vector3(0.956,0.04,5.8)
			g.players[0].position = player_pos
			g.village.layout.night = true
			g.site.avenue.evening = true
			g.site.avenue.daylight(1.0)
			g.site.avenue.next_check = 0
			await shot("town_night")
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
		if id in [48,49]:
			g.hud.show()
			g.site.flowing = 1
			for lane in 2:
				var r = g.site.rigs[lane]
				r.pilot = lane
				r.operating = true
				r.blade_down = true
				r.yaw_arm = [-0.555,0.555][lane]
				r.height = 0.225
				r.update_gear()
				g.site.hit_by[lane] = g.site.nozzle(r)
			g.site.reseat()
			g.panel_hold = 4.0
			g.cam.follow(g,2.0)
			g._process(0.0167)
			await shot("fire%d"%id)
			g.hud.hide()
		if id==45:
			g.hud.show()
			for lane in 2:
				var r = g.site.rigs[lane]
				var base: int = lane*48+(3 if lane==0 else 4)
				for j in range(base):
					g.site.fixes[j] = 1.0
				g.site.recount()
				r.pilot = 0
				r.rider = 1
				r.operating = true
				var delta: Vector3 = g.site.lanterns[base].position-r.position
				if lane==0:
					delta -= Vector3(0,1.893+1.106+0.125,1.523-0.39)
					r.height = atan2(delta.y,g.site.flat(delta).length())
					r.yaw_arm = atan2(delta.x,delta.z)
					r.reach = delta.length()
				else:
					r.position = g.site.curb(1,0)
					delta = g.site.lanterns[base].position-r.position
					r.height = delta.y-0.761-0.117-1.106
					r.reach = delta.z-0.86
				r.update_gear()
				g.site.reseat()
				g.site.focus[lane] = g.site.nearest_lantern(r)
				g.site.tool[1] = g.site.lens(base)
				g.site.fixes[base] = 0.64
				g.panel_hold = 4.0
				g.cam.follow(g,1.0)
				g._process(0.0167)
				await shot("lights%d"%lane)
				r.pilot = -1
				r.rider = -1
			g.hud.hide()
		if id==42:
			for r in g.site.rigs:
				var n: int = r.kind-13
				r.pilot = 0
				r.rider = 1 if r.two_seats() else -1
				r.operating = n not in [6,7,8]
				r.blade_down = n in [4,5,6,7,8]
				r.open = n==3
				if n in [0,1,2,3,5,9,11]:
					r.height = [0.615,3.51,2.253,0.78,0,0.514,0,0,0,1.69,0,1.289][n]
				if n in [0,9,10]:
					r.yaw_arm = -0.4
				r.update_gear()
				g.site.reseat()
				g.site.follow_cargo()
				if n in [0,1,2,4,5,9,10]:
					g.hud.show()
					g.cam.follow(g,2.0)
					g._process(0.0167)
					await shot("operating%d"%n)
					g.hud.hide()
				var view := Vector3(7.31,3.25,-6.734) if n in [2,6,7,8] else Vector3(8.12,3.724,6.42)
				if n==0 or n==5:
					view = Vector3(10.296,4.137,5.84)
				aim(r.to_global(Vector3(0,2.0 if n in [0,1,3,9,10] else 1.57,0.54 if n in [0,9,10] else 0.1)),r.basis*view)
				await shot("machine%d"%n)
				r.pilot = -1
				r.rider = -1
		g.hud.show()
		g.room_ui.show()
		g.online = true
	quit()
