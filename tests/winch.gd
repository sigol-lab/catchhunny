extends "res://tests/rig_dynamics.gd"
const Cable = preload("res://jobs/winch.gd")
var unit: Rig
var cargo: Rig

func seen(label: String,active: bool):
	sync()
	var remote: Rig = peer.site.rigs[unit.machine_id]
	var car: Rig = peer.site.rigs[cargo.machine_id]
	check(unit.dynamics.tow_id==(cargo.machine_id if active else -1) and cargo.dynamics.tow_owner==(unit.machine_id if active else -1),label+" host")
	check(remote.dynamics.tow_id==unit.dynamics.tow_id and car.dynamics.tow_owner==cargo.dynamics.tow_owner,label+" peer")
	check(remote.snare<0 and remote.pilot==unit.pilot and remote.rider==unit.rider and remote.dynamics.tow_rear==unit.dynamics.tow_rear,label+" roles")
	if active:
		check(remote.contacts.docked==remote.bucket and absf(remote.dynamics.strain-unit.dynamics.strain)<.002,label+" gauge")
		check(unit.tow_pos.distance_to(Cable.eye(cargo,unit.dynamics.tow_rear))<.025,label+" eye on bumper")
	else:
		check(not remote.contacts.docked and not unit.contacts.docked,label+" free head")

func prepare(rear:=false,offset:=0.,town:=false):
	g.round_id += 1
	if town: g.book.data.garage = [Rig.GaragePaint.MAXIMUM,Rig.TOW,Rig.CRANE]
	await stage_site(g.Job.VILLAGE if town else g.Job.TEST_YARD)
	var mid := Vector3(-61,0,-16) if town else Vector3.ZERO
	unit = yard.rigs[8 if town else Rig.TOW]
	cargo = yard.rigs[3 if town else Rig.MINI]
	line(unit,mid+Vector3.FORWARD*4)
	line(cargo,mid+Vector3(offset,0,4),PI if rear else 0.)
	await board(cargo,1)
	await board(unit,0)
	g.decide(0,"strap")
	await drive(Vector2.DOWN,81)
	await advance(4)
	check(unit.operating,"deployed")

func gear(mode: String):
	g.decide(1,"dash/%d/%d/1/%s"%[g.round_id,cargo.machine_id,mode])

func clip(rear:=false):
	g.decide(0,"grab")
	await advance(3)
	seen("hook",true)
	check(unit.dynamics.tow_rear==rear,"correct bumper")

func drag(mode: String) -> float:
	await prepare()
	gear(mode)
	await clip()
	var before := cargo.position
	await drive(Vector2.ZERO,56,true)
	var change := before.z-cargo.position.z
	seen("reel "+mode,true)
	print(mode," pulled ",change," tension ",unit.dynamics.strain)
	if mode=="p":
		await drive(Vector2.ZERO,66,true)
		seen("auto release parking",false)
		check(cargo.controls_cab.gear==cargo.controls_cab.PARK and before.distance_to(cargo.position)<.08,"parked remains at rest")
		check(unit.reach<1.,"stows after break")
	else:
		g.decide(0,"punch")
		await advance(2)
		seen("release",false)
	return change

func loose():
	await prepare(true,.57)
	await clip(true)
	var before := cargo.transform
	await drive(Vector2.DOWN,91)
	seen("extra slack",true)
	check(before.origin.distance_to(cargo.position)<.08 and unit.dynamics.strain==0.,"cable cannot push")
	await drive(Vector2.ZERO,218,true)
	seen("backwards",true)
	print("rear ",cargo.position," yaw ",cargo.rotation.y)
	check(before.origin.z-cargo.position.z>1.15,"rear hook backs up")
	check(absf(wrapf(cargo.rotation.y-PI,-PI,PI))>.02,"off-axis line supplies yaw torque")
	g.decide(1,"recover")
	await advance(3)
	seen("release behind",false)
	check(cargo.dynamics.tow_turn==0.,"no steering torque after emergency release")

func barrier():
	await prepare()
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	yard.add_child(wall)
	wall.position = Vector3(0,.8,0)
	g.solid(wall,Vector3.ZERO,Vector3(5,1.6,.052))
	await advance(3)
	g.decide(0,"grab")
	await advance(3)
	seen("cannot hook through a wall",false)
	wall.collision_layer = 0
	await advance(2)
	await clip()
	wall.collision_layer = 1
	await advance(3)
	seen("moving obstruction releases",false)
	check(cargo.position.z>3.9,"solid partition")

func save_restore():
	g.started = true
	await prepare(false,0.,true)
	await clip()
	var crane = yard.rigs[9]
	check(not crane.dynamics.can_lift(crane,cargo,7400.),"no chain")
	g.decide(1,"ride")
	g.decide(0,"strap")
	g.decide(0,"ride")
	await advance(12)
	check(not g.seat.has(true) and not yard.obstruction(0).is_empty(),"garage cannot swap linked truck")
	check(not cargo.controls_cab.allow(g,1,"jack") and not unit.controls_cab.allow(g,0,"jack"),"no jacking linked vehicles")
	g.round_id += 1
	g.configure_work(g.Job.HOME,false)
	await advance(4)
	g.round_id += 1
	await stage_site(g.Job.VILLAGE)
	unit = yard.rigs[8]
	cargo = yard.rigs[3]
	seen("home round trip",true)
	yard.assign(g.Job.BIG_WASH)
	await board(unit,0)
	unit.controls_cab.advance(4.13,.313)
	var fuel := unit.controls_cab.fuel
	var store := {}
	g.shifts.capture(g,store,store,false,false)
	check(store.has("outbound"),"tow checkpoint")
	await stage_site(g.Job.TEST_YARD)
	await stage_site(g.Job.VILLAGE)
	g.online = true
	check(g.shifts.restore_slot(g,store),"restore")
	g.online = false
	unit = yard.rigs[8]
	cargo = yard.rigs[3]
	await advance(9)
	seen("saved tow",true)
	check(absf(unit.controls_cab.fuel-fuel)<.000001,"precise tow fuel across checkpoint")
	check(unit.pilot==0 and g.seat==[true,false],"seats after reload")
	yard.rebase(Vector3(234,0,-49))
	await advance(4)
	seen("different origin",true)
	yard.rebase(Vector3.ZERO)
	await advance(8)
	g.decide(0,"strap")
	var initial := cargo.position
	await drive(Vector2.ZERO,71,true)
	seen("loaded winch",true)
	check(cargo.position.z<initial.z-.8,"pulled after rebase")
	g.decide(0,"punch")
	await advance(2)
	seen("freed",false)

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	var p := await drag("p")
	var n := await drag("n")
	var a := await drag("auto")
	check(p<.045 and n>.63 and n>a and a>.56,"neutral rolls easier than engine drag")
	await loose()
	await barrier()
	await save_restore()
	if not errors: print("PASS front and rear cable, slack, parking brake, neutral, shear, obstacle, home, checkpoint, rebase, remote and release")
	quit(int(errors>0))
