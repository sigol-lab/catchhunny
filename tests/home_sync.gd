extends "res://tests/home_limit.gd"
## A shared desk with three small movable objects. Deliver edits twice,
## suppress one, then request two refreshes in the same throttle interval.
func stale_packet() -> PackedByteArray:
	return JSON.stringify({"type":"home","plot":g.home.layout}).to_utf8_buffer()

func lose_edits():
	var rev: int = peer.home.layout.rev
	var delayed := stale_packet()
	g.request("home/night")
	g.link.output.clear()
	g.request("home/night")
	flush(g,peer)
	check(peer.home.awaiting_full and peer.home.layout.rev==rev,"wait for full without partial update")
	peer.on_packet("W",delayed)
	check(peer.home.awaiting_full and peer.home.want_rev==rev+2,"equal old snapshot did not close the gap")
	peer.home.seated[1] = 1
	check(not peer.home.attach_rider(1),"never snap onto a wall while waiting for the desk")
	peer.home.seated[1] = -1
	peer.link.output.clear()
	peer.home.ask_reload(peer.home.retry_at-1)
	check(peer.link.output.is_empty(),"no refresh storm after a delayed reply")
	peer.home.ask_reload(peer.home.retry_at)
	check(not peer.link.output.is_empty(),"lost repair request retried")
	flush(peer,g)

func run():
	await setup_pair()
	var early := stale_packet()
	send(0,"set,0,5,-420,170,0,0,1,0",true,L.price(5))
	send(1,"set,0,71,-490,170,0,0,1,1",true,L.price(71))
	send(0,"set,0,79,-350,158,0,0,1,2",true,L.price(79))
	send(1,"set,0,72,-420,170,0,0,1,3",true,L.price(72))
	check(g.home.compact and peer.home.compact,"incremental updates negotiated")
	if errors: quit(1); return
	var old: Array = g.home.layout.rows[36]
	collect_previous = true
	send(1,"set,34,5,-490,160,6,0,1,1")
	for id in [34,35,36,37]:
		var obj = peer.home.space.pieces[id]
		check(obj.transform.is_equal_approx(g.home.space.pieces[id].transform) and obj.position.y>.08 and peer.home.layout.rows[id-1][L.REV]==5,"desk group "+str(id))
	send(0,"set,"+",".join(PackedStringArray(old)),false)
	var paid: int = g.book.data.cash
	send(1,"undo")
	check(peer.home.layout.rows[34][L.X]==-490 and peer.home.layout.rows[36][L.Z]==170,"undo group")
	peer.on_packet("W",early)
	peer.link.pending.append_array(stale)
	peer.link.drain_packets()
	compare("older full and older edit")
	check(peer.book.data.cash==paid,"free edit")
	lose_edits()
	flush(g,peer)
	flush(peer,g)
	compare("after missed day/night flags")
	lose_edits()
	check(g.home.reload_requested and g.link.output.is_empty(),"refresh throttled")
	g.home.serve_reload(g.home.next_reload)
	flush(g,peer)
	flush(peer,g)
	compare("second request also honored")
	var baseline: Dictionary = g.home.layout.duplicate(true)
	var row: Array = baseline.rows.back().duplicate()
	row[L.REV] = baseline.rev+1
	var d := {"type":"home_update","rev":baseline.rev+1,"wings":baseline.wings,"night":false,"total":37,"rows":[row]}
	for key in ["rev","total","wings","night","rows"]:
		var bad := d.duplicate(true)
		bad.erase(key)
		check(L.patched(baseline,bad).is_empty(),"missing "+key)
	for value in [[row,row],[row,[]],["bad"],[[]],false,[]]:
		d.rows = value
		check(L.patched(baseline,d).is_empty(),"malformed rows")
	for field in L.WIDTH:
		var r := row.duplicate()
		r[field] = 90000000
		d.rows = [r]
		check(L.patched(baseline,d).is_empty(),"bad field "+str(field))
	check(baseline==peer.home.layout,"no mutation")
	# On a new connection, an unmodified client can just ignore the
	# advertisement. Confirm the server still sends a complete plot.
	g.home.begin_session()
	peer.home.begin_session()
	g.home.transmit()
	flush(g,peer)
	peer.link.output.clear()
	g.request("home/night")
	check(not g.home.compact,"no unsolicited edits")
	var raw: Dictionary = JSON.parse_string(g.link.output.slice(5).get_string_from_utf8())
	check(raw.get("type")=="home" and raw.has("plot"),"compatible full snapshot")
	flush(g,peer)
	compare("legacy client")
	for node in [g,peer]:
		node.online = false
		node.link.close()
	if not errors: print("PASS 2-peer tabletop rotation and undo, stale rows, 2 missed revisions twice, 19 invalid edits and legacy fallback")
	quit(int(errors>0))
