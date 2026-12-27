extends RefCounted
## Observe a whole paid shift from a second physics world. Only real F and T
## payloads from the host pass to this client. Motion commands here belong to
## the ordinary two-stick traversal test, not to a second human or network PC.
const Session = preload("res://net/session.gd")
const DT := 1./60.
var remote
var screen: SubViewport
var due := []
var fresh := [-1,-1]
var sent := 0
var lost := 0
var stale := 0
var validated := 0
var held := 0
var replaced := false
var last_job := -1
var old_host := -1
var samples := 0
var peak_bytes := 0
var first_frame := false
var bad := false

func reset(t):
	if not screen:
		screen = SubViewport.new()
		screen.own_world_3d = true
		screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
		screen.gui_disable_input = true
		t.root.add_child(screen)
	if remote:
		remote.online = false
		remote.started = false
		remote.free()
	due.clear()
	fresh.fill(-1)
	first_frame = false
	old_host = t.g.get_instance_id()
	remote = Session.new()
	screen.add_child(remote)
	remote.my = 1
	remote.create_game(false)
	remote.setup_work()
	remote.book.memory_only = true
	remote.started = true
	remote.configure_work(0,true)
	remote.on_packet("+",PackedByteArray())

func state(g) -> Array:
	var s = g.site
	return [g.job,g.round_id,g.work_done,g.finished,g.seat.duplicate(),s.hand.duplicate(),
		s.grip_side.duplicate(),s.state.duplicate(),s.stage,s.tool.duplicate()]

func extra(g) -> PackedFloat32Array:
	var words := PackedFloat32Array()
	g.site.pack_extra(words)
	return words

func compare(t,expected: Array,body: PackedFloat32Array,when: int):
	if remote.job!=last_job or not remote.street_plot or not remote.site or remote.target.is_empty():
		bad = true
		t.check(false,"client did not reassemble street & site "+str([when,last_job,remote.job]))
		return
	var got := state(remote)
	if got!=expected:
		print("Expected ",expected,"\nDecoded ",got)
		bad = true
		t.check(false,"guest state "+str([last_job,when]))
		return
	# A fixed point word must round-trip. Permit only the normal rounding
	# of floating point timers at the clamp boundaries.
	var unpacked := extra(remote)
	var different := body.size()!=unpacked.size()
	for i in mini(body.size(),unpacked.size()):
		if absf(body[i]-unpacked[i])>.00014:
			different = true
			break
	if different:
		print("Words ",body,"\nRestored ",unpacked)
		bad = true
		t.check(false,"guest work extension "+str([last_job,when]))
		return
	validated += 1
	if not first_frame:
		if replaced and not remote.site.hand.has(-1): samples += 1
		first_frame = true

func send(t,now: int):
	var g = t.g
	var f: PackedByteArray = g.live_frame()
	var street: PackedByteArray = g.visit.live_packet(g)
	peak_bytes = maxi(peak_bytes,f.size())
	if f.size()>1076 or street.size()!=860:
		t.check(false,"frame budget")
		bad = true
		return
	var n := int(now/2)
	var lag := 15+3*(int(n/195)%3)
	for ch in 2:
		sent += 1
		# One fifth of the unreliable reports and a 1.5 second freeze.
		if (n+ch*2)%5==2 or (n%3200>=833 and n%3200<878):
			lost += 1
			continue
		var ticks := lag+((n*17+ch*11)%13)-6
		var msg := [now+ticks,ch,now,street if ch else f]
		if ch==0: msg.append_array([state(g),extra(g)])
		due.append(msg)
		if n%113==31:
			var again := msg.duplicate()
			again[0] += 17
			due.append(again)

func receive(t,now: int):
	for msg in due.duplicate():
		if now<int(msg[0]): continue
		due.erase(msg)
		var k: int = msg[1]
		if msg[2]<=fresh[k]:
			# The production relay filters each datagram channel separately.
			stale += 1
			continue
		fresh[k] = msg[2]
		remote.on_packet("T" if k else "F",msg[3])
		if not k: compare(t,msg[4],msg[5],msg[2])
		if bad: return
	if not remote.target.is_empty():
		remote.view.render(remote,DT)
		if now%6==0: remote.animate(6.*DT)

func tick(t):
	if bad or t.errors: return
	var g = t.g
	if g.job<50 or not g.street_plot: return
	last_job = g.job
	if not remote or old_host!=g.get_instance_id(): reset(t)
	if g.site.hand[0]>=0 and g.site.hand[0]==g.site.hand[1]: held += 1
	else: held = 0
	if not replaced and held>=91:
		replaced = true
		reset(t)
		print("New guest during grip ",last_job," item ",g.site.hand[0]," at ",t.clock_ticks)
	if t.clock_ticks%2==0: send(t,t.clock_ticks)
	receive(t,t.clock_ticks)

func finish(t):
	if bad or not remote: return
	for k in range(1,58):
		if k%2==0: send(t,t.clock_ticks+k)
		receive(t,t.clock_ticks+k)
		if bad: return
	var ok: bool = samples==1 and replaced and validated>2000 and remote.finished and remote.work_done==t.g.work_done and remote.street().ticket==t.g.street().ticket and stale>100 and lost>sent*.19
	t.check(ok,"guest did not see final shift "+str([samples,replaced,validated,remote.finished,remote.work_done]))
	print("Echo ",last_job," samples ",validated," sent ",sent," lost ",lost," stale ",stale," bytes ",peak_bytes," grips ",samples," done ",remote.finished)
	remote.online = false
	remote.started = false
	screen.free()
