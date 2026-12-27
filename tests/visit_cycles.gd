extends "res://tests/two_jobs.gd"
## Endurance check for real contract votes, preview cancellation and home
## visits. Shorten the travel between the named resident and the address.
## Keep both games alive so retained nodes or outstanding loads accumulate.
var begin_memory := 0
var max_memory := 0
var after_warm := 0
var orphans := -1
var max_nodes := 0
var last_nodes := 0
var peak_frame := 0
var breaks := 0
var previewed := 0
var unique := {}
var open_us := PackedInt64Array()
var close_us := PackedInt64Array()

func deliver():
	var wire := g.live_frame()
	peak_frame = maxi(peak_frame,wire.size())
	peer.on_packet("F",wire)
	check(g.round_id==peer.round_id and g.job==peer.job,"live job and round")
	if g.job==41 and peer.job==41:
		check(g.site.ticket==peer.site.ticket,"accepted or cancelled on guest")
		for unit in [g,peer]:
			unit.visit.show_street(unit)

func record(i: int):
	var n := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var lost := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var used := OS.get_static_memory_usage()
	if i==after_warm:
		begin_memory = used
		orphans = lost
		last_nodes = n
	if i>=after_warm:
		max_memory = maxi(used,max_memory)
		max_nodes = maxi(max_nodes,n)
		check(lost<=orphans,"orphaned bodies "+str([i,orphans,lost]))
	if i==1 or i==after_warm or i%25==0:
		print("visit ",i," static ",used," nodes ",n," orphans ",lost," reconnects ",breaks," preview ",previewed)

func run():
	var short_run := "--short" in OS.get_cmdline_user_args()
	var runs := 7 if short_run else 500
	after_warm = 5 if short_run else 100
	g.book.memory_only = true
	peer.book.memory_only = true
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.started = true
	g.configure_work(g.Job.VILLAGE,true)
	g.start_play()
	join()
	deliver()
	await physics_frame
	var ids: Array = D.R.LOTS.keys()
	ids.erase(40)
	ids.erase(42)
	ids.sort()
	check(ids.size()==preload("res://jobs/manifest.gd").SITES.size()+3,"all paying residents")
	for i in range(1,runs+1):
		var id: int = ids[(i-1)*37%ids.size()]
		unique[id] = true
		D.ask(g,id)
		if not check(g.job==41 and g.site.ticket==id,"accept job "+str(id)): break
		D.stand(g,0,g.site.check_in()+Vector3.BACK*136.)
		deliver()
		if not check(g.visit.preview!=null,"first preview"): break
		previewed += 1
		for j in i%7:
			g.visit.show_street(g)
			peer.visit.show_street(peer)
		await physics_frame
		if i%5==0:
			g.on_packet("-",PackedByteArray())
			check(not g.online and g.motion[1]==Vector2.ZERO,"room wait")
			g.start_play()
			peer.start_play()
			deliver()
			breaks += 1
		for p in [1,0]: g.decide(p,"vote41")
		deliver()
		if not check(g.job==41 and g.site.ticket<0 and not g.visit.preview and not peer.visit.preview,"cancel both"): break
		var time := Time.get_ticks_usec()
		var old = g.site
		var old_peer = peer.site
		D.ask(g,6)
		if not check(g.job==6,"home after cancellation"): break
		deliver()
		open_us.append(Time.get_ticks_usec()-time)
		check(is_instance_valid(old) and old==g.visit.resting_town and not old.visible,"host kept street")
		check(is_instance_valid(old_peer) and old_peer==peer.visit.resting_town and not old_peer.visible,"guest kept street")
		await physics_frame
		time = Time.get_ticks_usec()
		for p in [0,1]: g.decide(p,"vote41")
		deliver()
		close_us.append(Time.get_ticks_usec()-time)
		check(old==g.site and old_peer==peer.site and g.site.visible and peer.site.visible,"same streets")
		if not check(g.job==41 and g.site.ticket<0 and not g.seat.has(true),"home to town"): break
		await physics_frame
		check(g.book.data.rows.is_empty() and not g.book.data.has("outbound") and g.book.data.cash==0,"no phantom payout")
		record(i)
		if errors: break
	if not errors:
		check(peak_frame<=1076 and breaks==runs/5 and previewed==runs,"coverage")
		check(short_run or unique.size()==ids.size(),"paid routes")
		check(max_memory<=1.1*begin_memory and max_nodes-last_nodes<1800,"bounded memory and scene count")
		open_us.sort()
		close_us.sort()
		print("visits us in/out median ",open_us[runs/2],"/",close_us[runs/2]," 95th ",open_us[runs*95/100],"/",close_us[runs*95/100])
		print("static ",begin_memory," peak ",max_memory," node delta ",max_nodes-last_nodes," wire ",peak_frame)
	g.started = false
	peer.started = false
	g.free()
	peer.free()
	await process_frame
	if not errors: print("PASS ",runs," accept, cancel, home and back cycles in two worlds, ",breaks," in-process rejoin events")
	quit(int(errors>0))
