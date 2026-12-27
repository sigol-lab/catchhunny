extends "res://tests/pair_permutations.gd"
## Walk across two separate gates on the same tick. Shorten the streets
## between the residents and the two entrances. Keep all work unfinished.
## Preserve the previously closed cards in memory to exercise replacement.
var peak := 0
var seen := {}
var saved := {}
var max_offset := 0.
var first_frame := 0.
var settling := 0
var transmitted := 0.

func controllers(unit,p: int) -> bool:
	return unit.roster.controls(unit,p) and unit.players[p].visible and not unit.players[1-p].visible and unit.players[1-p].collision_layer==0

func mirror(p: int) -> bool:
	var one: PackedByteArray = g.live_frame()
	var two: PackedByteArray = g.roster.packet()
	peak = maxi(peak,maxi(one.size(),two.size()))
	if not require(peak<=1076,"packet budget"): return false
	if total%2==0:
		peer.on_packet("B",two)
		peer.on_packet("S",b.visit.live_packet(b))
		peer.on_packet("T",g.visit.live_packet(g))
		peer.on_packet("F",one)
	else:
		peer.on_packet("F",one)
		peer.on_packet("T",g.visit.live_packet(g))
		peer.on_packet("S",b.visit.live_packet(b))
		peer.on_packet("B",two)
	var alt = peer.roster.second
	if not require(alt and peer.job==g.job and b.job==alt.job and g.roster.side==peer.roster.side,"peer assignments"): return false
	if not require(controllers(peer,p) and controllers(alt,1-p),"peer duplicates"): return false
	if not require(peer.street().ticket==g.job and alt.street().ticket==b.job,"guest trips"): return false
	# Both raw targets must already match on the first update. After
	# crossing a physical gate the guest deliberately keeps a little
	# walking lead until the next control sample. Exercise that actual
	# sample and the normal 60 Hz smoothing, never rewrite a position.
	for i in 2:
		var copy = peer.current(i)
		if not require(not copy.target.is_empty(),"missing target"): return false
		var server: Vector3 = g.current(i).players[i].global_position
		var received: Vector3 = copy.to_global(copy.target[i].origin)
		transmitted = maxf(transmitted,server.distance_to(received))
		if not require(server.distance_to(received)<.01,"wire position "+str([i,server,received])): return false
	for tick in 22:
		peer.simulate(DT)
		peer.view.render(peer,DT)
		peer.animate(DT)
		var gap := 0.
		for i in 2:
			gap = maxf(gap,g.current(i).players[i].global_position.distance_to(peer.current(i).players[i].global_position))
		if tick==0: first_frame = maxf(first_frame,gap)
		if gap<.03 or tick==21:
			settling = maxi(settling,tick+1)
			max_offset = maxf(max_offset,gap)
			return require(gap<.03,"location after input "+str(gap))
	return false

