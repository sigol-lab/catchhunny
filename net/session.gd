extends "res://jobs/dispatch.gd"

const RoomLink := preload("res://net/room_link.gd")
signal invitation_ready
signal joined
signal waiting_again
signal left(reason: String)
signal book_changed
var link := RoomLink.new()
var cloud
var solo
# An opt-in two-player rehearsal has neither a login session nor persistent
# town data. It uses a separate invitation protocol and a transient wallet.
var duo_practice := "--duo-practice" in OS.get_cmdline_user_args() and not "--solo" in OS.get_cmdline_user_args() and not "--smoke" in OS.get_cmdline_user_args()
const DUO_CASH := 100000
const DUO_NOTE := "연습용 10만 코인을 함께 써요. 방장이 나가면 마을과 가계부가 사라져요. 사진은 각자의 PC에 남아요."
var life := preload("res://village/life.gd").new()
var outfits := preload("res://net/outfits.gd").new()
var my := 0
var calendar := preload("res://village/calendar.gd").new()
var ground_light := preload("res://village/light_stage.gd").new()
var footprints := preload("res://village/traces.gd").new()
var upholstery := preload("res://jobs/upholstery.gd").new()
var started := false
var online := false
var room_code := ""
var quality := ""
var rtt := -1
var variation := 0.
var path_kind := ""
var ping_at := 0
var ping_prev := -1

func fresh_reading():
	rtt = -1
	ping_prev = -1
	ping_at = 0
	path_kind = ""
	variation = 0.

func latency_report(payload: PackedByteArray):
	if payload.size()>32: return
	var pair := payload.get_string_from_ascii().split(" ",false)
	if pair.size()!=2 or pair[0] not in ["direct","relay"] or not pair[1].is_valid_float(): return
	var ms := float(pair[1])
	if not is_finite(ms) or ms<0. or ms>60000.: return
	var number := roundi(ms)
	var now := Time.get_ticks_msec()
	# A relay/direct switch or a long gap starts a fresh reading. The
	# previous room's latency must never describe a new player.
	if path_kind!=pair[0] or now-ping_at>4500 or ping_prev<0:
		variation = 0.
	else:
		variation = lerpf(variation,absf(number-ping_prev),.31)
	ping_prev = number
	ping_at = now
	rtt = number
	path_kind = pair[0]
	quality = ("중계" if path_kind=="relay" else "직접")+"  "+str(number)+" ms"

var target := []
var last_move := 0
var last_frame := 0
var last_action := 0
var last_direction := Vector2.ZERO
var last_buttons := 0
var last_input_ack := 0
var last_jump := -1
var view := preload("res://net/guest_view.gd").new()
var last_sent := 0
var guest_rows := []
var syncing := false
var expected_count := -1
var sent_count := -1
var unsent := 0
var next_page_ms := 0
const Residents = preload("res://village/directory.gd")
var fair := preload("res://village/fair.gd").new()
var village := preload("res://village/controller.gd").new()
var legacy_test := false
var home := preload("res://home/controller.gd").new()
var allowance := 8.0
const Shifts = preload("res://shifts.gd")
var shifts := Shifts.new()
const Visit = preload("res://village/visit.gd")
var visit := Visit.new()
var roster := preload("res://village/roster.gd").new()

func decorate() -> void:
	super.decorate()
	# A moving contract represents the delivered vehicle with its larger
	# cargo body. Keep its selected finish across purchases and reconnects.
	if not starter_model or not is_instance_valid(parked_town) or hub:
		return
	for idx in parked_town.working:
		if idx in [village.Fleet.FIRST,village.Fleet.FIRST+1] and parked_town.working[idx]==truck:
			var shade: int = village.color_for(parked_town.rigs[idx].kind)
			if shade:
				starter_model.set_finish(Color(village.Fleet.COLORS[shade]))
			break

func current(p: int):
	return roster.owner(self,p)

func pet_town():
	return hub.street() if hub else street()

func stride(p: int) -> float:
	var freight = (hub.life if hub else life).haul
	if freight.busy(p): return walk_speed(p)*freight.pace(p)
	if job==Job.HOME and (life.annex.wading[p] or life.studio.wading[p]): return walk_speed(p)*.64
	if sprinting[p] and (acting[p] or with_pet(p) or playtime.passenger(p)):
		return walk_speed(p)
	return super.stride(p)

func with_pet(p: int) -> bool:
	var town = pet_town()
	return town!=null and town.pets.carried[p]>=0

func in_village(p: int) -> bool:
	var active = current(p)
	return not life.roam.active(p) and active.on_road(p) and not active.seat[p] and not active.holding_work(p) and active.street() and active.street().hand[p]<0

func doll(body: Node3D,idx: int) -> Dictionary:
	var d := super.doll(body,idx)
	d.rig = preload("res://jobs/pose_rig.gd").new()
	d.rig.bind(self,d,idx)
	outfits.Outfit.fit(self,d,idx,outfits.worn[idx])
	return d

func overhead_grip(p: int) -> bool:
	var loads = (hub.life if hub else life).haul
	return loads.high[p] and loads.busy(p) and loads.body(loads.grip[p]).mass>loads.SMALL

func hand_task(p: int,k: int) -> Vector3:
	var normal := super.hand_task(p,k)
	var team = (hub.life if hub else life).team
	if not seat[p] and team.enabled:
		var target0: Vector3 = team.wrist(self,p,k)
		if target0.is_finite(): return target0
	if not seat[p]:
		var active_arm: Vector3 = (hub.life if hub else life).haul.hand_target(p,k)
		if active_arm.is_finite(): return to_local(active_arm)
	if k!=1 or normal.is_finite() or seat[p]: return normal
	var grip: Vector3 = (hub.life if hub else life).rigging.palms[p]
	return to_local(grip) if grip.is_finite() else normal

func road_pose(next: Transform3D,wheelbase:=1.6) -> Transform3D:
	var tools = hub.life.rigging if hub else life.rigging
	var result := super.road_pose(next,wheelbase)
	if not hub and life.roam.mire.alive: result = life.roam.grade(self,result,wheelbase)
	if not hub and life.rescue.bridge: result = life.rescue.grade(self,result,wheelbase)
	if site is Field and not site.grade_profile.is_empty(): result = site.over_grade(result,wheelbase)
	if tools.devices.is_empty(): return result
	return tools.grade(self,result,wheelbase)

func near_truck(i: int) -> bool:
	if job==Job.HOME and (absf(truck.position.y-players[i].position.y)>2.03 or life.studio.gear.lock>=0): return false
	return super.near_truck(i)

func floor_at(at: Vector3) -> float:
	if job==Job.HOME and life.studio.lower.on and at.x> -14. and at.y< -.198: return -4.25
	var tools = hub.life.rigging if hub else life.rigging
	var h := super.floor_at(at)
	if not hub and life.roam.mire.alive: h = life.roam.floor_level(self,at,h)
	if not hub and life.rescue.bridge: h = life.rescue.floor_level(self,at,h)
	if site is Field and not site.grade_profile.is_empty(): h = maxf(h,site.deck_height(at))
	if tools.devices.is_empty(): return h
	return tools.floor_level(self,at,h)

func configure_work(next: int, view_only: bool) -> void:
	if not hub and next==Job.HOME and roster.second:
		roster.clear(self)
	calendar.needs_render = true
	if not view_only:
		legacy_batch = false
		light_order = "--full-orders" not in OS.get_cmdline_user_args()
	visit.before(self,next)
	if not view_only:
		if book.cloud and my==0:
			book.begin(next)
		# Rotate through all six designs across two three-car orders.
		second_fleet = next in [Job.BIG_WASH,Job.RESTORE,Job.SCRAP] and ((round_id/2)%2==1)
		if next in MOVES:
			var world = hub if hub else self
			packing_pattern = (int(world.calendar.seconds/2400)+int(book.standings().history.get(next,0)))%4
	strain.fill(0.0)
	playtime.reset()
	super.configure_work(next,view_only)
	home.enter(self)
	visit.after(self)
	roster.align(self)
	if not street():
		fair.ready_at = [0.0,0.0]

