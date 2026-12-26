extends "res://tests/two_jobs.gd"
## Exercise the home planner's wire format and both rendered copies. The
## storage ceiling includes starter furniture. Reuse the purchased pieces.
const L = preload("res://home/layout.gd")
const ITEM := 67 # cat cookie jar
var wire_bytes := 0
var peak := 0
var sent := 0
var placed := 0
var spent := 0
var timings := PackedInt64Array()
var then := 0
var fresh := 0
var max_nodes := 0
var stale := PackedByteArray()
var collect_previous := false
var full := "--long" in OS.get_cmdline_user_args()

func flush(a,to):
	if a.link.output.is_empty(): return
	var packet: PackedByteArray = a.link.output.duplicate()
	if a==g:
		wire_bytes += packet.size()
		peak = maxi(peak,packet.size())
		sent += 1
		if collect_previous:
			stale = packet
			collect_previous = false
	to.link.pending.append_array(packet)
	a.link.output.clear()
	to.link.drain_packets()
	check(to.link.pending.is_empty(),"complete packet")

func setup_pair():
	root.add_child(view)
	view.own_world_3d = true
	root.add_child(g)
	view.add_child(peer)
	peer.my = 1
	for node in [g,peer]:
		node.create_game(false)
		node.setup_work()
		node.init_link()
		node.book.path = file+str(node.my)
		node.book.memory_only = true
		if not node.my:
			for n in 12: check(node.book.record(n%2,-1,g.Job.BIG_MOVE),"opening credits")
		node.online = true
		node.started = true
		node.configure_work(6,node.my==1)
		node.link.active = true
		node.link.authenticated = true
	g.sync_book()
	g.home.transmit()
	flush(g,peer)
	await physics_frame
	check(g.book.data.cash==25200 and peer.book.data.cash==25200,"initial cash")

func compare(label: String):
	check(g.home.layout==peer.home.layout,"layout "+label)
	check(g.home.space.rows==peer.home.space.rows,"visible "+label)
	check(g.book.data.cash==peer.book.data.cash and g.book.data.rows.size()==peer.book.data.rows.size(),"shared book "+label)

func send(by: int,cmd: String,accepted:=true,price:=0):
	# Pace guest intents using real time, including in fixed-step runs.
	if by:
		var wait: int = g.last_action+59-Time.get_ticks_msec()
		if wait>0: OS.delay_msec(wait)
	var start := Time.get_ticks_usec()
	var old: int = g.home.layout.rev
	var before: int = g.book.data.cash
	[ g,peer ][by].request("home/"+cmd)
	flush(peer,g)
	flush(g,peer)
	if accepted: timings.append(Time.get_ticks_usec()-start)
	check(g.home.layout.rev==old+int(accepted),"revision "+cmd+" got "+str(g.home.layout.rev)+" after "+str(old))
	check(g.book.data.cash==before-price,"price "+cmd)
	spent += price
	if price and not peer.book.data.rows.is_empty():
		var row: Array = peer.book.data.rows[0]
		check(int(row[1])==by and int(row[3])==-price and int(row[4])==before-price,"receipt")
	compare(cmd)

func add(index: int,ang: int) -> String:
	return "set,0,%d,%d,%d,%d,%d,1,%d"%[ITEM,-1120+index%40*78,-1554+index/40*68,ang%24,ang%7,g.home.layout.rev]

func filled():
	var count: int = L.CAPACITY-L.initial().rows.size()
	for i in count:
		var place := add(i,i)
		send(i%2,place,true,L.price(ITEM))
		placed += 1
		if i%8==0: send(1-i%2,place,false)
		if i%8==7: await physics_frame
		if errors: return
	check(g.home.space.rows.size()==L.CAPACITY,"all pieces visible")
	send(0,add(255,22),false)
	send(1,add(256,5),false)
	check(g.book.data.rows.size()==269,"only paid for 255 new pieces")
	print("full ",g.home.layout.rev," balance ",peer.book.data.cash," bytes ",wire_bytes," peak ",peak)
	for j in 4: await process_frame
	then = OS.get_static_memory_usage()
	fresh = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var last := 500 if full else 267
	for i in last-count:
		var index := (i*47)%count
		var row: Array = g.home.layout.rows[33+index].duplicate()
		row[L.OUT] = 0
		var store := "set,"+",".join(PackedStringArray(row))
		send(i%2,store)
		send(1-i%2,store,false)
		if i==1: collect_previous = true
		send(1-i%2,add(index,i+13))
		placed += 1
		check(g.home.layout.rows.size()==L.CAPACITY and L.stock(g.home.layout,ITEM)==0,"reuse stock")
		if i%5==4: await physics_frame
		if errors: return
	for k in 6: await process_frame
	max_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	check(OS.get_static_memory_usage()<=then*1.1 and fresh==max_nodes,"stable after reuse "+str([fresh,max_nodes]))
	print("reuse ",placed-count," nodes ",fresh," -> ",max_nodes," mem ",then," -> ",OS.get_static_memory_usage())
	check(placed==last and spent==14525 and g.book.data.cash==10675,"inventory and price")
	check(g.book.data.rows.size()==269 and peer.book.data.rows==JSON.parse_string(JSON.stringify(g.book.data.rows)),"all receipts")
	for uid in g.home.space.pieces:
		check(g.home.space.pieces[uid].transform.is_equal_approx(peer.home.space.pieces[uid].transform),"transforms")
	for p in [0,1]:
		check(g.home.editor.history[p].size()==30,"history bound")
	g.book.memory_only = false
	check(g.book.save(g.book.data.duplicate(true)),"local fixture file")
	var saved := g.Wallet.new()
	saved.path = g.book.path
	saved.load_book()
	check(saved.data.cash==g.book.data.cash and saved.data.get("plot")==g.home.layout,"load plot")
	# Delivered late after the new placement. Must never replace newer data.
	peer.link.pending.append_array(stale)
	peer.link.drain_packets()
	compare("late home packet")
	check(wire_bytes<(500000 if full else 200000),"bounded layout traffic")
	peer.home.reset()
	g.home.transmit()
	flush(g,peer)
	compare("resync")

func run():
	await setup_pair()
	send(1,"expand,1,0",true,L.COST[1])
	send(0,"expand,2,1",true,L.COST[2])
	send(1,"expand,1,0",false)
	if not errors: await filled()
	if timings.size():
		timings.sort()
		var n := timings.size()
		print("accepted ",n," messages ",sent," bytes ",wire_bytes," max ",peak," pair us ",timings[n/2],"/",timings[n*95/100],"/",timings[-1])
	for node in [g,peer]:
		node.online = false
		node.link.close()
	if not errors: print("PASS ",placed," placements from both roles, 288 cap, storage, same-item conflict, reload and ledger")
	quit(int(errors>0))
