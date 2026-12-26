extends "res://tests/removal.gd"
## Two real game clients and two real room processes. The shared fixture
## supplies only the second keyboard: a stick and a numbered button edge.
## No poses, cargo, hand state or money are passed through this file.
const BUTTONS := ["","grab","punch","ride","strap","jump"]
class RoomClient:
	extends "res://yard.gd"
	func smoke(_dt: float):
		pass

var keys_path := ""
var guest_input := Vector2.ZERO
var last_sent := Vector2.INF
var last_press := ""
var sequence := 0
var sent_sequence := -1
var last_step := -90
var guest_frames := 0
var last_seen := -1
var rides := 0
var outward := 0
var noted := 0
var bank_wait := 0
var moving_dist := 0.
var cargo_peak := 0
var both_seated := false
var rejoin := "--rejoin" in OS.get_cmdline_user_args()
var returning := "--returning" in OS.get_cmdline_user_args()
var waiting := false
var restored := false
var secured_ticks := 0

func start():
	var args := OS.get_cmdline_user_args()
	var directory := OS.get_environment("CH_TEST_INVITE").get_base_dir()
	if not "--smoke" in args or not "--full-move" in args or not directory.is_absolute_path() or DisplayServer.get_name()!="headless":
		printerr("Use tests/two_pcs.py --complete with an isolated pair")
		quit(1)
		return
	keys_path = directory.path_join("second-stick")
	ivy = "--scenario=ivy" in args
	hill = "--scenario=hill" in args
	g = RoomClient.new()
	root.add_child(g)
	var host := "--host" in args
	var job := g.Job.IVY_MOVE if ivy else g.Job.HILL_MOVE if hill else g.Job.BIG_MOVE
	for n in 2400:
		await physics_frame
		if g.online and g.job==job and (host or not g.target.is_empty()): break
	if not g.online or g.job!=job or g.my!=int(not host) or g.cloud or not g.book.path.begins_with(directory):
		print("FAIL two-client setup ",host," ",g.job)
		quit(1)
		return
	print("Removal ready ",g.my," ",g.job)
	if host:
		physics_frame.connect(run)
		await rest(64)
		await replay()
	else:
		physics_frame.connect(guest)

func check_packed() -> bool:
	return (g.driver==0 and g.seat==[true,true] and g.straps_on and
		g.work_done==12 and g.bay.count(-2)==12 and g.bay[11]>=0 and g.bay[10]>=0 and
		g.bay[10]!=g.bay[11] and g.grabbing==[-1,-1] and absf(g.speed)<0.02 and
		g.book.data.cash==0 and g.book.data.rows.is_empty())

func wait_for_return():
	waiting = true
	var at := g.truck.position
	var slots: Array = g.bay.duplicate()
	var was_away := false
	for n in 2400:
		await physics_frame
		if not g.online:
			was_away = true
		elif was_away:
			for tick in 120: await physics_frame
			if not check_packed() or g.bay!=slots or g.truck.position.distance_to(at)>0.03:
				failed("load or crew changed while waiting for 2P")
				return
			print("Checkpoint host ",g.bay)
			waiting = false
			restored = true
			return
	failed("no guest reconnect")

func observe():
	if g.work_done!=noted:
		noted = g.work_done
		print("Inventory ",g.my," ",noted," t=",int(g.elapsed))
	var travelling: bool = g.seat==[true,true] and g.driver>=0
	if travelling and not both_seated:
		rides += 1
		if g.straps_on: outward += 1
	both_seated = travelling
	if g.seat==[true,true] and g.driver>=0 and g.straps_on:
		moving_dist += absf(g.speed)/60.
		if absf(g.speed)>1.:
			var num := 0
			for bay in g.bay:
				if bay>=0: num += 1
			cargo_peak = maxi(cargo_peak,num)
	if (not g.online and not waiting) or g.save_error or g.book.data.rows.size()>1 or frames>154000:
		failed("lost room or duplicate transaction")