func tick(dt: float) -> void:
	if not roster.second or hub:
		step_world(dt)
	else:
		var buttons := acting.duplicate()
		roster.before_step(self)
		step_world(dt)
		roster.after_step(self,dt)
		acting = buttons
	if not hub and my==0 and street():
		var town = street()
		town.dealer.live(town.town_time(),dt)
		town.contacts.step(town,dt)
	if not braking_exit.is_empty(): finish_stop(dt)
	if not pending_pet.is_empty(): finish_pet(dt)
	if porch.key: porch.advance(self,dt)
	if life.bound and not hub and life.extended:
		life.motor.after_drive(dt)
		life.coach.after_drive(dt)
		life.haul.follow_decks()

var strain := [0.0,0.0]

func step_world(dt: float) -> void:
	for p in 2:
		if with_pet(p) and not seat[p]:
			acting[p] = false
		var j := 1-p
		if not pulling[j] or not roster.controls(self,p) or seat[p] or playtime.protects(p):
			strain[p] = 0.0
			continue
		var gap: Vector3 = players[j].position-players[p].position
		gap.y = 0
		var effort := Vector2(gap.x,gap.z).normalized().dot(motion[j]-motion[p])
		strain[p] = maxf(0,strain[p]+dt*(clampf((gap.length()-1.16)*1.5,-0.55,1.0)+effort))
		if strain[p]>0.64 and gap.length()<3.3 and in_reach(players[p].position,players[j].position):
			stumble(p)
			hit[p] = 1.69
			impulses[p] = gap.normalized()*3.6+Vector3.UP*1.27
			strain[p] = 0.0
	playtime.before(self,dt)
	(hub.life if hub else life).team.before(self,dt)
	if parked_town:
		parked_town.tick_roads(dt)
		var held_buttons := acting.duplicate()
		for pn in 2:
			if on_road(pn) and not (seat[pn] and not parked_town.vehicle(pn)):
				acting[pn] = false
		super.tick(dt)
		acting = held_buttons
		parked_town.finish_roads(dt)
	elif job==Job.HOME:
		home.tick(dt)
	else:
		super.tick(dt)
	playtime.after(self)
	if my==0 and online and not legacy_test:
		visit.advance(self,dt)

func counting_time() -> bool:
	return visit.waiting_for<0 and super.counting_time()

func pay_work(i: int) -> void:
	if finished or save_error:
		return
	var main = hub if hub else self
	var variant: bool = main.life.bound and main.life.extended and main.life.routes.index_of(job)>=0
	if variant and not main.life.routes.ready(self,i): return
	visit.waiting_for = -1
	super.pay_work(i)
	if variant and finished:
		main.life.send("state",main.life.snapshot())
	if finished and street_plot:
		var root = hub if hub else self
		var reward := Atlas.bonus(job,elapsed)
		var receipt := "%s  ·  +%d 코인"%[Atlas.grade(job,elapsed)+"  "+Atlas.TITLE[job],Atlas.payment(job,elapsed)]
		if reward>0:
			receipt += "  (빠른 완료 +%d)"%reward
		for p in 2:
			village.offer(p,receipt,true)
		if root.roster.second:
			root.shifts.save_current(root)

func walk(i: int,dt: float) -> void:
	if (hub.life if hub else life).star_seat(i): return
	if not roster.controls(self,i) or (job==Job.HOME and life.studio.busy(i)) or (hub.life if hub else life).outings.active(i) or (hub.life if hub else life).roam.active(i):
		return
	if parked_town:
		if parked_town.vehicle(i):
			hit[i] = maxf(0,hit[i]-dt)
			punch[i] = maxf(0,punch[i]-dt)
			return
		if parked_town.walk_cart(i) or parked_town.walk_override(i,dt):
			return
	if not playtime.passenger(i):
		super.walk(i,dt)

func adjust_step(i: int,step: Vector3) -> Vector3:
	var motion0: Vector3 = super.adjust_step(i,step)
	if playtime.kind[i]: return playtime.steer(self,i,motion0)
	return (hub.life if hub else life).team.steer(self,i,motion0,1./60.)

func animate(dt: float) -> void:
	visit.update(self,dt)
	if guest_view and moving_job() and not cargo_draw.moving.is_empty():
		for i in cargo_draw.moving.keys():
			var position_in_frame: Transform3D = view.cargo.get(i,loads[i].transform)
			cargo_draw.blend(i,position_in_frame,dt,grabbing.has(i) or spare_grip.has(i))
	super.animate(dt)
	if job==Job.HOME:
		home.animate()
	elif home.pending_row>=0:
		home.prepare_items()
	upholstery.update(self,dt)
	for d in dolls:
		d.rig.animate(self,d,dt)
	if not hub:
		roster.animate(self,dt)
		# In Solo F2 changes the controlled slot, never simulation authority.
		# Writing a remote draw pose onto an interpolated local body would
		# feed it back into the next fixed tick and apply interpolation twice.
		if my==1 and not solo and life.bound and life.extended:
			life.motor.after_render()
			life.roam.after_render()
			life.studio.after_render()
			life.haul.follow_decks(true)
		if street():
			street().pets.cuddle(street())
		calendar.light(self)
		ground_light.update(self)
		footprints.update(self,dt)

func init_link() -> void:
	link.problem.connect(leave_room)
	link.packet.connect(on_packet)

