extends "res://tests/attachment_hits.gd"
# Stage vehicles at the test line. All lifts, attachments, steering, recovery
# and releases must pass through controls. Compare the actual guest target.
const D = preload("res://jobs/chassis.gd")

func line(r: Rig,pos: Vector3,angle:=0.):
	r.transform = Transform3D(Basis(Vector3.UP,angle),pos)
	r.update_gear()
	r.contacts.sync_guard()
	g.Space.place_vehicle(r)

func replica(car: Rig,tag: String):
	sync()
	var copy: Rig = peer.site.rigs[car.machine_id]
	check(copy.dynamics.mode==car.dynamics.mode and copy.dynamics.owner_id==car.dynamics.owner_id,tag+" mode")
	check(copy.target_pose.origin.distance_to(car.position)<.003 and copy.target_pose.basis.get_rotation_quaternion().angle_to(car.quaternion)<.004,tag+" transform")
	check(copy.pilot==car.pilot and copy.rider==car.rider,tag+" crew")
	check(copy.controls_cab.dent==car.controls_cab.dent,tag+" enamel")

func lift_car():
	await stage_site(g.Job.TEST_YARD)
	var fork: Rig = yard.rigs[Rig.FORK]
	var car: Rig = yard.rigs[Rig.MINI]
	line(fork,Vector3(0,0,5))
	line(car,Vector3.ZERO,PI/2)
	await board(car,1)
	await board(fork,0)
	g.decide(0,"strap")
	await drive(Vector2.DOWN,18)
	g.decide(0,"strap")
	await drive(Vector2.UP,53)
	await advance(33)
	print("approach ",fork.position," vs ",car.position," fork=",fork.plate.global_position)
	check(car.position.length()<.2,"enter below the sill")
	g.decide(0,"strap")
	await drive(Vector2.UP,120)
	print("raised ",car.position," fork=",fork.plate.global_position)
	check(car.position.y>1.94 and car.dynamics.mode==D.FORKS,"both blades support car")
	replica(car,"raised")
	g.decide(1,"ride")
	check(g.seat[1],"no exit in flight")
	g.decide(0,"strap")
	var start := car.position
	await drive(Vector2.DOWN,72)
	await advance(45)
	check(car.position.z>start.z+1.1 and g.players[1].position.distance_to(car.seat_frame(1).origin)<.05,"drive with passenger")
	check(fork.dynamics.load_kg>950 and fork.dynamics.compression>.03,"vehicle load compresses springs")
	g.decide(0,"strap")
	await drive(Vector2.DOWN,136)
	await advance(24)
	check(car.dynamics.mode==D.ROAD and absf(car.position.y)<.03,"land")
	replica(car,"after landing")
	g.decide(1,"ride")
	check(not g.seat[1],"exit after landing")

func overhead():
	await stage_site(g.Job.TEST_YARD)
	var crane: Rig = yard.rigs[Rig.CRANE]
	var car: Rig = yard.rigs[Rig.MINI]
	line(crane,Vector3(0,0,-2))
	line(car,Vector3(6,0,1))
	await board(crane,0)
	g.decide(0,"strap")
	g.decide(0,"grab")
	check(crane.dynamics.load_id==-1,"distant hook cannot take a car")
	await drive(Vector2.UP,21,true)
	var roof := crane.bucket.position
	line(car,Vector3(roof.x,0,roof.z))
	await advance(6)
	g.decide(0,"grab")
	await drive(Vector2.UP,68,true)
	print("crane y ",crane.height," car ",car.position," hook ",crane.bucket.position)
	check(car.position.y>1.39 and crane.dynamics.load_id==car.machine_id,"crane suspends")
	replica(car,"crane")
	var before := car.position
	await drive(Vector2.LEFT,67)
	check(car.position.distance_to(before)>2.5 and car.position.y>1.39,"moving pendulum")
	await advance(120)
	g.decide(0,"punch")
	await advance(5)
	check(car.dynamics.mode==D.AIR and car.position.y>0.2,"no instant drop")
	replica(car,"falling")
	await advance(80)
	check(car.dynamics.mode==D.ROAD and car.position.y<.05 and crane.dynamics.load_id<0,"land and free hook")

func impact():
	await stage_site(g.Job.TEST_YARD)
	var dig: Rig = yard.rigs[Rig.DIGGER]
	var car: Rig = yard.rigs[Rig.MINI]
	line(dig,Vector3(0,0,3))
	await board(dig,0)
	g.decide(0,"strap")
	g.decide(0,"punch")
	# Hit at window height, above the centre of mass.
	await drive(Vector2.UP,6)
	var pivot := dig.bucket.global_position
	line(car,Vector3(pivot.x+1.97,0,pivot.z))
	await advance(3)
	var start := car.position
	await drive(Vector2.RIGHT,33)
	print("digger impact ",car.position," lean ",car.dynamics.lean," spin ",car.dynamics.spin)
	await advance(108)
	check(car.position.distance_to(start)>.5 and car.dynamics.mode==D.OVERTURNED and car.basis.y.y<-.98,"overturn")
	check(car.controls_cab.dent!=0,"bucket leaves damage")
	replica(car,"roll")
	arrange(1,car.to_global(Vector3(2,0,0)))
	await advance(5)
	g.decide(1,"recover")
	await advance(6)
	check(not car.pinned and car.dynamics.mode==D.ROAD and absf(car.position.y)<.03 and car.basis.y.y>.98,"right from ground")
	replica(car,"upright")

