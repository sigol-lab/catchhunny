extends SceneTree
## Full building limit plus years of earnings, including new transactions
## arriving while the other player is still receiving old ledger pages.
const Session := preload("res://net/session.gd")
const L := preload("res://village/layout.gd")
var g := Session.new()
var guest := Session.new()
var failures := 0
var pages := 0

func _initialize():
	call_deferred("start")

func check(ok: bool,what: String):
	if not ok:
		if failures<5:
			print("FAIL ",what)
		failures += 1

func deliver():
	var pending: PackedByteArray = g.link.output
	var pos := 0
	while pos+5<=pending.size():
		var span := 0
		for k in 4:
			span = span*256+pending[pos+k]
		var kind := String.chr(pending[pos+4])
		check(span>1 and pos+4+span<=pending.size(),"frame")
		if span<=1 or pos+4+span>pending.size():
			break
		if kind=="L":
			pages += 1
		guest.on_packet(kind,pending.slice(pos+5,pos+4+span))
		pos += span+4
	check(pos==pending.size(),"all bytes")
	g.link.output.clear()

func start():
	var hidden := SubViewport.new()
	hidden.own_world_3d = true
	root.add_child(hidden)
	root.add_child(g)
	hidden.add_child(guest)
	guest.my = 1
	for node in [g,guest]:
		node.create_game(false)
		node.setup_work()
		node.book.path = "res://.tests/long_%d_%d.json"%[OS.get_process_id(),node.my]
		node.online = true
		node.configure_work(41,node.my==1)
	await physics_frame
	var layout := L.empty()
	var k := [0,1,2,3,4,6,8,9,10,11,12,13,14,20,32,48,76]
	for i in 4608:
		var uid: int = layout.rows.size()+1
		var row := [uid,k[i%k.size()],-660+(i%64)*20,-540+(i/64)*15,i%24,i%10,1,uid]
		if g.village.index.problem(row,g.site).is_empty():
			layout.rows.append(row)
			if uid==L.LIMIT:
				break
	layout.rev = layout.rows.size()
	layout.last = layout.rev
	layout.night = true
	check(layout.last==L.LIMIT and not L.clean(layout).is_empty(),"building count")
	g.village.layout = layout
	g.village.publish([],[])
	g.book.data.village = layout
	var n := 12967
	for i in n:
		g.book.data.rows.append(["2026-12-22 10:15:42",i%2,"스무 살림 이삿날",2100,(n-i)*2100])
	g.book.data.cash = n*2100
	g.link.authenticated = true
	g.sync_book()
	g.village.transmit()
	var first: int = g.link.output.size()
	deliver()
	check(guest.village.layout==layout and guest.site.avenue.blocks.size()==g.site.avenue.blocks.size() and not g.site.avenue.blocks.is_empty(),"village")
	check(guest.book.data.cash==g.book.data.cash and guest.book.data.rows.size()==128 and guest.syncing,"first page")
	var t := g.next_page_ms
	g.next_history(t-1)
	check(g.link.output.is_empty(),"paced")
	for i in range(140):
		if i==3:
			g.decide(1,"buy1")
		if i==9:
			g.players[1].position = g.site.stall+Vector3.BACK*1.72
			g.decide(1,"play/0/444/2/50/1")
		g.next_history(t)
		t += 46
		deliver()
		if not g.unsent:
			break
	check(g.book.data.rows.size()>=n+2 and g.book.data.owned==[1],"mid-stream sale and wager")
	check(not guest.syncing and guest.book.data.cash==g.book.data.cash,"wallet")
	check(guest.book.data.rows==JSON.parse_string(JSON.stringify(g.book.data.rows)),"ordered complete history")
	var reload = g.Wallet.new()
	reload.path = g.book.path
	reload.load_book()
	check(reload.data.get("village")==layout and reload.data.get("cash")==guest.book.data.cash,"reload")
	if not failures:
		print("PASS ",layout.last," placed facilities, ",guest.book.data.rows.size()," transactions streamed in ",pages," packets, ",first," initial bytes, guest purchases, payout and full save reload")
	g.link.close()
	guest.online = false
	g.online = false
	g.configure_work(0,false)
	guest.configure_work(0,true)
	await process_frame
	quit(mini(1,failures))
