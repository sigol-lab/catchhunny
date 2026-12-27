extends "res://tests/two_jobs.gd"
## Reservation / cancellation sweep, separate from the paid walk-throughs.
## Stage the workers at each resident. Host and viewing peer run in one
## process, with the first and second work channels arriving in either order.
var labels := []
var total := 0
var same := 0
var retries := 0
var frames := 0
var max_size := 0
var ids := []
var opening := 0
var entries := 0

func require(on: bool,why: String) -> bool:
	if not on:
		errors += 1
		print("FAIL reservation ",labels," #",total," ",why," host ",g.street().ticket,"/",b.street().ticket," guest ",peer.street().ticket if peer.street() else -1,"/",peer.roster.second.street().ticket if peer.roster.second else -1," votes ",g.votes," pins ",g.roster.pins," saved ",g.book.data.keys())
	return on

func compare(a: int,z: int) -> bool:
	var pair: bool = a>=0 and z>=0
	var size := int(a>=0)+int(z>=0)
	var next: Dictionary = g.book.data
	if not require(g.street().ticket==a and b.street().ticket==z and g.roster.count(g)==size,"tickets"): return false
	if not require(next.cash==opening and next.rows.size()==entries,"money"): return false
	if not require(next.has("outbound")==(a>=0) and next.has("side")==(z>=0) and next.has("crew")==(z>=0),"save"): return false
	if pair and not require(next.get("side",{}).has("outbound") and not next.side.outbound.idle and not next.outbound.idle,"both departing"): return false
	var f: PackedByteArray = g.live_frame()
	var secondary: PackedByteArray = g.roster.packet()
	max_size = maxi(max_size,maxi(f.size(),secondary.size()))
	if not require(f.size()<=1076 and secondary.size()<=1076,"frame budget"): return false
	if frames%2:
		peer.on_packet("F",f)
		peer.on_packet("B",secondary)
	else:
		peer.on_packet("B",secondary)
		peer.on_packet("F",f)
	if frames%7==0:
		peer.on_packet("B",secondary)
		peer.on_packet("F",f)
		retries += 1
	frames += 1
	if not require(peer.roster.second and peer.roster.count(peer)==size and peer.street().ticket==a and peer.roster.second.street().ticket==z,"peer routes"): return false
	if size:
		for p in 2:
			var focus: int = g.roster.selected(g,p).street().ticket
			if not require(focus>=0 and peer.roster.selected(peer,p).street().ticket==focus,"selected route"): return false
	return true

func cancel(slot: int,by: int):
	var choice := "vote91" if slot else "vote41"
	g.decide(by,choice)
	g.decide(1-by,choice)

func exercise(a: int,z: int,p: int,slot: int) -> bool:
	labels = [a,z,p,slot]
	take(p,a)
	take(1-p,a)
	if not require(g.roster.count(g)==1 and g.roster.pins==[a,a],"duplicate first"): return false
	take(1-p,z)
	if D.D.resident(a)==D.D.resident(z): same += 1
	if not compare(a,z): return false
	# Both switch by accepting the other's existing offer. A third
	# resident cannot replace either, even if both characters ask.
	take(p,z)
	take(1-p,a)
	var third: int = ids[total%ids.size()]
	for i in 3:
		if third!=a and third!=z: break
		third = ids[(total+i+1)%ids.size()]
	take(0,third)
	take(1,third)
	if not require(g.roster.pins[p]==z and g.roster.pins[1-p]==a,"track or refuse"): return false
	if not compare(a,z): return false
	# A different cancellation request must not count as the second vote.
	var request := "vote91" if slot else "vote41"
	g.decide(p,request)
	g.decide(1-p,"vote41" if slot else "vote91")
	if not require(g.roster.count(g)==2 and g.votes[1-p]==-1,"conflicting votes"): return false
	g.decide(1-p,request)
	if not compare(a if slot else -1,-1 if slot else z): return false
	take(p,third)
	if not compare(a if slot else third,third if slot else z): return false
	cancel(1-slot,1-p)
	if not compare(-1 if slot else third,third if slot else -1): return false
	cancel(slot,p)
	if not compare(-1,-1): return false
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
	var few := "--sample" in OS.get_cmdline_user_args()
	if few: ids = [0,1,3,31,50,63,64]
	for a in ids:
		for z in ids:
			if a==z: continue
			if not exercise(a,z,total%2,(total/2)%2): break
			await physics_frame
		if errors: break
		print("Reservations ",total," through ",a)
	if not errors:
		require(total==ids.size()*(ids.size()-1) and (few or ids.size()==61) and frames==total*6,"coverage")
	g.started = false
	g.free()
	peer.free()
	view.free()
	await process_frame
	if not errors: print("PASS ",total," ordered pairs, ",same," same resident, ",frames," mirrored reservations, ",retries," replays, peak bytes ",max_size)
	quit(int(errors>0))
