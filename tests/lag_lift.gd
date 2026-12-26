extends "res://tests/rig_dynamics.gd"
## Use the two EXE pilots, each observing only its own game instance. Drop,
## reorder and duplicate datagrams, double tap controls and rejoin mid-lift.
const Pilot = preload("res://tests/live_lift.gd")
const DT := 1./60.
var lag := 0
var dropped := 0
var replies := 0
var queue := []
var sequence := 0
var commands := []
var rejoined := false
var peak := 0.
var last_frame := -1

func send_guest(key: String):
	var intent := peer.intent(key)
	commands.append([frames+lag,intent])
	if intent.begins_with("intent/"): commands.append([frames+lag+1,intent])

func send_host(key: String):
	g.decide(0,key)

func report(kind: String,data: PackedByteArray):
	sequence += 1
	if sequence%6==1 or frames%199 in range(0,18):
		dropped += 1
		return
	queue.append([frames+lag+(sequence*5%7-3),kind,data,frames])

func pump_network():
	for item in queue.duplicate():
		if item[0]>frames: continue
		queue.erase(item)
		if item[1]=="M": g.on_packet("M",item[2])
		elif item[3]>last_frame: # QUIC sequence filter for each channel
			peer.on_packet("F",item[2])
			last_frame = item[3]
	while not commands.is_empty() and commands[0][0]<=frames:
		g.on_packet("A",commands.pop_front()[1].to_ascii_buffer())

func reset_network(delay: int):
	lag = delay
	frames = 0
	sequence = 0
	dropped = 0
	replies = 0
	peak = 0.
	last_frame = -1
	rejoined = false
	queue.clear()
	commands.clear()

func run_case(delay: int):
	reset_network(delay)
	var first := Pilot.new()
	var second := Pilot.new()
	g.configure_work(g.Job.TEST_YARD,false)
	yard = g.site
	g.round_id += 1
	g.start_play()
	peer.start_play()
	var car: Rig = yard.rigs[Rig.MINI]
	var fork: Rig = yard.rigs[Rig.FORK]
	for tick in 2800:
		frames += 1
		await physics_frame
		pump_network()
		var done0 := first.step(g,0,DT,send_host)
		var done1 := false
		if not peer.target.is_empty():
			peer.view.render(peer,DT)
			peer.animate(DT)
			done1 = second.step(peer,1,DT,send_guest)
			var replica: Rig = peer.site.rigs[Rig.MINI]
			if replica.dynamics.mode==D.FORKS:
				replies += 1
				peak = maxf(peak,replica.position.y)
				check(replica.pilot==0 and peer.seat[0] and peer.seat[1],"never exit in flight")
				check(replica.dynamics.owner_id==fork.machine_id,"replica support")
		g.tick(DT)
		if car.position.y>1.3 and not rejoined:
			rejoined = true
			queue.clear()
			commands.clear()
			g.on_packet("-",PackedByteArray())
			var high := car.position
			var gap_ticks: int = {15:180,18:360,21:600,30:600}[lag]
			for gap in gap_ticks: await physics_frame
			check(not g.online and car.position.distance_to(high)<.002 and not g.acting[1],"disconnect freezes suspended occupant")
			g.start_play()
			peer.start_play()
			check(car.dynamics.mode==D.FORKS and fork.dynamics.load_id==car.machine_id,"preserve attachment")
		report("M",peer.view.motion_frame(peer,DT))
		if not tick%2: report("F",g.live_frame())
		if done0 and done1:
			check(rejoined and replies>40 and peak>1.94 and dropped>20,"active loss and reconnect")
			check(guest_landed(car) and peer.seat==g.seat and g.seat==[false,true] and fork.pilot==1,"one safe exit after landing")
			check(first.checked and second.checked and first.distance>1. and second.distance>1.,"drove carrying occupied car")
			check(g.book.data.rows.is_empty() and not g.finished,"no unintended payment")
			print("Lift ",roundi(lag*2000./60.)," ms, dropped ",dropped," reports, observed peak ",peak," m, landed ",car.position)
			return
	check(false,"timeout phases "+str([first.phase,second.phase]))

func guest_landed(car: Rig) -> bool:
	var displayed: Rig = peer.site.rigs[Rig.MINI]
	return displayed.dynamics.mode==D.ROAD and car.dynamics.mode==D.ROAD and displayed.position.distance_to(car.position)<.06

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.legacy_test = true
	for delay in [15,18,21,30]:
		await run_case(delay)
		if errors: break
	if not errors: print("PASS 500/600/700/1000ms forklift, 3/6/10s suspended with guest driver, double tap, loss bursts, reconnect while raised and exits")
	quit(int(errors>0))
