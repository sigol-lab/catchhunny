extends "res://tests/photo_field.gd"
## A player's park outside the plaza, placed through the normal host commands.
## No player profile is used. Render with --script res://tests/streets.gd.
const Town = preload("res://village/controller.gd")
var failed := false

func lay(k: int,x: float,z: float,turn:=0,dye:=0):
	var rev: int = g.village.layout.rev
	var row := [0,k,roundi(x*4),roundi(z*4),turn,dye,1,0]
	var price := Town.L.price(g.village.layout.rows,k)
	g.village.command(0,Town.key(row,price))
	if g.village.layout.rev==rev:
		print("FAIL ",row," ",g.village.index.problem(row,g.site))
		failed = true

func start():
	root.add_child(g)
	g.set_physics_process(false)
	g.book.path = "res://.tests/walk_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.online = true
	g.enter()
	g.configure_work(41,false)
	await physics_frame
	g.book.record(0,-1,3)
	g.book.record(1,-1,10)
	g.sync_book()
	for a in 3:
		for b in 3:
			lay(26,-0.5+3*a,13+3*b)
	for a in 10:
		for z in [21.5,23.5]:
			lay(24,-2+a*2,z)
	for i in 5:
		lay(48,8+i*2,12.5)
	for i in 3:
		lay(23,8+i*3.5,15)
	lay(17,11.5,17.25)
	lay(20,6.5,19)
	lay(21,16.25,14)
	lay(10,15,13.25)
	lay(8,8.5,13.5)
	lay(8,10.75,13.5)
	lay(8,13,13.5)
	lay(38,1.5,13.5)
	lay(94,5.5,13.5,0,7)
	lay(12,-3.5,13)
	lay(12,18.25,12.5)
	lay(13,-2.25,19.25)
	lay(13,17.75,22.5)
	lay(35,-0.75,17,0,2)
	lay(35,3.5,17,0,4)
	lay(32,1.25,20)
	lay(8,4,20)
	lay(9,5,25.75)
	lay(9,11.5,25.75)
	lay(15,8.25,24.5)
	lay(51,2.5,25.25)
	lay(51,0.5,25.25)
	lay(51,14,25.25)
	lay(51,16,25.25)
	lay(0,5.75,16.5)
	lay(0,-0.5,20)
	lay(0,17.5,16)
	lay(0,16,21)
	lay(5,2.25,18.75)
	lay(6,1.5,11)
	lay(90,-1.25,20)
	g.players[0].position = Vector3(6.75,0.05,22)
	g.players[1].position = Vector3(5.5,0.05,22.5)
	g.open_design()
	var ed = g.town_editor
	ed.zoom = 20.6
	ed.focus = Vector3(11,0,17.5)
	ed.bearing = -0.15
	ed.move_camera()
	ed.choose_group(1)
	ed.choose(1)
	ed.cursor = g.cam.unproject_position(Vector3(13.75,0.05,22.5))
	ed.update(0.016)
	await shot("streets")
	ed.close()
	g.set_process(false)
	g.hud.hide()
	g.room_ui.hide()
	aim(Vector3(7.8,0.7,17.3),Vector3(4,11,17))
	await shot("planted")
	g.request("town/night")
	g.site.avenue.evening = true
	g.site.avenue.daylight(1)
	g.site.avenue.next_check = 0
	g.site.avenue.spin_now(1.0)
	aim(Vector3(4.75,1.62,19.75),Vector3(10.5,4.75,5.25))
	await shot("promenade")
	if not failed:
		print("PASS ",g.village.layout.rev," changes and ",g.book.data.cash," coins in the new plaza")
	g.online = false
	g.configure_work(0,false)
	await process_frame
	quit(int(failed))
