extends "res://tests/two_jobs.gd"
const Rooms = preload("res://village/roster.gd")

func run():
	for a in range(-1,65):
		for c in range(-1,65):
			var packed := Rooms.pin_pack([true,false],[a,c])
			if Rooms.pin_read(packed,0)!=a or Rooms.pin_read(packed,1)!=c or packed&3!=1:
				check(false,"pin overflow %s %s"%[a,c])
				quit(1)
				return
	join()
	await boot()
	take(0,63)
	take(1,64)
	if not check(b and g.street().ticket==63 and b.street().ticket==64,"late tickets"):
		quit(1)
		return
	await step(5)
	for j in [[63,64],[64,63],[64,64],[63,63],[63,64]]:
		for p in 2: g.roster.select(g,p,j[p])
		sync()
		check(peer.roster.pins==j,"cross pin %s -> %s"%[j,peer.roster.pins])
	await arrive(0,g)
	await arrive(1,b)
	await step(15)
	sync()
	check(g.job==63 and b.job==64 and peer.roster.pins==[63,64],"two open sites")
	check(g.live_frame().size()<=1076 and g.roster.packet().size()<=1076,"datagram sizes")
	var saved: Array = peer.roster.pins.duplicate()
	var o: PackedByteArray = g.roster.packet()
	for h in [0xffff,65536,0x84000000]:
		o.encode_u32(0,h)
		peer.on_packet("B",o)
		check(peer.roster.pins==saved,"bad field")
	g.started = false
	g.free()
	peer.free()
	view.free()
	if not errors: print("PASS 4356 pin pairs, both late sites, separated origins and hostile headers")
	quit(int(errors>0))
