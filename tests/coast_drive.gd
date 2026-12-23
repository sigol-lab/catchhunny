extends SceneTree
## Start on the coast, then complete a lap with the production pickup,
## using its normal throttle, steering, fuel, seats and bump response.
const Game = preload("res://yard.gd")
const Coast = preload("res://village/coast.gd")
const Driver = preload("res://tests/live_drive.gd")
var g := Game.new()
var pilot := Driver.new()
var route: PackedVector2Array
var r
var step := 1
var prev := 0
var total := 0.0
var worst := 0.0
var errors := 0
var gpu := DisplayServer.get_name()!="headless"

func _initialize():
	call_deferred("run")

func check(ok: bool,msg: String):
	if ok:
		return
	if errors<8:
		print("FAIL ",msg)
	errors += 1

func place(i: int):
	var v := route[i+1]-route[i]
	r.transform = Transform3D(Basis(Vector3.UP,atan2(-v.x,-v.y)),g.site.D.point(route[i]))
	r.target_pose = r.transform
	r.force_update_transform()
	r.pilot = 0
	r.rider = 1
	g.site.reseat()
	g.cam.fresh = true
	g.cam.follow(g,1.0)

func measure():
	var area := 0.0
	var road_length := 0.0
	for i in range(1,Coast.shore.size()):
		area += Coast.shore[i].cross(Coast.shore[i-1])*0.5
		check(Coast.shore[i].abs().x<Coast.EXTENT.x and Coast.shore[i].abs().y<Coast.EXTENT.y,"shore bounds "+str(Coast.shore[i]))
	for point in g.site.path.links:
		var extent := 6.07 if Coast.Country.on_bridge(point[2]) else 6.6
		var across: Vector2 = point[2].direction_to(point[3]).orthogonal()*extent
		for sign in [-1,1]:
			check(Coast.contains(point[2]+sign*across),"outside island "+str(point[2]))
	for i in range(1,route.size()):
		road_length += route[i-1].distance_to(route[i])
	for spot in Coast.STOPS:
		var turns: PackedVector2Array = g.site.path.trace(Vector2(-20,-12),spot[1])
		check(turns.size()>2 and turns[-1]==spot[1] and Coast.contains(spot[2]),"missing road "+spot[0])
	check(not Geometry2D.is_point_in_polygon(Vector2(930,643),Coast.shore) and not Geometry2D.is_point_in_polygon(Vector2(-940,-620),Coast.shore),"original irregular shore")
	check(not Coast.contains(Vector2(2135,1242)) and not Coast.contains(Vector2(-2098,-1162)),"rural shore")
	print("Terraces ",Coast.fields.size())
	print("Island %.3f sq km, %.3f km coastal loop, %.3f km new roads"%[absf(area)*0.000001,road_length/1000,Coast.length/1000])

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.started = true
	g.online = true
	g.album.enabled = false
	g.album.folder = "res://.tests/coast_album"
	g.book.path = "res://.tests/drive_coast_%d.json"%OS.get_process_id()
	g.enter()
	g.configure_work(41,false)
	route = Coast.roads[0]
	r = g.site.rigs[2]
	measure()
	place(0)
	await physics_frame
	if gpu:
		for j in Coast.STOPS.size():
			var spot: Array = Coast.STOPS[j]
			var i := route.find(spot[1])
			check(i>0,"knot")
			place(maxi(0,i-2))
			g.calendar.restore([200.0,1770.0,450.0,1200.0,1850.0,1320.0][j])
			g.field_ui(6.0)
			g._process(0.12)
			g.cam.position = r.to_global(Vector3(1.6,4.1,9.1))
			g.cam.look_at(r.position.lerp(g.site.D.point(spot[2]),0.37)+Vector3.UP)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.tests/coast%d.png"%j)
		end()
		return
	physics_frame.connect(drive)

func drive():
	var here: Vector2 = g.site.flat(r.position)
	if here.distance_to(route[step])<3.53:
		step += 1
		prev = 0
		if step==route.size():
			check(total>6950 and worst<3.9,"full lap")
			check(r.broken==0 and not r.controls_cab.flat and r.controls_cab.fuel>25,"fuel and body")
			check(g.seat==[true,true] and g.live_frame().size()==1076,"both seats and frame")
			end()
			return
	prev += 1
	if prev>382:
		check(false,"blocked at %s to %s, fuel %f"%[here,route[step],r.controls_cab.fuel])
		end()
		return
	var center := Geometry2D.get_closest_point_to_segment(here,route[step-1],route[step])
	worst = maxf(worst,center.distance_to(here))
	pilot.go(g,r,route[step],8.0)
	g.tick(1.0/60)
	if Engine.get_physics_frames()%6==0:
		g.animate(0.1)
	total += here.distance_to(g.site.flat(r.position))

func end():
	if not errors:
		print("PASS coast %.1f m, max offset %.2f m, fuel %.1f, gallery=%s"%[total,worst,r.controls_cab.fuel,gpu])
	g.started = false
	g.online = false
	quit(mini(errors,1))
