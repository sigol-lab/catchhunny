extends "res://tests/long_save.gd"
## Stop a ledger stream between pages, pay twice, then resume it.
class Pending:
	var pending := false
	func pending_money() -> bool:
		return pending

func corrupt(d: Dictionary):
	var before := [guest.book.data.duplicate(true),guest.syncing,guest.expected_count]
	guest.on_packet("L",JSON.stringify(d).to_utf8_buffer())
	check(before==[guest.book.data,guest.syncing,guest.expected_count],"invalid ledger update "+str(d.get("start")))

func start():
	var screen := SubViewport.new()
	screen.own_world_3d = true
	root.add_child(screen)
	root.add_child(g)
	screen.add_child(guest)
	guest.my = 1
	for unit in [g,guest]:
		unit.create_game(false)
		unit.setup_work()
		unit.online = true
		unit.book.memory_only = true
	g.link.authenticated = true
	g.cloud = Pending.new()
	for i in 263:
		g.book.data.rows.append(["",i%2,"job",100,(263-i)*100])
	g.book.data.cash = 26300
	g.sync_book()
	deliver()
	check(guest.syncing and guest.guest_rows.size()==128,"first page")
	var stale := {"cash":26300,"owned":[],"rows":guest.guest_rows.duplicate(true),"count":263,"last":false,"start":0}
	g.cloud.pending = true
	for item in [1,0]:
		check(g.book.record(1,item),"provisional purchase")
		g.sync_book()
		g.next_history(g.next_page_ms+99)
		check(g.link.output.is_empty() and g.unsent==135,"no provisional history")
	g.cloud.pending = false
	g.sync_book()
	deliver()
	check(guest.syncing and guest.guest_rows.size()==130 and guest.book.data.cash==26090,"two new receipts ahead of history")
	corrupt(stale)
	var next := {"cash":26090,"owned":[1,0],"rows":g.book.data.rows.slice(130,258),"count":265,"last":false,"start":130}
	for change in [["cash",0],["count",264],["rows",[]],["start",129],["last",true],["start",131],["owned",[.5]]]:
		var damaged := next.duplicate(true)
		damaged[change[0]] = change[1]
		corrupt(damaged)
	var bad := next.duplicate(true)
	bad.rows[65][3] = 42.5
	corrupt(bad)
	for i in [0,6,65,91,126]:
		bad = next.duplicate(true)
		bad.rows[i][4] += 31
		corrupt(bad)
	bad = next.duplicate(true)
	for row in bad.rows: row[4] += 17
	corrupt(bad)
	for j in 2:
		g.next_history(g.next_page_ms+1)
		deliver()
	check(not guest.syncing and guest.book.data.rows==g.book.data.rows,"all receipts")
	for r in guest.book.data.rows:
		check(r[1] is int and r[3] is int and r[4] is int,"whole coins after transfer")
	var restored = preload("res://wallet.gd").new()
	check(restored.restore(JSON.parse_string(JSON.stringify(g.book.data))),"whole saved book")
	for r in restored.data.rows:
		check(r[1] is int and r[3] is int and r[4] is int,"whole coins after reload")
	for key in [1,3,4]:
		var broken = JSON.parse_string(JSON.stringify(g.book.data))
		broken.rows[1][key] += .25
		check(not restored.restore(broken),"reject fractional value")
	corrupt(stale)
	corrupt(next)
	corrupt({"cash":1,"owned":[],"rows":[["",0,"wrong",1,1]],"start":-1,"last":true,"count":266})
	guest.start_play()
	guest.on_packet("L",JSON.stringify({"cash":0,"owned":[],"rows":[],"start":0,"last":true,"count":0}).to_utf8_buffer())
	check(not guest.syncing and guest.book.data.cash==0 and guest.guest_rows.is_empty(),"new room accepts empty history")
	g.cloud = null
	g.link.close()
	g.online = false
	guest.online = false
	await process_frame
	if not failures: print("PASS ledger pagination paused on 2 unsettled purchases, 265 rows in order, stale packets and clean reconnect")
	quit(mini(1,failures))
