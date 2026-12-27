extends SceneTree
## Repeatable disruptions across every paid shift. Targeting one prop or
## vehicle lets us test real actions rather than swinging at empty air.
const Game = preload("res://net/session.gd")
const D = preload("res://tests/drive_steps.gd")
const DT := 1./60
const ACTIONS := ["grab","strap","grab","ride","punch","pull","jump","recover","grab","ride","pose/1"]
var g := Game.new()
var peer := Game.new()
var view := SubViewport.new()
var rng := RandomNumberGenerator.new()
var failures := 0
var inputs := 0
var saves := 0
var boarded := 0
var held := 0
var checked := 0
var seed_value := 22013

func _initialize():
	call_deferred("run")

func check(ok: bool,why: String):
	if ok: return
	failures += 1
	if failures<20:
		print("FAIL ",why," id=",g.job," input=",inputs," seed=",seed_value)

func press(p: int,key: String):
	inputs += 1
	g.decide(p,key)

func approach():
	if not g.field_job():
		for p in 2:
			press(p,"grab")
		return
	var s = g.site
	if s.rigs:
		var rig = s.rigs[rng.randi_range(0,s.rigs.size()-1)]
		for p in 2:
			D.stand(g,p,rig.position+rig.basis.x*(p*2-1)*(rig.spec[0]*.5+.68))
			press(p,"ride")
			if g.seat[p]: boarded += 1
		for p in 2:
			if g.seat[p]:
				press(p,"strap")
	for j in s.goods.size():
		if s.state[j] not in [s.RACK,s.LOOSE,s.RESTING]: continue
		for p in 2:
			if not g.seat[p] and s.pushing[p]<0:
				var at: Vector3 = s.grab_point(j,p*2-1)+s.goods[j].basis.x*(p*2-1)*.83
				at.y = 0
				D.stand(g,p,at)
				press(p,"grab")
				if s.hand[p]>=0: held += 1
		break

func peer_state() -> Array:
	var hands: Array = peer.site.hand.duplicate() if peer.site else peer.held.duplicate()
	return [peer.job,peer.round_id,peer.work_done,peer.seat.duplicate(),hands,peer.book.data.cash]

func verify_state():
	for n in g.players:
		check(n.global_position.is_finite() and n.velocity.is_finite() and n.global_position.y> -6.,"actor out of world")
	var data := g.live_frame()
	check(data.size()<=1076,"snapshot bound")
	# A partial frame cannot erase a grip, change jobs or award progress.
	var old := peer_state()
	peer.on_packet("F",data.slice(0,-1))
	check(old==peer_state(),"truncated frame")
	peer.on_packet("F",data)
	peer.view.render(peer,.24)
	peer.animate(DT)
	check(g.job==peer.job and g.seat==peer.seat and g.work_done==peer.work_done,"guest progress/seat")
	if g.field_job():
		var s = g.site
		check(s.hand==peer.site.hand and s.pilot_id==peer.site.pilot_id and s.stage==peer.site.stage,"guest gear")
		for j in s.goods.size():
			check(s.goods[j].position.is_finite() and s.state[j]==peer.site.state[j],"parcel "+str(j))
		for rig in s.rigs:
			check(rig.pilot<0 or rig.pilot!=rig.rider,"two seats, distinct owners")
			check(rig.position.is_finite() and is_finite(rig.speed),"rig finite")
			if rig.pilot>=0:
				check(s.vehicle(rig.pilot)==rig and g.seat[rig.pilot],"driver ownership")
	check(g.book.data.rows.is_empty() and g.book.data.cash==0 and not g.finished,"no premature payment")
	checked += 1

func resume():
	var id := g.job
	var work := g.work_done
	var t := g.elapsed
	var seats := g.seat.duplicate()
	var hands: Array = g.site.hand.duplicate() if g.site else g.held.duplicate()
	var path := g.book.path
	g.shifts.agree(g,6)
	check(g.job==6,"leave job")
	g.book = g.Wallet.new()
	g.book.path = path
	g.book.load_book()
	g.shifts.refresh(g)
	check(g.shifts.cards.has(id),"saved shift exists "+str(id))
	g.shifts.agree(g,100+id)
	check(g.job==id and g.work_done==work and absf(g.elapsed-t)<.01,"restored timer and work "+str(id))
	check(g.seat==seats and (g.site.hand if g.site else g.held)==hands,"restored grips")
	check(g.motion==[Vector2.ZERO,Vector2.ZERO] and not g.acting.has(true),"no stale input")
	saves += 1

func play(id: int):
	g.shifts.agree(g,id)
	check(g.job==id,"new shift "+str(id))
	await physics_frame
	for i in 4:
		g.tick(DT)
		await physics_frame
	approach()
	for turn in 16:
		if turn in [1,11]:
			verify_state()
			resume()
			verify_state()
		if turn==6 and not g.seat.has(true) and g.field_job() and g.site.hand==[-1,-1]:
			approach()
		for p in ([0,1] if rng.randi()%2 else [1,0]):
			g.motion[p] = Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf()
			g.acting[p] = rng.randi()%3!=0
			g.sprinting[p] = rng.randi()%2==0
			if turn:
				var key: String = ACTIONS[rng.randi_range(0,ACTIONS.size()-1)]
				press(p,key)
				if rng.randi()%4==0: press(p,key)
		for j in rng.randi_range(3,13):
			g.tick(DT)
			await physics_frame
		g.animate(DT)
		if turn%3==0: verify_state()
	g.motion.fill(Vector2.ZERO)
	g.acting.fill(false)

func run():
	if "--extra" in OS.get_cmdline_user_args(): seed_value = 618143
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed=") and arg.trim_prefix("--seed=").is_valid_int():
			seed_value = arg.trim_prefix("--seed=").to_int()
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
		node.book.path = "res://.tests/chaos_%d_%d_%d.json"%[OS.get_process_id(),node.my,Time.get_ticks_usec()]
	g.started = true
	for id in g.Atlas.SITES:
		await play(id)
		if failures>20: break
	check(saves==g.Atlas.SITES.size()*2 and boarded>20 and held>2,"coverage "+str([saves,boarded,held]))
	g.started = false
	g.free()
	view.free()
	await process_frame
	if not failures:
		print("PASS ",saves/2," shifts, seed %d, %d actions, %d boardings, %d grips, %d interrupted saves, %d snapshots, no extra payments"%[seed_value,inputs,boarded,held,saves,checked])
	quit(int(failures>0))