func run():
	frames += 1
	dist += absf(g.speed)/60.
	observe()
	if sequence!=sent_sequence or guest_input!=last_sent or frames-last_step>=12:
		var f := FileAccess.open(keys_path,FileAccess.WRITE)
		if f:
			f.store_32(sequence)
			f.store_float(guest_input.x)
			f.store_float(guest_input.y)
			f.store_8(BUTTONS.find(last_press))
			f.close()
			sent_sequence = sequence
			last_sent = guest_input
			last_step = frames

func stick(p: int,value: Vector2):
	if p==0: g.motion[0] = value
	else: guest_input = value

func tap(p: int,action: String):
	if p==0:
		g.request(action)
		return
	if action not in BUTTONS:
		failed("unknown key")
		return
	# Allow the second screen to see a preceding grab / seat change.
	if action!="punch":
		for j in 6: await physics_frame
	sequence += 1
	last_press = action
	for j in 12: await physics_frame
	if rejoin and not restored and action=="ride" and trips==5 and g.seat==[true,true]:
		await wait_for_return()

func guest():
	frames += 1
	observe()
	if rejoin and not restored and check_packed():
		if not returning:
			secured_ticks += 1
			if secured_ticks<24: return
			if rides!=9 or outward!=5 or moving_dist<195. or cargo_peak!=4 or last_seen<20:
				failed("too few journeys before restarting 2P")
				return
			print("Checkpoint guest ",g.bay)
			print("PASS 2PC guest leaves fifth truck with fridge and table on board")
			quit(0)
			return
		print("Checkpoint return ",g.bay)
		print("PASS 2PC guest recovered both seats and restrained load")
		restored = true
	if FileAccess.file_exists(keys_path):
		var f := FileAccess.open(keys_path,FileAccess.READ)
		if f and f.get_length()==13:
			var id := f.get_32()
			var motion := Vector2(f.get_float(),f.get_float())
			var index := f.get_8()
			if f.get_error()==OK and motion.is_finite() and index<BUTTONS.size():
				guest_frames += 1
				g.motion[1] = motion.limit_length()
				if returning and last_seen<0:
					# Do not issue the last button from the previous process twice.
					last_seen = id
				if id>last_seen:
					if id>last_seen+1:
						failed("missed second keyboard action")
						return
					last_seen = id
					if index>0: g.request(BUTTONS[index])
	if g.finished and g.book.data.rows.size()==1:
		bank_wait += 1
		if bank_wait>=146:
			confirm(last_seen)
			if guest_frames<1000: failed("empty remote input")
			else: quit(0)

func confirm(presses: int):
	print("Receipt ",g.my," items=",g.work_done," entries=",g.book.data.rows.size()," cash=",g.book.data.cash," rides=",rides," loaded trips=",outward," loaded metres=",moving_dist," peak=",cargo_peak," buttons=",presses)
	if rejoin and not restored:
		failed("missing checkpoint")
		return
	if g.bay.count(-2)!=20 or g.work_done!=20 or not g.finished or g.seat.has(true) or g.grabbing!=[-1,-1] or g.book.data.rows.size()!=1 or g.book.data.rows[0][3]!=g.book.data.cash or cargo_peak!=4 or moving_dist<(166. if returning else 310.) or rides!=(5 if returning else 13) or outward!=(3 if returning else 7) or presses<40:
		failed("final receipt or delivery state")
		return
	print("PASS 2PC 20 deliveries, both seats and one payment")

func paid():
	if trips!=7: failed("journeys")
	confirm(sequence)
	g.set("test_phase",10)
	physics_frame.disconnect(run)
	for j in 116: await physics_frame

func wait_on_floor(i: int):
	# A staggered release or bounce can delay the settlement timer.
	# Wait up to two more seconds without touching the piece.
	for n in 121:
		var b: RigidBody3D = g.loads[i]
		if g.bay[i]==-2:
			print("Settled ",i," additional ticks ",n)
			break
		if n%30==0: print("Settling ",i," tick ",n," timer ",g.settled[i]," v ",b.linear_velocity.length()," angular ",b.angular_velocity.length()," hands ",g.grabbing," ground ",b.position)
		await physics_frame
