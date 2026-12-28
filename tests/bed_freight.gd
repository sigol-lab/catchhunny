extends "res://tests/rig_dynamics.gd"

var pickup: Rig
func setup_load(n:=1):
	g.round_id += 1
	await stage_site(g.Job.VILLAGE)
	pickup = yard.rigs[2]
	line(pickup,Vector3(-61,0,-15))
	for j in n:
		yard.mount_item(pickup,j,j)
	yard.settling.clear()
	yard.cargo_tick(1./60.)
	await board(pickup,0)
	await board(pickup,1)
	await advance(8)

func lever(k: String,p:=0):
	g.decide(p,"dash/%d/%d/1/%s"%[g.round_id,pickup.machine_id,k])

func compare(tag: String):
	sync()
	var other = peer.site
	check(g.live_frame().size()==1076,tag+" no larger packets")
	check(yard.state==other.state and yard.slot==other.slot and yard.owner_id==other.owner_id,tag+" same slots")
	for j in 3:
		check(yard.tie_down.motion.has(j)==other.tie_down.motion.has(j),tag+" same straps")
		check(yard.lines[j].visible==other.lines[j].visible,tag+" visible straps")
		if yard.tie_down.motion.has(j):
			var a: Vector4 = yard.tie_down.motion[j]
			var b: Vector4 = other.tie_down.motion[j]
			check(Vector2(a.x,a.y).distance_to(Vector2(b.x,b.y))<.006,tag+" shift")
			check(yard.tie_down.securing.has(j)==other.tie_down.securing.has(j),tag+" retighten")
		if yard.state[j]==yard.LOOSE:
			check(yard.goods[j].position.distance_to(other.goods[j].position)<.022,tag+" release position")

func offset(j: int) -> Vector2:
	var v: Vector4 = yard.tie_down.motion.get(j,Vector4.ZERO)
	return Vector2(v.x,v.y)

func acceleration():
	await setup_load(2)
	g.decide(0,"strap")
	await advance(37)
	await drive(Vector2.UP,86)
	await advance(65)
	for j in 2:
		check(yard.lines[j].visible and yard.goods[j].position.distance_to(yard.slot_pose(pickup,j,j).origin)<.01,"default secure, open gate")
	compare("default")
	g.decide(0,"strap")
	await advance(34)
	lever("loosen",1)
	lever("loosen",1)
	check(yard.tie_down.free_count(pickup)==2 and not yard.lines[0].visible,"passenger releases both once")
	await drive(Vector2.UP,57)
	var go := offset(0)
	var gauge = preload("res://village/cargo_note.gd").new()
	gauge.sample(g,pickup,.05)
	check(gauge.total==2 and gauge.loose==2 and "뒤" in gauge.line(),"live bed shift warning")
	check(go.y>.61,"accelerate toward gate")
	lever("secure",0)
	check(not yard.lines[0].visible,"cannot tighten in motion")
	compare("loose")
	await advance(63)
	print("acceleration ",go," -> ",offset(0))
	check(offset(0).y<.03,"braking into cab wall")
	check(yard.goods[0].position.distance_to(yard.goods[1].position)>.721,"side clearance")
	lever("secure")
	lever("secure")
	await advance(40)
	check(yard.tie_down.motion.is_empty() and yard.lines[0].visible and yard.lines[1].visible,"both strapped")
	gauge.sample(g,pickup,.05)
	check(gauge.line().is_empty(),"no stale alert")
	compare("secured")

func drop_and_recover():
	await setup_load(2)
	lever("loosen",1)
	g.decide(0,"strap")
	await advance(42)
	var same = yard.goods[1]
	g.motion[0] = Vector2.UP
	for n in 130:
		await advance(1)
		if yard.state[1]==yard.LOOSE: break
	g.motion[0] = Vector2.ZERO
	print("drop ",same.position," speed ",same.linear_velocity," truck ",pickup.speed)
	check(yard.state[1]==yard.LOOSE and not same.freeze and same.linear_velocity.z<-.8 and yard.owner_id[1]<0,"real release with inertia")
	compare("airborne")
	await advance(117)
	check(yard.goods[1]==same and same.visible and not yard.tie_down.motion.has(1) and same.position.y<.82,"still same body")
	g.decide(1,"ride")
	arrange(1,same.position+Vector3(1.15,0,0))
	await advance(6)
	g.decide(1,"grab")
	check(yard.hand[1]==1,"guest picks up dropped box")
	await advance(8)
	compare("guest holding")
	check(peer.site.hand[1]==1,"peer grip")
	g.decide(1,"grab")
	await advance(34)
	check(not yard.hand.has(1) and yard.goods[1].visible,"release on ground")

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	await acceleration()
	await drop_and_recover()
	if not errors: print("PASS locked vs loose, gate, duplicate controls, dynamic spill, same identity and guest recapture")
	quit(int(errors>0))
