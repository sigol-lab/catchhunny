extends "res://tests/rig_dynamics.gd"
## Profile both copies after loading. Work only, excluding renderer, IPC and
## fixed-step waits. Static rig frames are common even on a busy town street.
const DT := 1./60.

func stats(series: PackedInt64Array) -> String:
	series.sort()
	var n := series.size()
	return "%d/%d/%d"%[series[n/2],series[n*95/100],series[n*99/100]]

func measure(id: int):
	g.configure_work(id,false)
	g.round_id += 1
	g.online = true
	g.legacy_test = true
	g.book.memory_only = true
	peer.on_packet("F",g.live_frame())
	var host := PackedInt64Array()
	var send := PackedInt64Array()
	var receive := PackedInt64Array()
	var draw := PackedInt64Array()
	var wall := PackedInt64Array()
	var max_bytes := 0
	for n in 1680:
		await physics_frame
		var t := Time.get_ticks_usec()
		g.tick(DT)
		g.animate(DT)
		var simulated := Time.get_ticks_usec()
		if n>=240: host.append(simulated-t)
		if n%2==0:
			var data := g.live_frame()
			max_bytes = maxi(max_bytes,data.size())
			var encoded := Time.get_ticks_usec()
			peer.on_packet("F",data)
			var end := Time.get_ticks_usec()
			if n>=240:
				send.append(encoded-simulated)
				receive.append(end-encoded)
		var begin := Time.get_ticks_usec()
		peer.view.render(peer,DT)
		peer.animate(DT)
		var after := Time.get_ticks_usec()
		if n>=240:
			draw.append(after-begin)
			wall.append(after-t)
	check(max_bytes<=1076 and peer.round_id==g.round_id and peer.job==id,"packet and job")
	for r in g.site.rigs:
		var other = peer.site.rigs[r.machine_id]
		if r.available:
			check(other.pilot==r.pilot and other.target_pose.origin.distance_to(r.position)<.15,"pose "+str([id,r.machine_id]))
	print("pair_us ",id," host=",stats(host)," send=",stats(send)," receive=",stats(receive)," guest=",stats(draw)," both=",stats(wall)," bytes=",max_bytes)

func start():
	setup_pair()
	for id in [40,42,41]: await measure(id)
	if not errors: print("PASS paired host, receive and animation CPU timing (median/p95/p99)")
	quit(int(errors>0))
