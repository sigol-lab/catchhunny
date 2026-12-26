extends SceneTree
const Link := preload("res://net/room_link.gd")
var seen := []
var reasons := []
var errors := 0
var link := Link.new()

func check(ok: bool,why: String):
	if not ok:
		errors += 1
		print("FAIL ",why)

func receive(kind: String,body: PackedByteArray):
	if body.size()<32:
		seen.append(kind+body.get_string_from_ascii())
	else:
		seen.append(kind+str(body.decode_u32(0)))
	if kind=="-": link.close()

func add(kind: String,body: PackedByteArray):
	var n := 1+body.size()
	link.pending.append_array(PackedByteArray([n>>24,(n>>16)&255,(n>>8)&255,n&255,kind.unicode_at(0)]))
	link.pending.append_array(body)

func _initialize():
	link.authenticated = true
	link.active = true
	link.packet.connect(receive)
	link.problem.connect(func(reason): reasons.append(reason))
	for s in ["F1","T2","B3","F4","S5","T6","Lpaid","F7","M8","M9","Agrab","F10","Wvisit","Y1","Y2","Z1","B5","B6"]:
		add(s.left(1),s.substr(1).to_ascii_buffer())
	link.drain_packets()
	check(seen==["B3","F4","S5","T6","Lpaid","F7","M9","Agrab","F10","Wvisit","Y2","Z1","B6"],"barrier ordering "+str(seen))
	check(link.pending.is_empty(),"all reports consumed")
	seen.clear()
	var full := PackedByteArray()
	full.resize(1076)
	for i in 200:
		full.encode_u32(0,i)
		add("F",full)
	var length := link.pending.size()
	var tail := link.pending.slice(length-87)
	link.pending.resize(length-87)
	link.drain_packets()
	check(seen==["F198"] and link.pending.size()==994,"keep split final frame")
	for octet in tail:
		link.pending.append(octet)
		link.drain_packets()
	check(link.pending.is_empty() and seen==["F198","F199"],"complete split frame")
	seen.clear()
	add("M","before".to_ascii_buffer())
	add("-",PackedByteArray())
	add("M","after".to_ascii_buffer())
	link.drain_packets()
	check(seen==["Mbefore","-"] and link.pending.is_empty(),"no stale controls after close")
	link.active = true
	link.pending = PackedByteArray([0,4,0,1])
	link.drain_packets()
	check(reasons==["packet"] and not link.active,"invalid size")
	if errors==0: print("PASS 200 burst reports, all 7 channels, actions and wallet barrier, 87 fragments, close during callback")
	quit(int(errors>0))