func pair(a: int,z: int,p: int,slot: int) -> bool:
	labels = [a,z,p,slot]
	take(p,a)
	take(1-p,z)
	if not require(g.street().ticket==a and b.street().ticket==z,"reservations"): return false
	stand(p,g,g.street().check_in()-Vector3.BACK*.48)
	stand(1-p,b,b.street().check_in()-Vector3.BACK*.48)
	await step(34)
	g.motion = [Vector2.UP,Vector2.UP]
	await step(66)
	g.motion = [Vector2.ZERO,Vector2.ZERO]
	await step(4)
	if not require(g.job==a and b.job==z and not g.on_road(p) and not b.on_road(1-p),"entry "+str([g.players[p].position,b.players[1-p].position])): return false
	if not require(controllers(g,p) and controllers(b,1-p),"host duplicates"): return false
	if not require(g.elapsed>0. and b.elapsed>0. and not g.street().supplied() and not b.street().supplied(),"running without equipment"): return false
	if not require(g.shifts.save_current(g),"save"): return false
	var memo: Dictionary = g.book.data
	if not require(memo.get("visit",{}).get("job")==a and memo.get("side",{}).get("visit",{}).get("job")==z,"visit pair"): return false
	if not mirror(p): return false
	var early = b if slot else g
	var other = g if slot else b
	cancel(slot,p)
	if not require(g.job==a and b.job==z and g.roster.count(g)==2,"early cancellation inside"): return false
	# Only one worker walks out. Their partner stays in the other plot.
	var who := 1-p if slot else p
	var previous: float = other.elapsed
	g.motion[who] = Vector2.DOWN
	for j in 32:
		await step(5)
		if early.visit.gate_ready(early): break
	g.motion[who] = Vector2.ZERO
	if not require(early.visit.gate_ready(early) and not other.visit.gate_ready(other),"leave only one"): return false
	cancel(slot,1-p)
	if not require(early.job==41 and early.street().ticket==-1 and other.job==(a if slot else z) and other.elapsed>previous and g.roster.count(g)==1,"keep working"): return false
	g.motion[1-who] = Vector2.DOWN
	for j in 32:
		await step(5)
		if other.visit.gate_ready(other): break
	g.motion[1-who] = Vector2.ZERO
	if not require(other.visit.gate_ready(other),"leave second"): return false
	cancel(1-slot,p)
	await step(3)
	if not require(g.roster.count(g)==0 and g.job==41 and b.job==41,"both closed"): return false
	if not require(g.book.data.cash==opening and g.book.data.rows.size()==entries,"unearned money"): return false
	for field in ["visit","side","outbound","crew"]:
		if not require(not g.book.data.has(field),"orphan "+field): return false
	for id in [a,z]:
		if id in g.shifts.JOBS:
			if not require(g.book.data.get("shifts",{}).has(str(id)),"lost card "+str(id)): return false
			saved[id] = true
	peer.on_packet("F",g.live_frame())
	peer.on_packet("B",g.roster.packet())
	if not require(peer.roster.count(peer)==0,"peer closure"): return false
	seen[a] = true
	seen[z] = true
	if D.D.resident(a)==D.D.resident(z): same += 1
	total += 1
	return true

func run():
	if DisplayServer.get_name()!="headless":
		quit(1)
		return
	g.book.memory_only = true
	peer.book.memory_only = true
	join()
	await boot()
	b = g.roster.ensure(g)
	opening = g.book.data.cash
	entries = g.book.data.rows.size()
	for j in D.R.LOTS:
		if g.Atlas.REWARD[j]>0: ids.append(j)
	ids.sort()
	var options := OS.get_cmdline_user_args()
	var few := "--sample" in options
	if few: ids = [0,1,3,51,63,64]
	var all := "--all" in options
	var first_id := 0
	var last_id := 64
	for arg in options:
		if arg.begins_with("--from="): first_id = int(arg.get_slice("=",1))
		if arg.begins_with("--to="): last_id = int(arg.get_slice("=",1))
	var planned := 0
	for a in ids:
		if a<first_id or a>last_id: continue
		for z in ids:
			if a==z or (not all and a<50 and z<50): continue
			planned += 1
			if not await pair(a,z,total%2,(total/2)%2): break
		if errors: break
		print("Paired gates ",total," through ",a," saved ",saved.size()," max offset ",max_offset)
	if not errors:
		require(planned>0 and total==planned,"coverage")
		if not few and first_id==0 and last_id==64:
			require(total==(3660 if all else 1590) and seen.size()==61 and saved.size()==58,"all orders")
	g.started = false
	g.free()
	peer.free()
	view.free()
	await process_frame
	if not errors: print("PASS ",total," split work pairs ",seen.size()," addresses ",same," same resident ",saved.size()," cards, peak ",peak," bytes, targets ",transmitted," first ",first_frame," settled in ",settling," frames at ",max_offset)
	quit(int(errors>0))
