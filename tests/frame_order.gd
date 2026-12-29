extends "res://tests/rig_dynamics.gd"
## Corrupt changes of assignment and input snapshots at wire boundaries.
var attempts := 0

func snapshot() -> Array:
	return [peer.round_id,peer.job,peer.target.duplicate(),peer.view.ack_seen,peer.seat.duplicate(),peer.work_done,peer.speed,peer.players[0].position]

func reject(frame: PackedByteArray,what: String):
	var prior := snapshot()
	peer.on_packet("F",frame)
	check(prior==snapshot(),what)
	attempts += 1

func start():
	setup_pair()
	g.online = true
	g.legacy_test = true
	g.book.memory_only = true
	peer.book.memory_only = true
	g.configure_work(0,false)
	g.round_id = 1
	g.last_input_ack = 60
	peer.view.sequence = 65
	var first := g.live_frame()
	peer.on_packet("F",first)
	check(peer.job==0 and peer.round_id==1 and peer.view.ack_seen==60,"first frame")
	g.configure_work(3,false)
	g.round_id = 2
	g.last_input_ack = 63
	var good := g.live_frame()
	for j in range(4):
		var bad := good.duplicate()
		bad.encode_float(4+(7*j+3)*4,2.)
		reject(bad,"invalid actor quaternion "+str(j))
	for j in g.loads.size():
		var bad := good.duplicate()
		bad.encode_float(4+(63+8*j+4)*4,2.)
		reject(bad,"invalid furniture "+str(j))
	for field in [[0,NAN],[0,1000001.],[19,INF],[30,-1.],[32,4.],[44,-1.],[44,4194304.],[44,1048576.5],[46,3.25],[47,1.5],[47,.0],[50,2.],[54,-100.]]:
		var bad := good.duplicate()
		bad.encode_float(4+int(field[0])*4,field[1])
		reject(bad,"invalid field "+str(field[0]))
	for stop in [0,18,224,good.size()-4,good.size()-1]:
		reject(good.slice(0,stop),"truncated "+str(stop))
	peer.on_packet("F",good)
	check(peer.job==3 and peer.round_id==2 and peer.view.ack_seen==63,"valid transition")
	first.encode_u32(0,64)
	reject(first,"old job with new acknowledgement")
	var older := good.duplicate()
	older.encode_u32(0,61)
	older.encode_float(4,177.)
	reject(older,"reordered input receipt")
	var m := PackedFloat32Array([.5,0.,3.,0.,0.]).to_byte_array()
	m.encode_u32(12,64)
	g.on_packet("M",m)
	m.encode_float(0,-.5)
	m.encode_float(8,0.)
	for j in [64,63,60,0]:
		m.encode_u32(12,j)
		g.on_packet("M",m)
	check(g.acting[1] and g.sprinting[1] and g.motion[1].x==.5,"duplicate input was ignored")
	g.last_move = Time.get_ticks_msec()-451
	g.simulate(1./60.)
	check(not g.acting[1] and not g.sprinting[1] and g.motion[1].is_zero_approx(),"blackout clears held inputs")
	g.last_input_ack = 0xffffffff
	m.encode_u32(12,1)
	g.on_packet("M",m)
	check(g.last_input_ack==1 and g.motion[1].x==-.5,"sequence wrap")
	g.on_packet("-","".to_ascii_buffer())
	g.footing[0].momentum = Vector3.RIGHT*12.
	g.allowance = 0.
	g.start_play()
	peer.start_play()
	check(g.motion[1].is_zero_approx() and g.last_input_ack==0 and g.footing[0].momentum.is_zero_approx() and g.allowance==8.,"rejoin clears carried input")
	check(peer.view.sequence==0 and peer.view.ack_seen==0 and peer.target.is_empty(),"rejoin clears replay")
	peer.on_packet("F",g.live_frame())
	check(not peer.target.is_empty() and peer.job==3,"first frame after rejoin")
	g.configure_work(g.Job.HOME,false)
	g.round_id += 1
	var room := g.live_frame()
	for duo in [[0.,-1.,0.,0.],[1.,1.,-1.,-1.],[289.,3.,1.,1.],[3.5,5.,-1.,1.],[8.,7.,2.,1.]]:
		var corrupt := room.duplicate()
		for j in 4: corrupt.encode_float(4+4*(55+j),duo[j])
		reject(corrupt,"invalid seat tuple "+str(duo))
	peer.on_packet("F",room)
	check(peer.job==g.Job.HOME and peer.home.seated==[-1,-1],"valid home frame still accepted")
	g.on_packet("P","direct 52.4".to_ascii_buffer())
	for report in ["","unknown 32","relay","relay -2","relay +nan","direct 50 87","direct 900000000"]:
		g.on_packet("P",report.to_ascii_buffer())
	check(g.rtt==52 and g.path_kind=="direct","ignore invalid latency reports")
	g.on_packet("P","direct 74".to_ascii_buffer())
	check(g.rtt==74 and g.variation>0.,"signal tracking")
	g.on_packet("P","relay 530".to_ascii_buffer())
	check(g.rtt==530 and g.variation==0.,"new path resets variation")
	g.configure_work(g.Job.VILLAGE,false)
	g.round_id += 1
	peer.on_packet("F",g.live_frame())
	g.roster.ensure(g)
	peer.on_packet("B",g.roster.packet())
	check(peer.roster.second!=null and peer.roster.side==[false,false],"new secondary room")
	var secondary: PackedByteArray = g.roster.packet()
	secondary.encode_u32(0,3)
	secondary.encode_float(4+3*4,2.)
	peer.on_packet("B",secondary)
	check(peer.roster.side==[false,false],"damaged frame cannot transfer both players")
	g.online = false
	peer.online = false
	if errors==0: print("PASS ",attempts," stale or corrupt state frames, wrap, held input timeout, reconnect and secondary assignment")
	quit(int(errors>0))
