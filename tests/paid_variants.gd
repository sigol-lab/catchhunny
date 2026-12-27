extends "res://tests/job_shuffle.gd"
## These are disruption tests, not 368 complete playthroughs. Use foot.py
## for full contracts. Every assertion here uses actual host and guest state.
const PROFILES := ["retry","handoff","carry","abandon","jump","stale","disconnect","mixed"]
const COMMANDS := [
	["grab","ride","grab","strap","grab","ride","grab","punch"],
	["ride","pull","strap","jump","ride","ride","recover","ride"],
	["grab","ride","strap","grab","grab","punch","recover","grab"],
	["pull","jump","punch","recover","grab","recover","jump","ride"],
	["jump","strap","jump","pull","jump","punch","jump","recover"],
	["grab","ride","punch","strap","grab","ride","pull","recover"],
	["grab","ride","strap","recover","punch","grab","jump","pull"],
	[]
]
var profile := 0
var contracts := 0
var last_wire := ""
var restarts := 0
var observed := 0

func grips(unit) -> Array:
	return [unit.seat.duplicate(),unit.carried.duplicate(),unit.held.duplicate(),
		unit.grabbing.duplicate(),unit.site.hand.duplicate() if unit.site else []]

func check_frame():
	verify_state()
	var before := peer_state()
	peer.on_packet("F",g.live_frame())
	check(before==peer_state(),"duplicate snapshot changed progress")
	check(grips(g)==grips(peer),"grip divergence")
	if g.field_job():
		var s = g.site
		for j in s.goods.size():
			if s.state[j]==s.CARGO:
				check(s.owner_id[j]>=0 and s.owner_id[j]<s.rigs.size(),"invalid cargo parent")
			if s.hand.has(j):
				check(not s.state[j] in [s.STOWED,s.FIXED,s.CARGO],"held item was already delivered")
			if s.state[j]==s.FIXED:
				check(not s.hand.has(j),"fixed work in hand")
		for r in s.rigs:
			if r.dynamics.supported():
				var carrier = r.dynamics.support(r)
				check(carrier!=null and carrier.dynamics.load_id==r.machine_id,"support graph")
	observed += 1

func stage():
	if profile in [1,5,7]:
		approach()
		return
	if g.field_job():
		var s = g.site
		for j in s.goods.size():
			if s.state[j] not in [s.RACK,s.LOOSE,s.RESTING] or not s.can_carry(0,j): continue
			for p in [1,0]:
				var pos: Vector3 = s.grab_point(j,p*2-1)+s.goods[j].basis.x*(p*2-1)*.87
				pos.y = maxf(0.,pos.y-1.)
				D.stand(g,p,pos)
				press(p,"grab")
				if s.hand[p]>=0: held += 1
			return
	approach()

func play(id: int):
	g.shifts.agree(g,id)
	check(g.job==id,"start contract")
	for i in 5:
		await physics_frame
		g.tick(DT)
	var start := grips(g)
	if last_wire!="": press(1,last_wire)
	check(start==grips(g),"input from a previous contract")
	stage()
	check_frame()
	for turn in 12:
		if turn==4:
			var old := g.intent("grab")
			if id in g.Atlas.SITES:
				resume()
			else:
				# Three short commissions don't have a long-shift card.
				g.shifts.agree(g,6)
				g.shifts.agree(g,id)
				restarts += 1
			check_frame()
			var kept := grips(g)
			press(1,old)
			check(kept==grips(g),"stale input after resume")
		if profile==6 and turn==6:
			g.on_packet("-",PackedByteArray())
			check(not g.online and not g.acting.has(true) and g.motion==[Vector2.ZERO,Vector2.ZERO],"stop controls on drop")
			g.physics_pause(false)
			if g.field_job(): g.site.resume()
		var cmd: Array = COMMANDS[profile]
		for p in ([0,1] if (turn+profile)%2 else [1,0]):
			g.motion[p] = Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf()
			g.acting[p] = (p+turn)%3!=1
			g.sprinting[p] = profile in [3,4,7] and turn%2==0
			var key: String = cmd[(turn+p*int(profile==1))%cmd.size()] if cmd else ACTIONS[rng.randi_range(0,ACTIONS.size()-1)]
			if p==1 and key in ["ride","grab"]:
				var wire := g.intent(key)
				press(1,wire)
				if profile in [0,5]:
					var seen := grips(g)
					press(1,wire)
					check(seen==grips(g),"duplicate "+key+" changed grip")
			else:
				press(p,key)
		for j in (10 if profile==4 else 5):
			await physics_frame
			g.tick(DT)
		if turn in [1,3,5,8,11]:
			g.animate(DT)
			check_frame()
	last_wire = g.intent("ride")
	g.motion.fill(Vector2.ZERO)
	g.acting.fill(false)
	g.sprinting.fill(false)
	contracts += 1

func run():
	for flag in OS.get_cmdline_user_args():
		if flag.begins_with("--profile="): profile = PROFILES.find(flag.get_slice("=",1))
	if profile<0:
		quit(1)
		return
	seed_value = 194801+profile*109
	rng.seed = seed_value
	view.own_world_3d = true
	root.add_child(view)
	root.add_child(g)
	view.add_child(peer)
	peer.my = 1
	peer.online = true
	for node in [g,peer]:
		node.create_game(false)
		node.setup_work()
		node.book.path = "res://.tests/mix_%d_%d_%d.json"%[OS.get_process_id(),node.my,Time.get_ticks_usec()]
	g.started = true
	for id in [0,1,2]+g.Atlas.SITES:
		await play(id)
		if failures>24: break
	check(contracts==g.Atlas.SITES.size()+3 and saves==g.Atlas.SITES.size() and restarts==3 and observed==contracts*7,"profile coverage "+str([contracts,saves,restarts,observed]))
	g.started = false
	g.free()
	view.free()
	await process_frame
	if not failures:
		print("PASS ",PROFILES[profile]," ",contracts," contracts, ",inputs," commands, ",observed," replica checks, ",saves," resumes, 3 short restarts")
	quit(int(failures>0))
