extends "res://tests/lag_lift.gd"
## Real input and local route selection after a staged approach to the bridge.
## Distinct player worlds. Lag the lot frame, reorder the street packet, and
## interrupt the join before one peer receives the new coordinate origin.
const Trip = preload("res://tests/live_walk.gd")
const Steps = preload("res://tests/drive_steps.gd")
var streets := []
var receipt := []
var gap := 0.
var switch_frame := -1
var old_packet := PackedByteArray()
var last_own := Vector2.INF
var largest := 0.
var seen_wallet := false
var resuming := false
var frozen := Vector2.ZERO
var interruption := -1.
var first_error := -1.

func pump_street():
	for item in streets.duplicate():
		if item[0]>frames: continue
		streets.erase(item)
		peer.on_packet("T",item[1])
	if receipt and frames>=receipt[0]:
		peer.on_packet("L",receipt[1])
		peer.on_packet("L",receipt[1])
		receipt.clear()

func trip(delay: int, reconnect: bool):
	reset_network(delay)
	streets.clear()
	receipt.clear()
	last_own = Vector2.INF
	largest = 0.
	gap = 0.
	switch_frame = -1
	seen_wallet = false
	resuming = false
	interruption = -1.
	first_error = -1.
	old_packet.clear()
	var host_walk := Trip.new()
	var guest_walk := Trip.new()
	host_walk.advance(4)
	guest_walk.advance(4)
	g.book = g.Wallet.new()
	g.book.memory_only = true
	peer.book = peer.Wallet.new()
	peer.book.memory_only = true
	g.started = true
	g.round_id += 1
	g.configure_work(g.Job.VILLAGE,false)
	g.start_play()
	peer.start_play()
	await physics_frame
	for i in 8:
		await physics_frame
		g.tick(DT)
	Steps.ask(g,0)
	check(g.site.ticket==0,"accepted")
	Steps.stand(g,0,Vector3(63,0,-12.1))
	Steps.stand(g,1,Vector3(55,0,-12.0))
	var arrived := false
	for i in 5900:
		frames += 1
		await physics_frame
		pump_street()
		pump_network()
		if not peer.target.is_empty():
			peer.view.render(peer,DT)
			peer.animate(DT)
			if peer.street():
				var location: Vector2 = peer.street().map_point(peer.players[1].position)
				if resuming:
					# A new connection has no prediction history. The host froze
					# before it could receive the old in-flight movement.
					interruption = location.distance_to(last_own)
					first_error = location.distance_to(frozen)
					resuming = false
				elif last_own.is_finite():
					largest = maxf(largest,location.distance_to(last_own))
				last_own = location
			guest_walk.step(peer,1,DT,send_guest)
		host_walk.step(g,0,DT,send_host)
		g.tick(DT)
		if i%7==0: g.animate(DT)
		if not arrived and g.street_plot:
			arrived = true
			switch_frame = frames
			if reconnect:
				frozen = g.street().map_point(g.players[1].position)
				resuming = true
				g.on_packet("-",PackedByteArray())
				queue.clear()
				commands.clear()
				streets.clear()
				for k in 13: await physics_frame
				check(not g.online and g.on_road(1),"split at disconnect")
				g.start_play()
				peer.start_play()
				rejoined = true
			# Interleave reliable initial street and newer snapshots in both orders.
			var street := g.visit.live_packet(g)
			streets.append([frames+delay+(-5 if delay==15 else 12),street])
			streets.append([frames+delay+39,street])
		if g.street_plot and i%3==0 and i%17!=0:
			streets.append([frames+delay+(i%13-6),g.visit.live_packet(g)])
		if not g.street_plot and not arrived and i%20==0:
			old_packet = g.live_frame()
		if arrived and frames-switch_frame==delay+58:
			check(peer.street_plot and peer.parked_town and peer.parked_town.ticket==0,"remote knows address")
			if not old_packet.is_empty(): peer.on_packet("F",old_packet)
			check(peer.street_plot and peer.job==0,"old frame cannot return player to town")
		report("M",peer.view.motion_frame(peer,DT))
		if not i%2: report("F",g.live_frame())
		if g.finished and not seen_wallet:
			seen_wallet = true
			var ledger := JSON.stringify({"cash":g.book.data.cash,"owned":g.book.data.owned,"rows":g.book.data.rows,"start":0,"last":true,"count":1})
			receipt = [frames+lag,ledger.to_utf8_buffer()]
		if peer.street_plot and g.street_plot and i%4==0:
			gap = maxf(gap,g.players[1].position.distance_to(peer.players[1].position))
		if host_walk.phase==16 and guest_walk.phase==16:
			check(arrived and seen_wallet and dropped>100 and (reconnect==rejoined),"loss, ledger, entry and rejoin")
			check(g.book.data.rows.size()==1 and peer.book.data.rows.size()==1 and g.book.data.cash==450 and peer.book.data.cash==450,"one payment")
			check(g.job==41 and peer.job==41 and not g.street_plot and not peer.street_plot,"back in town")
			check(largest<.23,"walking jump during continuous connection "+str(largest))
			if reconnect:
				check(interruption>=0. and interruption<=peer.view.MAX_LEAD and first_error<.12,"host position on reconnect "+str([interruption,first_error]))
			print("Walk RTT ",roundi(delay*2000./60.)," drops ",dropped," largest guest step ",largest," local gap ",gap," reconnect step ",interruption," host error ",first_error)
			return
		if errors: return
	check(false,"walk timeout "+str([g.job,peer.job,host_walk.phase,guest_walk.phase,g.players[1].position,peer.players[1].position]))

func start():
	setup_pair()
	var reconnect := "--at-gate" in OS.get_cmdline_user_args()
	for delay in [30,21,18,15]:
		await trip(delay,reconnect)
		if errors: break
	if not errors: print("PASS 500/600/700/1000ms separate route guidance, handoff, unassisted sofa, two messages and one receipt, rejoin=",reconnect)
	quit(int(errors>0))