func dump_car():
	g.book.data.garage = [yard.rigs[0].GaragePaint.MAXIMUM,Rig.CRANE,Rig.TIPPER]
	await stage_site(g.Job.VILLAGE)
	yard.new_ticket(g.Job.MOVE)
	var crane: Rig = yard.rigs[8]
	var tipper: Rig = yard.rigs[9]
	var car: Rig = yard.rigs[3]
	var origin := Vector3(-61,0,-16)
	line(crane,origin)
	# Reach out so the hook clears the tailgate during the swing.
	var sweep := 4.28+1.71
	line(car,origin+Vector3(0,0,sweep+crane.head.position.z))
	line(tipper,origin+Vector3(sweep+.84,0,crane.head.position.z-.97))
	arrange(1,tipper.to_global(Vector3(2.1,0,-2.0)))
	arrange(0,crane.to_global(Vector3(-2.15,0,-1.28)))
	await advance(3)
	g.decide(1,"ride")
	g.decide(0,"ride")
	print("crew ",yard.pilot_id," ",g.players[1].position," ",g.players[0].position)
	check(tipper.pilot==1 and crane.pilot==0,"transfer crew")
	g.decide(0,"strap")
	await drive(Vector2.UP,67,true)
	await drive(Vector2.UP,60)
	await advance(210)
	g.decide(0,"grab")
	await drive(Vector2.UP,196,true)
	print("hoist ",crane.hoist.global_position," bucket ",crane.bucket.position," car ",car.position," cab ",tipper.position)
	await drive(Vector2.LEFT,96)
	await advance(224)
	print("transfer ",car.position," target ",tipper.plate.to_global(Vector3(0,.16,-1.82))," mode ",car.dynamics.mode)
	check(car.dynamics.mode==D.HOOK,"still hooked over bed")
	g.decide(0,"punch")
	await advance(65)
	print("on bed ",car.position," mode ",car.dynamics.mode)
	check(car.dynamics.mode==D.BED and tipper.dynamics.load_id==3,"land on tray")
	replica(car,"compact public rig")
	# Re-open the outbound save with fresh nodes and a new physics space.
	var before_save := car.position
	for restart in 3:
		var record := {}
		g.shifts.capture(g,record,record,false,false)
		check(record.has("outbound"),"capture real shift")
		await stage_site(g.Job.TEST_YARD)
		await stage_site(g.Job.VILLAGE)
		g.online = true
		check(g.shifts.restore_slot(g,record),"restore contract in village")
		g.online = false
		car = yard.rigs[3]
		crane = yard.rigs[8]
		tipper = yard.rigs[9]
		await advance(40)
		print("restored ",car.position," owner ",car.dynamics.owner_id," mode ",car.dynamics.mode," drivers ",yard.pilot_id)
		check(car.position.distance_to(before_save)<.04 and car.dynamics.mode==D.BED and tipper.dynamics.load_id==3 and car.dynamics.owner_id==9,"attachment recovered from shift")
		check(crane.pilot==0 and tipper.pilot==1 and yard.ticket==g.Job.MOVE,"ticket and crew recovered")
		replica(car,"recovered compact public rig")
	await drive(Vector2.RIGHT,96)
	var previous := car.position
	await drive(Vector2.UP,55,false,1)
	await advance(50)
	check(previous.distance_to(car.position)>.5 and car.dynamics.mode==D.BED,"carry mini in tipper")
	g.decide(1,"strap")
	await drive(Vector2.UP,80,false,1)
	check(car.dynamics.mode==D.BED and car.position.y>1.8,"closed tailgate")
	g.decide(1,"grab")
	await advance(174)
	print("unload ",car.position," mode ",car.dynamics.mode)
	check(car.dynamics.mode==D.ROAD and car.position.y<.08 and tipper.to_local(car.position).z>3.8,"free slide off rear")
	replica(car,"unloaded")

func setup_pair():
	view.own_world_3d = true
	root.add_child(view)
	root.add_child(g)
	view.add_child(peer)
	peer.my = 1
	peer.online = true
	for node in [g,peer]:
		node.create_game(false)
		node.setup_work()
	g.book.path = "res://.tests/dynamics_%d.json"%Time.get_ticks_usec()
func start():
	setup_pair()
	await lift_car()
	await overhead()
	await impact()
	await dump_car()
	if errors==0: print("PASS chassis, forklift, occupied car, crane, fall, rollover and snapshots")
	quit(int(errors>0))
