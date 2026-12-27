extends RefCounted
## Only the bundled runtime connects here. Internet traffic is handled by room.py.
signal packet(kind: String, body: PackedByteArray)
signal problem(code: String)

const MAX_SIZE := 262144
var server := TCPServer.new()
var local: StreamPeerTCP
var token: String
var init: String
var pending := PackedByteArray()
var output := PackedByteArray()
var authenticated := false
var active := false
var start_time := 0
var waiting := true

func start(host: bool, text: String,duo_practice:=false) -> void:
	close()
	token = Crypto.new().generate_random_bytes(24).hex_encode()
	init = ("H" if host else "J") + text.strip_edges()
	var app := ProjectSettings.globalize_path("res://runtime/pythonw.exe")
	if not FileAccess.file_exists(app):
		problem.emit("runtime")
		return
	if server.listen(0,"127.0.0.1") != OK:
		problem.emit("helper")
		return
	var args := ["-B",ProjectSettings.globalize_path("res://net/room.py"),str(server.get_local_port()),token]
	if duo_practice: args.append("--duo-practice")
	if OS.create_process(app,args,false) < 0:
		server.stop()
		problem.emit("helper")
		return
	start_time = Time.get_ticks_msec()
	waiting = true
	active = true

func close() -> void:
	if local:
		local.disconnect_from_host()
		local = null
	server.stop()
	active = false
	authenticated = false
	pending.clear()
	output.clear()
	init = ""
	token = ""

func fail(code: String) -> void:
	close()
	problem.emit(code)

func send(kind: String, data := PackedByteArray()) -> void:
	if not authenticated:
		return
	if data.size() >= MAX_SIZE or output.size()>MAX_SIZE*3:
		fail("packet")
		return
	var head := PackedByteArray()
	head.resize(5)
	var n := data.size()+1
	for i in 4:
		head[i] = (n >> ((3-i)*8)) & 255
	head[4] = kind.unicode_at(0)
	output.append_array(head)
	output.append_array(data)
	flush()

func flush() -> void:
	if output.is_empty() or not local:
		return
	var result := local.put_partial_data(output)
	if result[0] != OK:
		fail("lost")
		return
	output = output.slice(result[1])

func poll() -> void:
	if not active:
		return
	if waiting and Time.get_ticks_msec()-start_time> (29000 if authenticated else 6500):
		fail("offline" if authenticated else "helper")
		return
	if local == null:
		if not server.is_connection_available():
			return
		local = server.take_connection()
		local.set_no_delay(true)
	local.poll()
	var available := local.get_available_bytes()
	if available > 0:
		var result := local.get_partial_data(mini(available,MAX_SIZE+4))
		if result[0] != OK:
			fail("lost")
			return
		pending.append_array(result[1])
	drain_packets()
	if active and local.get_status()!=StreamPeerTCP.STATUS_CONNECTED and available==0:
		fail("lost")
	elif active:
		flush()

# Reports may arrive together after a long draw call. Only the newest
# state per channel matters, but reliable actions, receipts and reconnects
# are ordering barriers. Avoid copying the unread tail on every packet.
const TRANSIENT := ["M","F","B","T","S","Y","Z"]
func deliver_burst(latest: Dictionary):
	for channel in latest:
		if not active: break
		var span: Vector2i = latest[channel]
		packet.emit(channel,pending.slice(span.x,span.y))
	latest.clear()

func drain_packets():
	var offset := 0
	var latest := {}
	while active and pending.size()-offset>=4:
		var size := (pending[offset]<<24)|(pending[offset+1]<<16)|(pending[offset+2]<<8)|pending[offset+3]
		if size<1 or size>MAX_SIZE:
			fail("packet")
			return
		var end := offset+4+size
		if pending.size()<end: break
		var kind := String.chr(pending[offset+4])
		if authenticated and kind in TRANSIENT:
			# Maintain the order of the surviving reports across channels.
			latest.erase(kind)
			latest[kind] = Vector2i(offset+5,end)
			offset = end
			continue
		if not latest.is_empty():
			deliver_burst(latest)
			if not active: return
		var body := pending.slice(offset+5,end)
		offset = end
		if not authenticated:
			if kind!="K" or body.get_string_from_ascii()!=token:
				fail("helper")
				return
			server.stop()
			authenticated = true
			send(init.left(1),init.substr(1).to_utf8_buffer())
			init = ""
			token = ""
		elif kind=="!":
			fail(body.get_string_from_ascii())
			return
		else:
			if kind=="C" or kind=="+":
				waiting = false
			packet.emit(kind,body)
	if not latest.is_empty(): deliver_burst(latest)
	if active and offset>0: pending = pending.slice(offset)