func open_room(is_host: bool, text: String) -> void:
	if solo: return
	if not cloud and not duo_practice and "--smoke" not in OS.get_cmdline_user_args():
		left.emit("session")
		return
	if started or (duo_practice and cloud) or (cloud and (not cloud.token or cloud.finishing)):
		return
	my = 0 if is_host else 1
	online = false
	started = true
	room_code = ""
	book = Wallet.new()
	if duo_practice:
		book.memory_only = true
		if is_host:
			book.data.cash = DUO_CASH
			book.data.rows = [[Time.get_datetime_string_from_system(false,true),0,"2인 연습 지원금",DUO_CASH,DUO_CASH]]
	shifts = Shifts.new()
	roster.reset(self)
	visit.clear(self)
	home.reset()
	village.reset()
	fair.reset()
	playtime.gentle = [false,false]
	if "--smoke" in OS.get_cmdline_user_args():
		var isolated := OS.get_environment("CH_TEST_INVITE").get_base_dir()
		if isolated.is_empty() or not isolated.is_absolute_path():
			isolated = "user://"
		book.path = isolated.path_join("test_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()])
	if cloud:
		book.writable = false
	elif is_host:
		book.load_book()
		book.calendar = calendar
	calendar.restore(book.data.get(calendar.KEY,0.0))
	round_id = 0
	var args := OS.get_cmdline_user_args()
	var practice := "--smoke" in args and not "--scenario=move20" in args
	var start := Job.VILLAGE
	var street_test := false
	for name_id in ["unload","contacts","rural","crest","bed","village","pool","drive","walk","gate","split","parallel","return"]:
		if ("--scenario="+name_id) in args:
			street_test = true
			break
	legacy_test = "--smoke" in args and not street_test
	if ("--scenario=machines" in args or "--scenario=roof" in args or "--scenario=lift" in args or "--scenario=winch" in args or "--scenario=deck" in args or "--scenario=roll" in args or "--scenario=rescue" in args) and "--smoke" in args:
		start = Job.MACHINES if "--scenario=machines" in args else Job.TEST_YARD
		practice = false
	if street_test:
		practice = false
	if ("--scenario=platform" in args or "--scenario=platform_guest" in args) and "--smoke" in args:
		start = Job.MACHINES
		practice = false
	if "--scenario=sprayer" in args and "--smoke" in args:
		start = Job.BIG_WASH
		practice = false
	if "--scenario=move20" in args or "--scenario=home" in args:
		start = Job.HOME if "--scenario=home" in args else Job.BIG_MOVE
		practice = false
	if "--scenario=ivy" in args or "--scenario=hill" in args:
		start = Job.IVY_MOVE if "--scenario=ivy" in args else Job.HILL_MOVE
		practice = false
	# Build the guest street behind the invitation screen, before frames
	# begin to queue. A cloud host waits for the actual village layout and
	# constructs it only once, immediately after opening the town.
	var prepare_street: bool = start==Job.VILLAGE and not practice and not (is_host and cloud)
	configure_work(start if prepare_street or (is_host and not practice and not cloud) else Job.MOVE,true)
	if not is_host and prepare_street: preload("res://village/paint_start.gd").prepare_return(self)
	if is_host and not cloud and job==Job.VILLAGE:
		shifts.restore_outbound(self)
	sofa.freeze = true
	save_error = false
	decorate()
	link.start(is_host,text,duo_practice)

func leave_room(reason := "") -> void:
	life.checkpoint()
	life.end()
	porch.clear()
	pending_pet.clear()
	braking_exit.clear()
	if not cloud or (cloud.town and book.writable):
		shifts.save_current(self)
		calendar.flush(self)
	if cloud:
		cloud.finish()
	calendar.restore(0.0)
	link.close()
	if duo_practice:
		outfits.reset(self)
		book = Wallet.new()
		book.memory_only = true
	else:
		outfits.stop(self)
	view.restart()
	online = false
	started = false
	my = 0
	quality = ""
	fresh_reading()
	room_code = ""
	target.clear()
	motion = [Vector2.ZERO,Vector2.ZERO]
	round_id = 0
	roster.clear(self)
	visit.clear(self)
	configure_work(0,true)
	sofa.freeze = true
	left.emit(reason)

func _exit_tree() -> void:
	link.close()

func start_play():
	porch.clear()
	pending_pet.clear()
	braking_exit.clear()
	home.begin_session()
	tool_transition.clear()
	online = true
	last_frame = Time.get_ticks_msec()
	last_move = last_frame
	last_sent = 0
	last_input_ack = 0
	last_jump = -1
	last_action = 0
	allowance = 8.
	input_delay = 0.
	cab_claim = 0.
	grip_wait = 0.
	last_direction = Vector2.ZERO
	last_buttons = 0
	for unit in [self,roster.second]:
		if unit:
			unit.view.new_session()
			unit.cargo_draw.reset()
			unit.target.clear()
			unit.input_delay = 0.
			for area in [unit.site,unit.parked_town]:
				if area is Field:
					area.exit_until.fill(0)
					if unit.my==1:
						area.snap = true
						area.display_loads.reset()
			unit.footing[0].reset()
			unit.footing[1].reset()
	syncing = false
	guest_rows = []
	expected_count = -1
	sent_count = -1
	unsent = 0
	if my == 0:
		fair.last_ticket[1] = -1
		sofa.freeze = belted or finished or job!=Job.MOVE
		physics_pause(false)
		roster.pause(false)
		if job==Job.CLEAN:
			for j in items.size():
				items[j].freeze = disposed[j] or j in held
		calendar.transmit(self)
		sync_book()
		home.transmit()
		village.transmit()
		visit.transmit(self)
		roster.transmit(self)
	outfits.start(self)
	life.start()
	joined.emit()

func on_packet(kind: String, body: PackedByteArray) -> void:
	match kind:
		"C":
			if my == 0:
				room_code = body.get_string_from_ascii()
				invitation_ready.emit()
		"+":
			if cloud:
				cloud.peer_up()
			else:
				start_play()
		"U":
			if online:
				outfits.receive(self,body)
			elif cloud:
				cloud.receive(body)
		"-":
			porch.clear()
			pending_pet.clear()
			braking_exit.clear()
			if my==0: life.disconnect_peer()
			if cloud:
				cloud.peer_down()
				if not online and my==0:
					waiting_again.emit()
					return
			if my == 1:
				leave_room("lost")
			else:
				online = false
				speed = 0
				motion = [Vector2.ZERO,Vector2.ZERO]
				sofa.freeze = true
				pulling = [false,false]
				acting = [false,false]
				sprinting = [false,false]
				votes = [-1,-1]
				physics_pause(true)
				roster.pause(true)
				shifts.save_current(self)
				for obj in items:
					obj.freeze = true
				quality = ""
				fresh_reading()
				waiting_again.emit()
		"P":
			latency_report(body)
		"M":
			if my == 0 and online and body.size() in [16,20]:
				var dir := Vector2(body.decode_float(0),body.decode_float(4))
				var buttons := body.decode_float(8)
				if dir.is_finite() and dir.length_squared()<=1.1 and buttons in [0.0,1.0,2.0,3.0]:
					var serial := body.decode_u32(12)
					if last_input_ack and (serial==last_input_ack or ((serial-last_input_ack)&0xffffffff)>=0x80000000): return
					last_input_ack = serial
					if body.size()==20:
						sample_delay(last_input_ack,body.decode_u32(16))
						if roster.second: roster.second.input_delay = input_delay
					motion[1] = dir.limit_length()
					acting[1] = bool(int(buttons)&1)
					sprinting[1] = bool(int(buttons)&2)
					last_move = Time.get_ticks_msec()
		"A":
			if my == 0 and online:
				var action := body.get_string_from_ascii()
				# Network animal actions must identify the pet and observed hand.
				if action in ["pet","liftpet"]: return
				if home.control(action): return
				var now := Time.get_ticks_msec()
				allowance = minf(8,allowance+(now-last_action)*0.018)
				last_action = now
				if allowance>=1.0:
					allowance -= 1.0
					decide(1,action)
		"F":
			if my == 1 and online and body.size()>=224:
				var ack := body.decode_u32(0)
				# A resumed room starts with an empty target. Within a room,
				# delayed frames must never reverse a job or an input receipt.
				if not target.is_empty():
					if body.decode_float(4+47*4)<round_id: return
					if view.ack_seen and ((ack-view.ack_seen)&0xffffffff)>=0x80000000: return
				if not receive_state(body.slice(4)): return
				view.confirm(ack)
				sample_delay(view.sequence,view.ack_seen)
				if roster.second:
					roster.second.input_delay = input_delay
					roster.second.view.confirm(body.decode_u32(0))
				roster.flush(self)
				reconcile_passengers()
		"B","S":
			if my==1 and online:
				roster.receive(self,kind,body)
				reconcile_passengers()
		"Y":
			if my==1 and online and street():
				street().traffic.receive(body)
		"Z":
			if my==1 and online and street():
				street().pets.receive(body)
		"T":
			if my==1 and online:
				visit.receive_packet(self,body)
		"L":
			if my == 1 and online:
				receive_book(body)
		"W":
			if my == 1 and online:
				receive_world(body)
		"V":
			if online and life.bound and life.starlight and not solo: life.cinema.slide_received(body)

func sync_book(recent_only:=0) -> void:
	if hub:
		hub.sync_book(recent_only)
		return
	decorate()
	if roster.second:
		roster.second.decorate()
	if my==0:
		shifts.refresh(self)
	if job==Job.HOME and home.space and home.space.mint!=(1 in book.data.owned):
		home.space.apply(home.layout)
	book_changed.emit()
	if online and my==0:
		if cloud and cloud.pending_money():
			return
		var count: int = book.data.rows.size()
		# Transactions are always prepended. New entries can travel while
		# the older pages are being sent, without restarting the transfer.
		if sent_count>=0 and count-sent_count in [1,2] and (not recent_only or recent_only==count-sent_count):
			send_history(-1,book.data.rows.slice(0,count-sent_count))
		else:
			unsent = count
			next_history(0,true)
		sent_count = count

func send_history(start: int,entries: Array):
	link.send("L",JSON.stringify({"cash":book.data.cash,"owned":book.data.owned,
		"rows":entries,"start":start,"last":unsent==0,"count":book.data.rows.size()}).to_utf8_buffer())

func next_history(now: int,first:=false):
	if not first and (unsent<=0 or now<next_page_ms or not online or my!=0):
		return
	# Only publish continuous, committed history. A new provisional row
	# would otherwise shift the offset and leak an unconfirmed balance.
	if not first and (link.output.size()>link.MAX_SIZE or sent_count!=book.data.rows.size() or (cloud and cloud.pending_money())):
		return
	var offset: int = book.data.rows.size()-unsent
	var entries: Array = book.data.rows.slice(offset,offset+128)
	unsent -= entries.size()
	send_history(offset,entries)
	next_page_ms = (Time.get_ticks_msec() if first else now)+45

func reconcile_passengers():
	# World snapshots and deck-relative W frames arrive independently.
	# Restore the local contact before the next input, including the
	# physics ticks that run before rendering a frame after reconnect.
	if hub or not life.bound or not life.starlight: return
	if life.barge.feed.relative or life.barge.pilot>=0: life.barge.after_render()
	if life.carriage.feed.relative or life.carriage.seats!=[-1,-1]: life.carriage.after_render()

func receive_book(payload: PackedByteArray) -> void:
	var d = JSON.parse_string(payload.get_string_from_utf8())
	if not d is Dictionary or not d.has_all(["cash","owned","rows","start","last","count"]):
		return
	if not d.rows is Array or d.rows.size()>128 or not d.owned is Array or d.owned.size()>Wallet.ITEMS.size():
		return
	if not d.cash is float or d.cash<0 or not is_finite(d.cash) or d.cash!=int(d.cash) or not d.last is bool:
		return
	if not d.count is float or not d.start is float or d.start!=int(d.start) or d.count!=int(d.count) or d.count<0:
		return
	var recent: bool = d.start==-1
	var first: bool = d.start==0
	if first and expected_count>=0 and d.count<expected_count: return
	if recent:
		if d.rows.size() not in [1,2] or expected_count<0 or d.count!=expected_count+d.rows.size():
			return
	elif not first and (not syncing or d.start!=guest_rows.size() or d.count!=expected_count):
		return
	var received: int = (0 if first else guest_rows.size())+d.rows.size()
	if received>d.count or d.last!=(received==d.count):
		return
	# Newest first. Validate the running total across page boundaries
	# before exposing any of a new page to gameplay or updating the UI.
	var expected := int(d.cash)
	if not first and not recent and not guest_rows.is_empty():
		expected = int(guest_rows.back()[4])-int(guest_rows.back()[3])
	for r in d.rows:
		if not r is Array or r.size()!=5 or not r[0] is String or not r[2] is String:
			return
		if not r[1] is float or r[1] not in [0.0,1.0] or not r[3] is float or not r[4] is float:
			return
		if not is_finite(r[3]) or not is_finite(r[4]) or r[3]!=int(r[3]) or r[4]!=int(r[4]) or r[4]<0: return
		if r[4]!=expected: return
		Wallet.whole_row(r)
		expected -= r[3]
		if expected<0: return
	if d.rows.is_empty() and (not first or d.count!=0): return
	if not first and not recent and d.cash!=book.data.cash: return
	if recent and expected!=book.data.cash: return
	for i in d.owned.size():
		if not d.owned[i] is float or d.owned[i]<0 or d.owned[i]>=Wallet.ITEMS.size() or d.owned[i]!=int(d.owned[i]):
			return
		d.owned[i] = int(d.owned[i])
	expected_count = int(d.count)
	syncing = not d.last
	if first:
		guest_rows = d.rows
	elif recent:
		guest_rows = d.rows+guest_rows
	else:
		guest_rows.append_array(d.rows)
	if first or recent:
		# The partner receives town features on W, independently of receipt pages.
		var town_state = book.data.get("life")
		book.data = {"cash":int(d.cash),"owned":d.owned,"rows":guest_rows}
		if town_state is Dictionary: book.data.life = town_state
		decorate()
		if roster.second:
			roster.second.decorate()
		if job==Job.HOME and home.space and home.space.mint!=(1 in book.data.owned):
			home.space.apply(home.layout)
	if first or recent or d.last:
		book_changed.emit()

func receive_world(body: PackedByteArray) -> void:
	if body.size()<=110000:
		var compressed := body.size()>=8 and body.decode_u32(0)==life.HEADER
		if compressed:
			if my!=1 or solo or not online: return
			body = life.expand_state(body)
			if body.is_empty(): return
		var d = JSON.parse_string(body.get_string_from_utf8())
		if compressed and (not d is Dictionary or d.get("type")!="life" or d.get("k")!="state"): return
		if d is Dictionary and d.get("type")=="life":
			life.receive(d)
			return
		if d is Dictionary and d.get("type")=="exit":
			if my!=1 or not online: return
			var room = current(1)
			if not room.seat[1] or d.get("round")!=room.round_id: return
			var rig = room.mounted_body(1)
			if not rig is Field.Rig or d.get("vehicle")!=rig.machine_id or d.get("kind")!=rig.kind: return
			var reason = d.get("reason")
			if reason is float and is_finite(reason) and reason==int(reason) and reason>0 and reason<=Field.Exit.BUSY:
				rig.site.feedback(1,rig,int(reason))
			return
		if d is Dictionary and d.get("type")=="contacts":
			if my==1 and street():
				street().contacts.receive(street(),d)
			return
		if d is Dictionary and d.get("type")=="pump":
			var town = current(my).street()
			if town and d.get("x") is float and d.get("z") is float and absf(d.x)<MountainRoad.EXTENT.x and absf(d.z)<MountainRoad.EXTENT.y:
				town.goal = Vector3(d.x,0,d.z)
			return
		if d is Dictionary and d.get("type")=="calendar":
			if my==1:
				calendar.receive(d)
			return
		if d is Dictionary and d.get("type")=="shifts":
			shifts.receive(d)
			return
		if d is Dictionary and d.get("type")=="street":
			visit.receive(self,d)
			return
		if d is Dictionary and d.get("type")=="fair":
			fair.receive(d)
			return
		if d is Dictionary and d.get("type") in ["town","tile","v_note","vehicle_colors"]:
			village.receive(self,d)
			return
		if body.size()<=40000: home.read_packet(d)

func request(key: String) -> void:
	if not online:
		return
	if solo:
		var active := my
		my = 0
		decide(active,key)
		if key.begins_with("vote") and votes[active]>=0:
			decide(1-active,key)
		my = active
	elif my == 0:
		decide(0,key)
	else:
		link.send("A",intent(key).to_ascii_buffer())

# Bind toggles to what the guest actually saw. Retried pickup and boarding
# requests must never release cargo or eject an already seated player.
func intent(key: String) -> String:
	if key in ["pet","liftpet"]:
		return street().pets.intent(street(),key) if not hub and street() else "paw/none"
	# Reliable jump commands and motion reports use different channels.
	# Include the takeoff direction so a scramble is evaluated against the
	# same edge even if the first movement report is late or missing.
	if key=="jump":
		var active = current(1)
		if not active.seat[1]:
			var axes: Vector2 = motion[1].limit_length()
			return "hop/%d/%d/%d/%d/%d/%d"%[active.job,active.round_id,int(active.on_road(1)),view.sequence,roundi(axes.x*1000),roundi(axes.y*1000)]
	if key not in ["grab","offhand","ride","strap","pull","punch","recover"]: return key
	var unit = current(1)
	# Duplicate Q on high latency must not switch the forklift back into
	# drive. Bind the request to this machine and the mode actually seen.
	if unit.seat[1] and key!="offhand":
		var rig = unit.street_vehicle(1)
		if not rig and unit.site is Field: rig = unit.site.vehicle(1)
		if rig:
			var bits := int(rig.operating)+2*int(rig.open)+4*int(rig.attached)+8*int(rig.blade_down)+16*int(rig.magnetic)+32*int(rig.brake)
			if key=="ride": bits = 0
			# A delayed G that meant "unhook" must not smash a window, and
			# a delayed R must not move the unhooked car. Include both ends
			# for a cable or a rigid attachment. No position/angle quantisation
			# here: normal motion must never invalidate a lever input.
			var state = rig.dynamics
			bits |= (state.mode<<6)|((state.owner_id+1)<<9)
			if key!="ride":
				bits |= ((state.load_id+1)<<14)|((state.tow_id+1)<<19)|((state.tow_owner+1)<<24)|((rig.snare+1)<<29)
			# If the host exits first, the seated guest immediately becomes
			# pilot. Their pending exit still targets this exact vehicle.
			# Never let a repeated exit match a boarding request on foot.
			var role: int = -2 if key=="ride" else rig.pilot
			return "intent/%s/%d/%d/%d/%d/%d/%d/%d"%[key,unit.job,unit.round_id,int(unit.on_road(1)),rig.machine_id,rig.kind,role,bits]
	# The van wash uses Q on foot. Bind it to the tool the guest saw,
	# including the specific van, even after the local swap timer expires.
	if key=="strap" and unit.job==Job.BIG_WASH and not unit.seat[1] and not unit.on_road(1):
		return "intent/strap/%d/%d/nozzle/%d/%d"%[unit.job,unit.round_id,unit.fleet_index,unit.nozzle[1]]
	if key in ["strap","pull","punch","recover"]: return key
	if key in ["grab","ride"] and (not unit.moving_job() or unit.on_road(1)):
		# A duplicate grab from a guest must not immediately drop a parcel.
		# Bind only that worker's observed grips. A partner doing unrelated
		# work in the same tick should never cancel a valid action.
		var site_hand: int = unit.site.hand[1] if unit.site else -1
		var street_hand: int = unit.parked_town.hand[1] if unit.parked_town else -1
		var elevated: int = int(unit.site.high[1]) if unit.site is Field and site_hand>=0 else 0
		if unit.parked_town and street_hand>=0: elevated = int(unit.parked_town.high[1])
		if unit.job==Job.WASH: elevated = int(unit.foam_mode[1])
		return "intent/%s/%d/%d/%d/%d/%d/%d/%d/%d/%d"%[key,unit.job,unit.round_id,int(unit.on_road(1)),int(unit.seat[1]),site_hand,street_hand,unit.held[1],unit.carried[1],elevated]
	if key=="offhand" and (not unit.moving_job() or unit.on_road(1)): return key
	return "intent/%s/%d/%d/%d/%d/%d/%d/%d"%[key,unit.job,unit.round_id,int(unit.on_road(1)),int(unit.seat[1]),unit.grabbing[1],unit.spare_grip[1],int(unit.raised[1])]

func vote(i: int, choice: int) -> void:
	if choice>=0 and not Atlas.available(choice%100,life.edition): return
	if not hub and online and not legacy_test and choice in [Job.VILLAGE,roster.CLOSE_B] and street():
		var room = roster.second if choice==roster.CLOSE_B else self
		if not room or not room.street() or room.street().ticket<0 or (votes[1-i]>=0 and votes[1-i]!=choice):
			return
		votes[i] = -1 if votes[i]==choice else choice
		if votes==[choice,choice]:
			votes = [-1,-1]
			roster.close_job(room)
		return
	if choice>=Shifts.RESUME:
		var id := choice-Shifts.RESUME
		if id==job or not shifts.cards.has(id):
			return
	elif choice<0 or choice>=Wallet.JOBS.size() or (choice==Job.HOME and job==Job.HOME):
		return
	if online and not legacy_test and votes[i]!=choice:
		# A travelling companion may reply to an invitation from anywhere.
		# Only a player standing by the right resident can create one.
		if choice==Job.VILLAGE:
			if job==Job.VILLAGE and site.ticket<0:
				return
			if votes[1-i]>=0 and votes[1-i]!=choice:
				return
		elif street() and (roster.count(self)>=2 or (choice==Job.HOME and roster.busy(self)) or roster.find_job(self,choice%100)):
			village.offer(i,"진행 중인 의뢰를 확인해 주세요")
			return
		elif not street():
			return
		elif votes[1-i]>=0:
			if votes[1-i]!=choice:
				return
		else:
			var requested := choice%Shifts.RESUME
			var resident := Residents.resident(requested)
			if resident<0 or not in_village(i) or street().nearby_resident(i)!=resident:
				return
	votes[i] = -1 if votes[i]==choice else choice
	if votes[0]>=0 and votes[0]==votes[1]:
		if online and not legacy_test and street() and Visit.R.LOTS.has(choice%Shifts.RESUME):
			votes = [-1,-1]
			roster.take(self,1-i,choice)
			return
		shifts.agree(self,choice)

func cockpit(i: int):
	if hit[i]>0.22 or (not seat[i] and (not playtime.free_hands(self,i) or playtime.kind[i])):
		return null
	var street_car = street_vehicle(i)
	if street_car:
		return street_car.controls_cab if street_car.controls_cab.motorized else null
	if field_job():
		if not site:
			return null
		var r = site.vehicle(i) if seat[i] else site.nearest_rig(i)
		return r.controls_cab if r and r.controls_cab.motorized else null
	if not moving_job() and job not in [Job.HOME,Job.MOVE,Job.BIG_WASH,Job.RESTORE]:
		return null
	if job==Job.RESTORE and not garage.finished_paint():
		return null
	if seat[i]:
		return controls_cab
	if not near_truck(i):
		return null
	var line := Space.ray(self,players[i].position+Vector3.UP,truck.position+Vector3.UP,1)
	if not get_world_3d().direct_space_state.intersect_ray(line).is_empty():
		return null
	return controls_cab

func dashboard_action(i: int,key: String):
	if key.length()>42:
		return
	var parts := key.split("/")
	if parts.size()!=5 or parts[1]!=str(round_id) or parts[3]!=str(int(seat[i])):
		return
	var car = cockpit(i)
	if car and parts[2]==str(car.id()):
		car.command(self,i,parts[4])

func drive_speed(previous: float, control: Vector2, dt: float, inertia: float, fast:=false) -> float:
	var factor := 1.
	if parked_town and absf(previous)>4.:
		var clock = hub.calendar if hub else calendar
		factor = clock.grip(driver)
	return super.drive_speed(previous,control,dt*factor,inertia,fast)

# Ordered guest commands can arrive together before the guest has seen
# Q take effect. Accept one follow-up on exactly the same newly deployed
# tool. Closing a tool must never turn a delayed G into a broken window.
# Reliable exit and neutral motion can arrive in either order. When
# coasting to a stop, allow the last few ticks of braking to finish. No
# new movement packet means no exit, even if the connection timeout zeros
# the stick. Keep the original instance and ride intent through the wait.
var braking_exit := {}

func wait_for_stop(key: String) -> bool:
	if not online or my!=0 or hub or solo: return false
	var unit = current(1)
	if not unit.seat[1] or not unit.street(): return false
	var r = unit.street().vehicle(1)
	if not r or not r.can_forecast() or r.dynamics.kick.length()>.9: return false
	if absf(r.speed)<=.66 or absf(r.speed)>3.35: return false
	braking_exit = {"id":r.get_instance_id(),"tag":key,"seen":last_input_ack,"age":0.,"released":false}
	return true

func finish_stop(dt: float):
	var unit = current(1)
	var r = unit.street().vehicle(1) if online and unit.seat[1] and unit.street() else null
	if not r or r.get_instance_id()!=braking_exit.id or not r.can_forecast() or r.dynamics.kick.length()>.9 or intent("ride")!=braking_exit.tag:
		braking_exit.clear()
		return
	braking_exit.age += dt
	var idle: bool = motion[1].length_squared()<.0016
	if idle and last_input_ack!=braking_exit.seen:
		braking_exit.released = true
	if braking_exit.age>.52 or (braking_exit.age>.15 and not braking_exit.released) or (braking_exit.released and not idle):
		braking_exit.clear()
		if absf(r.speed)>.66: r.site.feedback(1,r,Field.Exit.MOVING)
	elif braking_exit.released and absf(r.speed)<=.66:
		braking_exit.clear()
		apply_action(1,"ride")

var tool_transition := {}

func matches_transition(key: String,action: String,expected: String) -> bool:
	if tool_transition.is_empty() or action not in ["grab","punch"]: return false
	if Time.get_ticks_msec()>tool_transition.expires: return false
	var unit = current(1)
	if not unit.seat[1] or unit.mounted_body(1).get_instance_id()!=tool_transition.id: return false
	if action=="punch" and unit.mounted_body(1).kind not in [Field.Rig.DIGGER,Field.Rig.CRANE,Field.Rig.TOW,Field.Rig.LOGGER,Field.Rig.AUGER,Field.Rig.REFUSE]: return false
	var prefix := "intent/"+action+"/"
	return key==tool_transition.before.replace("intent/strap/",prefix) and expected==tool_transition.after.replace("intent/strap/",prefix)

func guest_jump(key: String):
	if key.length()>68: return
	var data := key.split("/")
	if data.size()!=7: return
	for k in range(1,7):
		if data[k].length()>10 or not data[k].is_valid_int(): return
	var unit = current(1)
	if unit.seat[1] or int(data[1])!=unit.job or int(data[2])!=unit.round_id or int(data[3])!=int(unit.on_road(1)): return
	var serial := int(data[4])
	if serial<0 or serial>0xffffffff: return
	if last_jump>=0 and (serial==last_jump or ((serial-last_jump)&0xffffffff)>=0x80000000): return
	var dir := Vector2(int(data[5]),int(data[6]))*.001
	if dir.length_squared()>1.003: return
	last_jump = serial
	var prior: Vector2 = motion[1]
	var local: Vector2 = unit.motion[1]
	motion[1] = dir.limit_length()
	unit.motion[1] = motion[1]
	apply_action(1,"jump")
	# Do not replace a newer release or reverse input with a delayed jump.
	if last_input_ack and ((serial-last_input_ack)&0xffffffff)>=0x80000000:
		motion[1] = prior
		unit.motion[1] = local
	else:
		last_move = Time.get_ticks_msec()

# The contact can cross the input packet by a few physics ticks. Retain
# only the same guest gesture for at most half a second, never across rooms.
var porch := preload("res://net/porch.gd").new()
var pending_pet := {}

func finish_pet(dt: float):
	var town = street()
	if not town or not online or my!=0 or hub or solo or life.outings.active(1) or town.get_instance_id()!=pending_pet.town:
		pending_pet.clear()
		return
	pending_pet.left -= dt
	if pending_pet.left<-.00001:
		pending_pet.clear()
		village.offer(1,"조금 멀어졌어요. 가까이서 다시 시도해 보세요")
		return
	if town.pets.resolve(town,pending_pet.key,pending_pet.left>.00001):
		pending_pet.clear()

func decide(i: int,key: String) -> void:
	if porch.wait(self,i,key): return
	if i==1 and not pending_pet.is_empty():
		if pending_pet.key==key: return
		pending_pet.clear()
	if key.begins_with("life/"):
		life.command(i,key)
		return
	if life.haul.busy(i) and (key in ["ride","liftpet","grab","offhand","pull","punch","strap"] or key.get_slice("/",1) in ["ride","grab","pull","offhand","strap","punch"]): return
	if job==Job.HOME and (life.studio.busy(i) or (seat[i] and life.studio.gear.lock>=0)): return
	if life.roam.active(i) or life.outings.active(i): return
	if (life.outings.active(1-i) or life.roam.active(1-i) or life.studio.busy(1-i)) and (key in ["punch","pull"] or key.get_slice("/",1) in ["pull","punch"]):
		if current(i)==current(1-i) and current(i).players[i].position.distance_to(current(i).players[1-i].position)<3.: return
	if i==1 and not braking_exit.is_empty():
		if key==braking_exit.tag: return
		braking_exit.clear()
	if key.begins_with("paw/"):
		if i==1 and not hub and street():
			pending_pet = {"town":street().get_instance_id(),"key":key,"left":clampf(input_delay*.75,.08,.50)}
			finish_pet(0.)
		return
	if i==1 and key.begins_with("hop/"):
		guest_jump(key)
		return
	if key.begins_with("intent/"):
		var action := key.get_slice("/",1)
		if i!=1 or action not in ["ride","grab","offhand","strap","pull","punch","recover"]: return
		var expected := intent(action)
		if key!=expected and not matches_transition(key,action,expected): return
		tool_transition.clear()
		if action=="ride" and wait_for_stop(key): return
		if action=="strap":
			var unit = current(i)
			var r = unit.mounted_body(i)
			var deploying: bool = r is Field.Rig and r.pilot==i and not r.operating
			apply_action(i,action)
			if deploying and is_instance_valid(r) and r.operating and r.pilot==i:
				tool_transition = {"before":key,"after":intent(action),"id":r.get_instance_id(),"expires":Time.get_ticks_msec()+900}
			return
		key = action
		# Explicitly observed grips may be released immediately.
		if action=="grab": current(i).grip_wait = 0.
	elif i==1:
		tool_transition.clear()
	if key=="punch" and life.bound:
		var u = current(i)
		var before: float = u.punch[i]
		apply_action(i,key)
		if is_instance_valid(u) and u.punch[i]>before: life.diary.add(life.diary.PUNCH)
		return
	apply_action(i,key)

func apply_action(i: int,key: String) -> void:
	if key=="offhand":
		var room = current(i)
		if room.moving_job() and not room.on_road(i) and not room.seat[i] and not with_pet(i) and not room.playtime.kind[i] and not room.finished:
			room.act(i,key)
		return
	if not hub and street() and key in ["pet","liftpet"]:
		street().pets.interact(street(),i,key)
		return
	if with_pet(i) and not current(i).seat[i] and (key in ["grab","punch","pull","strap"] or key.begins_with("pose/")):
		return
	if not hub and roster.command(self,i,key):
		return
	if key=="decline":
		votes = [-1,-1]
	elif key.begins_with("dash/"):
		dashboard_action(i,key)
	elif key.begins_with("pose/"):
		var which := key.trim_prefix("pose/")
		if which.is_valid_int() and which.length()<3:
			playtime.do_action(self,i,int(which))
	elif key=="gentle":
		playtime.gentle[i] = not playtime.gentle[i]
		if playtime.gentle[i]:
			pulling = [false,false]
			var hands = (hub.life if hub else life).team
			if hands.enabled: hands.escape(self,i)
	elif key.begins_with("play/"):
		fair.command(self,i,key)
	elif key.begins_with("garage/"):
		if street() and on_road(i):
			street().order(i,key)
	elif key.begins_with("town/"):
		village.command(i,key)
	elif key.begins_with("vote"):
		var name_id := key.trim_prefix("vote")
		if name_id.length()<=3 and name_id.is_valid_int():
			vote(i,int(name_id))
	elif key in ["grab","punch","pull","ride","jump","strap","recover"] and playtime.interrupt(self,i,key):
		return
	elif job==Job.HOME and home.consume(i,key):
		return
	elif key in ["buy0","buy1","buy2"]:
		var id := int(key.right(1))
		if book.record(i,id):
			sync_book()
		elif not book.writable or (id not in book.data.owned and book.data.cash >= Wallet.COST[id]):
			save_error = true
	elif key in ["grab","punch","pull","ride","jump","reset","strap","recover"]:
		act(i,key)

# The wire format is numerical only. Never deserialize a remote object or resource.
# The gesture word uses 18 integer bits. A float32 carries another six
# exact fractional bits in this range. Old peers still read the integer.
# Zero means free movement. Other values identify a floor on the displayed
# rig, including the secondary yard. Never turn this contact into a seat.
func worker_state(id: int) -> float:
	var pose: int = playtime.packing(id,pulling[id])
	if seat[id]: return pose
	var r = footing[id].support_vehicle()
	if not r or r.machine_id<0 or r.machine_id>=31: return pose
	var tag: int = (r.machine_id+1)|(32 if r.site==parked_town else 0)
	return float(pose)+tag/64.

func encode_state() -> PackedByteArray:
	var fields := PackedFloat32Array()
	for n in [players[0],players[1],truck,sofa]:
		var v: Vector3 = n.position
		var q: Quaternion = n.quaternion
		fields.append_array([v.x,v.y,v.z,q.x,q.y,q.z,q.w])
	fields.append_array([carried[0],carried[1],int(seat[0]),int(seat[1]),driver,
		int(belted),int(finished),speed,motion[0].x,motion[0].y,hit[0],hit[1],
		punch[0],punch[1],worker_state(0),worker_state(1),int(save_error)|(0 if legacy_batch else SHORT_BATCH)|(int(second_fleet)<<18)|(LIGHT_ORDER if light_order else 0)|((packing_pattern&3)<<20 if moving_job() else 0)|(Visit.STREET_BIT if street_plot else 0)|(controls_cab.reserve()<<1)|((controls_cab.bits()>>14)<<11),
		float(int(parked)|(cab_damage<<1)|((controls_cab.bits()&16383)<<5))+controls_cab.dent*.125])
	fields.append_array([job,round_id,votes[0],votes[1],int(acting[0]),int(acting[1]),work_done,horn,elapsed])
	if site:
		site.pack(fields)
	elif job==Job.WASH:
		fields.append_array([int(foam_mode[0]),int(foam_mode[1]),aiming[0],aiming[1]])
		for mark in spots:
			fields.append(mark.value)
	elif job==Job.CLEAN:
		fields.append_array([held[0],held[1]])
		for j in items.size():
			var p := items[j].position
			var q := items[j].quaternion
			fields.append_array([int(disposed[j]),p.x,p.y,p.z,q.x,q.y,q.z,q.w])
	elif moving_job():
		var offsets: int = (handle_shift[0]&3)<<15 | (handle_shift[1]&3)<<17
		fields.append_array([grabbing[0],grabbing[1],grip_side[0],grip_side[1],int(straps_on) | (int(raised[0])<<1) | (int(raised[1])<<2) | ((spare_grip[0]+1)<<3) | ((spare_grip[1]+1)<<8) | (int(left_only[0])<<13) | (int(left_only[1])<<14) | offsets,truck_risk,truck_rock,route.shattered])
		for i in loads.size():
			var p := loads[i].position
			var q := loads[i].quaternion
			fields.append_array([bay[i],p.x,p.y,p.z,q.x,q.y,q.z,q.w])
		if job==Job.IVY_MOVE:
			route.screens.pack(fields)
		joinery.append(fields)
	elif job==Job.BIG_WASH:
		fields.append_array([fleet_index,nozzle[0],nozzle[1],aiming[0],aiming[1],water_level[0],water_level[1]])
		for mark in spots:
			fields.append(mark.value)
	elif job==Job.BIG_CLEAN:
		fields.append_array([held[0],held[1],int(mopping[0]),int(mopping[1]),route.shattered])
		var packed := fields.to_byte_array()
		packed.append_array(pack_sweep())
		return packed
	elif job==Job.HOME:
		fields.append_array([home.seated[0],home.seated[1],home.seat_side[0],home.seat_side[1]])
	return fields.to_byte_array()

func receive_state(payload: PackedByteArray) -> bool:
	if payload.size()<55*4 or payload.size()%4 != 0:
		return false
	var sweep := payload.size()==240+SWEEP_SIZE and payload.decode_float(46*4)==Job.BIG_CLEAN
	var f := payload.slice(0,240).to_float32_array() if sweep else payload.to_float32_array()
	# Word 44 is an exact integer. Bits 20 and 21 select a repeat
	# move's layout. Applying the world-coordinate cap to this word
	# dropped every frame of three out of four packing patterns.
	for i in f.size():
		var value := f[i]
		if not is_finite(value): return false
		if i==44:
			if value<0. or value!=floorf(value) or value>4194303.: return false
		elif absf(value)>1000000:
			return false
	var new_job := int(f[46])
	if f[44]>=1048576. and new_job not in MOVES: return false
	var expected := [55,59+spots.size(),57+8*items.size(),63+8*Catalog.DATA.size(),62+spots.size(),60 if sweep else -1,59,55+Garage.WIRE_SIZE,55+Garage.WIRE_SIZE,55+Inn.WIRE_SIZE,63+8*Catalog.DATA.size()+Route.Screens.COUNT,63+8*Catalog.DATA.size()]
	if new_job<0 or new_job>=Wallet.JOBS.size():
		return false
	var size_needed: int = 55+Field.WIRE_SIZE if new_job>=Atlas.FIRST else expected[new_job]
	var with_parts := new_job in MOVES and f.size()==size_needed+3
	if with_parts:
		for offset in 3:
			var part0: float = f[size_needed+offset]
			if part0!=int(part0) or part0<0 or part0>(65535 if offset==2 else 1023): return false
	elif f.size()!=size_needed:
		return false
	# Preflight before changing the room, task or a single actor. In
	# particular, never accept half of a damaged resume or acknowledge it.
	if f[46]!=new_job or int(f[47])!=f[47] or f[47]<0.: return false
	if f[32] not in [-1.,0.,1.] or f[54]<0.: return false
	for k in [30,31,33,34,50,51]:
		if f[k]!=0. and f[k]!=1.: return false
	if new_job==Job.HOME:
		for p in 2:
			if not home.Layout.number(f[55+p],-1,home.Layout.CAPACITY) or f[55+p]==0. or f[57+p] not in [-1.,0.,1.]: return false
			if f[55+p]>0. and f[30+p]!=0.: return false
		if f[55]>0. and f[55]==f[56] and f[57]==f[58]: return false
	var poses := []
	for k in range(0,28,7):
		var q := Quaternion(f[k+3],f[k+4],f[k+5],f[k+6])
		if not is_equal_approx(q.length_squared(),1.0):
			return false
		poses.append(Transform3D(Basis(q.normalized()),Vector3(f[k],f[k+1],f[k+2])))
	if new_job==Job.CLEAN or new_job in MOVES:
		var offset := 57 if new_job==Job.CLEAN else 63
		var count := items.size() if new_job==Job.CLEAN else Catalog.DATA.size()
		for j in count:
			var i := offset+j*8+4
			if not is_equal_approx(Quaternion(f[i],f[i+1],f[i+2],f[i+3]).length_squared(),1.): return false
	var continued_at := Vector3.INF
	var incoming_street := bool(int(f[44])&Visit.STREET_BIT)
	var next_light := bool(int(f[44])&LIGHT_ORDER)
	var next_pattern := (int(f[44])>>20)&3
	var repacked := new_job in MOVES and packing_pattern!=next_pattern
	if new_job!=job or int(f[47])!=round_id or light_order!=next_light or repacked or (my==1 and incoming_street!=street_plot):
		var entry: bool = job==Job.VILLAGE and incoming_street
		var exit: bool = street_plot and new_job==Job.VILLAGE
		# Only carry the local view through a continuous, walking handoff.
		# New connections, changing seats, real teleports and hits must snap.
		var old_street = street()
		if my==1 and old_street and (entry or exit) and not target.is_empty() and not seat[1] and not bool(f[31]) and hit[1]<=0. and f[39]<=0. and not view.driving:
			continued_at = players[1].position+old_street.datum
		# A new guest joining indoors has never built this street. Prepare
		# it under the initial connection panel, before the first home view.
		# The next transition can then use the same parked world as 1P.
		if new_job==Job.HOME and job==Job.MOVE and my==1 and started and not hub and not legacy_test and target.is_empty():
			configure_work(Job.VILLAGE,true)
			preload("res://village/paint_start.gd").prepare_return(self)
		# The first accepted snapshot can already be indoors. Give the
		# guest's prebuilt street its venues before Visit parks it. Waiting
		# for the next life.tick would mount them on the first walk out.
		if my==1 and new_job==Job.HOME and job==Job.VILLAGE and target.is_empty() and not hub and life.bound and not life.stage_id:
			life.mount()
			if site: site.traffic.prepare_return(site)
		round_id = int(f[47])
		legacy_batch = not bool(int(f[44])&SHORT_BATCH)
		light_order = next_light
		if new_job in MOVES: packing_pattern = next_pattern
		second_fleet = bool(int(f[44])&(1<<18))
		visit.incoming = incoming_street
		configure_work(new_job,true)
		if continued_at.is_finite():
			var delta: Vector3 = continued_at-visit.centre-poses[1].origin
			if old_street!=street() or absf(delta.y)>.24 or delta.length()>view.MAX_LEAD+.3:
				continued_at = Vector3.INF
			else:
				continued_at -= visit.centre
		target.clear()
	votes = [int(f[48]),int(f[49])]
	acting[0] = bool(f[50])
	work_done = int(f[52])
	horn = f[53]
	elapsed = f[54]
	# Decode standing contacts before load and spring reconstruction.
	# The previous frame may have had the character in a vehicle seat.
	for i in 2:
		footing[i].display_tag = roundi((f[42+i]-int(f[42+i]))*64.) if not bool(f[30+i]) else 0
		footing[i].display_position = poses[i].origin
	if site:
		site.unpack(f)
	elif new_job==Job.WASH:
		foam_mode = [bool(f[55]),bool(f[56])]
		aiming = [clampi(int(f[57]),-1,spots.size()-1),clampi(int(f[58]),-1,spots.size()-1)]
		for j in spots.size():
			spots[j].value = clampf(f[59+j],0,2)
	elif new_job==Job.CLEAN:
		held = [clampi(int(f[55]),-1,items.size()-1),clampi(int(f[56]),-1,items.size()-1)]
		for j in items.size():
			var m := 57+j*8
			disposed[j] = bool(f[m])
			items[j].position = Vector3(f[m+1],f[m+2],f[m+3])
			var rot := Quaternion(f[m+4],f[m+5],f[m+6],f[m+7])
			if is_equal_approx(rot.length_squared(),1.0):
				items[j].quaternion = rot.normalized()
	elif new_job in MOVES:
		grabbing = [clampi(int(f[55]),-1,19),clampi(int(f[56]),-1,19)]
		grip_side = [clampi(int(f[57]),-1,1),clampi(int(f[58]),-1,1)]
		straps_on = bool(int(f[59])&1)
		raised = [bool(int(f[59])&2),bool(int(f[59])&4)]
		for p in 2:
			if grabbing[p]>=0 and not move_required(grabbing[p]): grabbing[p] = -1
			var id := ((int(f[59])>>(3+p*5))&31)-1
			spare_grip[p] = id if id>=0 and id<loads.size() and move_required(id) and grabbing[p]>=0 and not grabbing.has(id) and not Catalog.heavy(id) and (p==0 or spare_grip[0]!=id) else -1
			left_only[p] = grabbing[p]>=0 and spare_grip[p]<0 and bool(int(f[59])&(1<<(13+p)))
			var shift := (int(f[59])>>(15+p*2))&3
			handle_shift[p] = (shift if shift<=1 else -1) if grabbing[p]>=0 else 0
		truck_risk = f[60]
		truck_rock = f[61]
		var replay: bool = guest_view and not target.is_empty()
		if not replay: cargo_draw.reset()
		var inverse: Transform3D = poses[2].affine_inverse()
		var opening := int(f[size_needed+2]) if with_parts else 0
		joinery.restore(self,int(f[size_needed])|(int(f[size_needed+1])<<10) if with_parts else 0,opening&1023,opening>>10)
		if route.shattered!=int(f[62]):
			route.set_glass(int(f[62]),not target.is_empty())
		for i in loads.size():
			var t := 63+i*8
			var old_slot := int(bay[i])
			if not move_required(i):
				bay[i] = OMITTED
				continue
			bay[i] = clampi(int(f[t]),-2,3)
			var location := Vector3(f[t+1],f[t+2],f[t+3])
			var rotation_q := Quaternion(f[t+4],f[t+5],f[t+6],f[t+7])
			if is_equal_approx(rotation_q.length_squared(),1.0):
				var goal := Transform3D(Basis(rotation_q.normalized()),location)
				if replay:
					# On the truck, smooth only slip. Otherwise every acceleration
					# would make secured furniture lag behind the rendered bed.
					if bay[i]>=0 and bay[i]==old_slot and not straps_on and view.cargo.has(i):
						cargo_draw.target_changed(i,view.cargo[i],inverse*goal,true)
					elif bay[i]==FREE and old_slot!=DONE:
						var before := load_pose(i)
						if old_slot>=0: cargo_draw.stop(i)
						cargo_draw.target_changed(i,before,goal,false)
					else:
						cargo_draw.stop(i)
				if loads[i].transform!=goal: loads[i].transform = goal
		if new_job==Job.IVY_MOVE:
			route.screens.unpack(f,63+8*Catalog.DATA.size())
	elif new_job==Job.BIG_WASH:
		var next_vehicle := clampi(int(f[55]),0,FLEET.size()-1)
		if fleet_index!=next_vehicle:
			fleet_index = next_vehicle
			target.clear()
			decorate()
		for p in 2:
			nozzle[p] = clampi(int(f[56+p]),0,2)
			foam_mode[p] = nozzle[p]==0
			aiming[p] = clampi(int(f[58+p]),-1,spots.size()-1)
			water_level[p] = clampf(f[60+p],0,1)
		for i in spots.size():
			spots[i].value = clampf(f[62+i],0,3)
	elif new_job==Job.BIG_CLEAN:
		for p in 2:
			held[p] = clampi(int(f[55+p]),-1,SCRAPS-1)
			mopping[p] = bool(f[57+p])
		if route.shattered!=int(f[59]):
			route.set_glass(int(f[59]),not target.is_empty())
		unpack_sweep(payload.slice(240))
	elif new_job==Job.HOME:
		for i in 2:
			var chair := int(f[55+i])
			home.seated[i] = chair if chair>0 and chair<=home.Layout.CAPACITY else -1
			home.seat_side[i] = clampi(int(f[57+i]),-1,1)
	if target.is_empty():
		view.restart(continued_at.is_finite())
		var nodes := [players[0],players[1],truck,sofa]
		for i in 4:
			nodes[i].transform = poses[i]
	target = poses
	carried = [clampi(int(f[28]),-1,1),clampi(int(f[29]),-1,1)]
	seat = [bool(f[30]),bool(f[31])]
	driver = clampi(int(f[32]),-1,1)
	belted = bool(f[33])
	finished = bool(f[34])
	speed = f[35]
	motion[0] = Vector2(f[36],f[37])
	hit = [f[38],f[39]]
	punch = [f[40],f[41]]
	pulling = [bool(int(f[42])&1),bool(int(f[43])&1)]
	for i in 2:
		playtime.unpack(i,int(f[42+i]))
	save_error = bool(int(f[44])&1)
	controls_cab.restore_word(float((int(f[45])>>5)|(((int(f[44])>>11)&31)<<14))+fposmod(f[45],1.),(int(f[44])>>1)&1023)
	parked = bool(int(f[45])&1)
	cab_damage = (int(f[45])>>1)&15
	if continued_at.is_finite(): view.bridge_walk(self,continued_at)
	if visit.waiting_for_pose:
		visit.couple(self,false)
	view.capture_truck(self)
	last_frame = Time.get_ticks_msec()
	return true

# Input acknowledgement belongs to the room, never to a saved shift.
func live_frame() -> PackedByteArray:
	var packet := PackedByteArray()
	packet.resize(4)
	packet.encode_u32(0,last_input_ack)
	packet.append_array(encode_state())
	return packet

func simulate(dt: float) -> void:
	life.tick(dt)
	if not outfits.pending.is_empty(): outfits.flush(self)
	if solo:
		var active := my
		my = 0
		last_frame = Time.get_ticks_msec()
		calendar.run(self,dt)
		solo.update(self,active)
		tick(dt)
		shifts.advance(self,dt)
		my = active
		solo.refresh(self)
		return
	calendar.run(self,dt)
	var now := Time.get_ticks_msec()
	if my == 0:
		next_history(now)
		if home.reload_requested: home.serve_reload(now)
		if now-last_move>450:
			motion[1] = Vector2.ZERO
			acting[1] = false
			sprinting[1] = false
		tick(dt)
		shifts.advance(self,dt)
		if online and Engine.get_physics_frames()%2==0:
			link.send("F",live_frame())
			if street() and Engine.get_physics_frames()%6==0:
				link.send("Z",street().pets.packet())
				var ambient: PackedByteArray = street().contacts.packet(street())
				if not ambient.is_empty():
					link.send("W",ambient)
				if Engine.get_physics_frames()%12==0:
					link.send("Y",street().traffic.packet())
			if parked_town and online:
				link.send("T",visit.live_packet(self))
			roster.transmit(self)
	else:
		if home.awaiting_full: home.ask_reload(now)
		var active = current(1)
		if active!=self:
			active.motion[1] = motion[1]
			active.acting[1] = acting[1]
			active.sprinting[1] = sprinting[1]
			active.view.sequence = view.sequence
		var packet: PackedByteArray = active.view.motion_frame(active,dt)
		view.sequence = active.view.sequence
		if roster.second:
			roster.opposite(active).view.reset()
		var buttons := int(acting[1])+2*int(sprinting[1])
		if motion[1]!=Vector2.ZERO or motion[1]!=last_direction or buttons!=last_buttons or now-last_sent>=33:
			last_buttons = buttons
			last_direction = motion[1]
			last_sent = now
			link.send("M",packet)
