extends "res://tests/rig_dynamics.gd"
const PARK := Vector3(-61,0,-16)
const Cable = preload("res://jobs/winch.gd")
var a: Rig
var b: Rig
var middle: Rig

func twins(model: int):
	g.round_id += 1
	g.book.data.garage = [Rig.GaragePaint.MAXIMUM,model,model]
	peer.book.data.garage = g.book.data.garage.duplicate()
	await stage_site(g.Job.VILLAGE)
	a = yard.rigs[8]
	b = yard.rigs[9]
	middle = yard.rigs[3]
	print("models ",a.kind," ",b.kind," car ",middle.kind," guest ",peer.site.rigs[8].kind," ",peer.site.rigs[9].kind)
	check(a.kind==model and b.kind==model and a!=b,"two garage bays")

func forks():
	await twins(Rig.FORK)
	line(a,PARK+Vector3.BACK*5)
	line(b,PARK,PI*.5)
	await board(b,1)
	await board(a,0)
	g.decide(0,"strap")
	await drive(Vector2.DOWN,18)
	g.decide(0,"strap")
	await drive(Vector2.UP,53)
	await advance(33)
	print("arrive ",a.position," vs ",b.position," gap ",a.position.distance_to(b.position)," plate ",a.plate.global_position," op ",a.operating)
	g.decide(0,"strap")
	await drive(Vector2.UP,120)
	print("raised ",b.position," mode ",b.dynamics.mode," owner ",b.dynamics.owner_id," mass ",a.dynamics.load_kg," plate ",a.plate.global_position," seat ",g.seat)
	check(b.dynamics.mode==D.FORKS and b.dynamics.owner_id==8 and a.dynamics.load_id==9,"lift other forklift")
	check(a.dynamics.load_kg==2990. and b.position.y>1.78 and b.position.y<2.45,"occupied fork mass")
	var high := b.position
	var tool := b.height
	g.decide(1,"strap")
	g.decide(1,"ride")
	await drive(Vector2.UP,90,false,1)
	check(not b.operating and is_equal_approx(b.height,tool) and g.seat==[true,true] and b.position.distance_to(high)<.08,"no recursive lift or ordinary dismount")
	yard.assign(g.Job.BIG_WASH)
	var record := {}
	g.shifts.capture(g,record,record,false,false)
	check(record.has("outbound"),"both same models recorded")
	var saved := b.position
	await stage_site(g.Job.TEST_YARD)
	await stage_site(g.Job.VILLAGE)
	g.online = true
	check(g.shifts.restore_slot(g,record),"restore two forklifts")
	g.online = false
	a = yard.rigs[8]
	b = yard.rigs[9]
	await advance(12)
	print("restored ",a.dynamics.load_id," ",b.dynamics.owner_id," high ",b.position," gap ",saved.distance_to(b.position))
	check(g.seat==[true,true] and a.pilot==0 and b.pilot==1 and a.dynamics.load_id==9 and b.dynamics.owner_id==8,"same model identity after reload")
	check(saved.distance_to(b.position)<.16,"restored contact")
	print("attempt operating ",b.operating," mode ",b.dynamics.mode," bheight ",b.height)
	replica(b,"same model raised")
	g.decide(0,"strap")
	await drive(Vector2.DOWN,67)
	await advance(40)
	check(b.position.z>saved.z+.73 and b.position.y>1.65 and b.dynamics.mode==D.FORKS,"suspended transport")
	print("back ",a.position," ",b.position," height ",b.height)
	g.decide(0,"strap")
	await drive(Vector2.DOWN,144)
	await advance(20)
	print("land ",b.position," mode ",b.dynamics.mode," crew ",g.seat," latch ",a.dynamics.load_id)
	check(b.position.y<.03 and b.dynamics.mode==D.ROAD and a.dynamics.load_id<0,"free on ground")
	g.decide(1,"ride")
	g.decide(0,"ride")
	await advance(6)
	check(g.seat==[false,false],"independent exits")


func tow_duel():
	await twins(Rig.TOW)
	line(a,PARK+Vector3.FORWARD*8)
	line(b,PARK+Vector3.BACK*8,PI)
	line(middle,PARK)
	await board(a,0)
	await board(b,1)
	for i in 2: g.decide(i,"strap")
	g.motion[1] = Vector2.DOWN
	await drive(Vector2.DOWN,81)
	g.motion[1] = Vector2.ZERO
	await advance(4)
	print("both ready ",a.reach," ",b.reach," op ",a.operating," ",b.operating)
	check(Cable.candidate(a)==[middle,false] and Cable.candidate(b)==[middle,true],"both hooks in range")
	for i in 2: g.decide(i,"grab")
	await advance(6)
	print("duel ",a.dynamics.tow_id," ",b.dynamics.tow_id," car ",middle.dynamics.tow_owner)
	check(a.dynamics.tow_id==3 and b.dynamics.tow_id<0 and middle.dynamics.tow_owner==8,"first gets exclusive line")
	sync()
	check(peer.site.rigs[3].dynamics.tow_owner==8 and peer.site.rigs[9].dynamics.tow_id<0,"single peer cable")
	g.decide(0,"punch")
	await advance(3)
	g.decide(1,"grab")
	await advance(3)
	print("switch ",a.dynamics.tow_id," ",b.dynamics.tow_id," car ",middle.dynamics.tow_owner)

	check(a.dynamics.tow_id<0 and b.dynamics.tow_id==3 and middle.dynamics.tow_owner==9,"transfer on explicit release")
	g.decide(0,"grab")
	await advance(7)
	sync()
	check(a.dynamics.tow_id<0 and b.dynamics.tow_id==3 and peer.site.rigs[3].dynamics.tow_owner==9,"reverse order exclusive")
	g.decide(1,"punch")
	await advance(3)
	check(not middle.dynamics.engaged(),"no hidden cable")
	# Village parking deliberately remembers deployment even after leaving.
	for i in 2:
		g.decide(i,"strap")
		g.decide(i,"ride")
	await advance(7)
	check(not a.operating and not b.operating and not g.seat.has(true),"stow and step out before parking")

