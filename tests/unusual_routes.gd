extends "res://tests/case_unload.gd"
## Mix roles, approach angles, hand-in order and entry timing at every
## address. Only the long drive and the final walk to the mat are skipped.
var addresses := 0
var parcels := 0
var held_on_entry := 0
var reloads := 0

func offload(s,p: int,k: int):
	var j: int = s.FIRST_KIT+k
	var box: RigidBody3D = s.goods[j]
	var side := box.basis.x*(-1. if s.slot[j]==6 else 1.)
	var pos := box.position+side*.84
	pos.y = 0.
	D.stand(g,p,pos)
	g.players[p].velocity = Vector3.ZERO
	g.players[p].rotation.y = atan2(-side.x,-side.z)
	g.players[p].force_update_transform()
	g.decide(p,"grab")
	check(s.hand[p]==j and s.owner_id[j]<0,"release case %s at %s"%[k,s.ticket])

func visit_address(id: int):
	var s = g.street()
	D.ask(g,id)
	if not check(s.ticket==id,"accepted "+str(id)): return
	var issue := D.equip(g)
	if not check(issue.is_empty(),"rental "+issue): return
	var count: int = s.kits().size()
	var lead := id%2
	var first := 1 if count==2 else 0
	for k in s.models().size():
		var car = s.rigs[s.HIRES+k]
		var angle: float = [.21,-.26,PI-.18,PI+.15][(id+k)%4]
		car.transform = Transform3D(Basis(Vector3.UP,angle),s.gate()+Vector3((k*2-1)*4.62,0,10))
		s.Space.place_vehicle(car)
		if car.trail:
			car.trail.position = car.trailer_center()
		car.update_gear()
	s.follow_cargo()
	g.visit.message_time = 0.
	await advance(22)
	if count:
		offload(s,lead,first)
		var j: int = s.FIRST_KIT+first
		var car = s.rigs[s.drivers[first]]
		D.stand(g,lead,s.check_in()+Vector3.RIGHT*.85)
		check(not s.drop(lead,j) and not s.delivered(first) and s.hand[lead]==j,"no skipped drive")
		for k in count:
			s.amount[s.FIRST_KIT+k] = 66.
		car.speed = .42
		check(not s.drop(lead,j) and not s.delivered(first),"no moving handover")
		car.speed = 0.
		if count==2 and id%3!=0:
			offload(s,1-lead,0)
			held_on_entry += 1
		hand_in(lead,first)
		check(s.supplied()==(count==1),"partial delivery")
		if count==2 and id%3!=0:
			g.decide(lead,"recover")
			check(s.hand[1-lead]==s.FIRST_KIT,"no grabbing from partner")
	else:
		D.stand(g,lead,s.check_in())
	await advance(36)
	if not check(g.street_plot and g.job==id,"one opened "+str(id)): return
	if count==2:
		if id%3==0:
			offload(s,1-lead,0)
		await watch(1-lead,0,23)
		if id in [1,5,9,14,22,36,48] or D.R.M.NEW_TRADES.has(id):
			await reboot()
			s = g.street()
			reloads += 1
			await watch(1-lead,0,15)
			mirror()
			compare(0)
		hand_in(1-lead,0)
	for k in count:
		check(s.delivered(k) and s.recoverable_case(lead)<0,"no replay "+str(k))
		parcels += 1
	check(s.supplied() and s.has_manifest(),"all stamps "+str(id))
	D.stand(g,0,s.check_in()+Vector3.LEFT)
	D.stand(g,1,s.check_in()+Vector3.RIGHT)
	g.decide(lead,"vote41")
	g.decide(lead,"vote41")
	check(g.job==id,"one vote cannot close")
	g.decide(lead,"vote41")
	g.decide(1-lead,"vote41")
	check(g.job==41 and s.ticket<0 and g.book.data.cash==0 and g.book.data.rows.is_empty(),"close exactly once, no early money")
	addresses += 1
	await advance(2)

func start():
	space.own_world_3d = true
	root.add_child(space)
	await boot()
	space.add_child(peer)
	peer.create_game(false)
	peer.setup_work()
	for id in D.R.LOTS:
		await visit_address(id)
		if errors: break
	var extra := D.R.M.NEW_TRADES.size()
	check(addresses==48+extra and parcels==89+2*extra and held_on_entry>20 and reloads>=4+extra,"matrix coverage %d/%d, %d grips, %d restarts"%[addresses,parcels,held_on_entry,reloads])
	g.started = false
	g.online = false
	g.free()
	peer.free()
	space.free()
	await process_frame
	if not errors:
		print("PASS %d addresses, %d cases, %d live grips during entry, %d restarts, reverse order, moving and short drive rejection, both roles"%[addresses,parcels,held_on_entry,reloads])
	quit(int(errors>0))