func tow_train():
	await twins(Rig.TOW)
	line(middle,PARK+Vector3.RIGHT*13)
	line(a,PARK+Vector3.FORWARD*4.45)
	line(b,PARK+Vector3.BACK*4.45)
	await board(a,0)
	await board(b,1)
	g.decide(0,"strap")
	await drive(Vector2.DOWN,clampi(roundi((3.5-a.reach)*30.),0,96))
	await advance(5)
	check(not Cable.candidate(a).is_empty(),"truck bumper in reach")
	g.decide(0,"grab")
	print("now ",a.dynamics.tow_id," ",b.dynamics.tow_owner," reach ",a.reach," state ",a.attached," ",b.attached)
	await advance(5)
	check(a.dynamics.tow_id==9 and b.dynamics.tow_owner==8,"tow truck as cargo")
	g.decide(1,"strap")
	g.decide(1,"grab")
	await advance(5)
	check(not b.operating and b.dynamics.tow_id<0 and a.dynamics.tow_owner<0,"cannot form a cable loop")
	var before := b.position
	await drive(Vector2.ZERO,61,true)
	print("truck to truck ",a.dynamics.tow_id," ",b.dynamics.tow_owner," travel ",before.distance_to(b.position)," speed ",b.speed)
	check(b.position.distance_to(before)>.14 and b.position.distance_to(before)<2.5 and absf(b.speed)<5.,"controlled pull")
	g.decide(1,"recover")
	await advance(10)
	sync()
	check(a.dynamics.tow_id<0 and b.dynamics.tow_owner<0 and peer.site.rigs[8].dynamics.tow_id<0,"release both ends")

func weight():
	await twins(Rig.MINI)
	line(a,PARK)
	line(b,PARK+Vector3.RIGHT*13)
	arrange(0,PARK+Vector3.RIGHT*4.)
	await advance(10)
	check(yard.obstruction(0).is_empty(),"available before contact")
	for pn in [1,0]:
		var side := -1. if pn else 1.
		arrange(pn,a.to_global(Vector3(side*1.54,0,-.67 if pn else .20)))
		await advance(10)
		g.motion[pn] = Vector2.LEFT*side
		g.decide(pn,"jump")
		await drive(g.motion[pn],39,false,pn)
		await advance(83)
		sync()
		var alt: Rig = peer.site.rigs[8]
		var expected: float = 70.*(2-pn)
		check(a.dynamics.load_kg==expected and alt.dynamics.load_kg==expected and a.dynamics.standing==2-pn,"per-person mass and replica")
		check(a.dynamics.compression>(.035 if pn else .063) and g.footing[pn].on(a),"roof compresses")
		check(not yard.obstruction(0).is_empty() and not peer.site.obstruction(0).is_empty(),"both dealers keep occupied roof")
		if pn==1: check(a.dynamics.list>.002,"off-centre pressure")
		print("roof ",pn," at ",a.to_local(g.players[pn].global_position)," on ",g.footing[pn].on(a)," load ",a.dynamics.load_kg," list ",a.dynamics.list," compress ",a.dynamics.compression," peer ",alt.dynamics.load_kg," obstruction ",yard.obstruction(0))
	for pn in [1,0]:
		var side := -1. if pn else 1.
		g.motion[pn] = Vector2.RIGHT*side
		g.decide(pn,"jump")
		await drive(g.motion[pn],50,false,pn)
		await advance(80)
		sync()
		check(a.dynamics.load_kg==70.*pn and peer.site.rigs[8].dynamics.load_kg==70.*pn,"offload one")
		check(yard.obstruction(0).is_empty()==(pn==0),"wait for both to leave")
		print("down ",pn," at ",a.to_local(g.players[pn].global_position)," load ",a.dynamics.load_kg," compress ",a.dynamics.compression," peer ",peer.site.rigs[8].dynamics.load_kg," obstruction ",yard.obstruction(0))

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	await weight()
	check(a.dynamics.compression<.0001,"released springs")
	await forks()
	await tow_duel()
	await tow_train()
	if not errors: print("PASS twin occupied forklifts with save, opposed hooks, tow truck chain, two workers, garage protection and remote springs")
	quit(int(errors>0))
