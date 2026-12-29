extends SceneTree
## A real login + two separate Godot/iroh processes. Never load a test wallet file.
const Game = preload("res://yard.gd")
var g := Game.new()
var args := OS.get_cmdline_user_args()
var host := "--host" in args
var swap := "--swap" in args
var rejoin := "--rejoin" in args
var ticket := OS.get_environment("CH_TEST_INVITE")
var until := 0

func _initialize():
	call_deferred("start")

func fail(note: String):
	printerr("FAIL cloud ",note)
	quit(1)

func wait_until(condition: Callable,why: String,ms:=35000):
	until = Time.get_ticks_msec()+ms
	while not condition.call():
		if why in ["both customizations","guest confirmed free color","saved all three","stored drivetrain on recall"] and (not g.online or (host and not g.book.writable)):
			fail("unexpected disconnect "+why)
			return
		if Time.get_ticks_msec()>until:
			if "--starlight" in args:
				print("FAIL starlight timeout ",g.my," queued ",g.cloud.queue.size()," seat ",g.life.carriage.seats," stop ",g.life.rail.dock," running ",g.life.rail.running," version ",g.life.journey.rev()," cash ",g.book.data.cash)
			if "--valley" in args:
				var chapter = g.life.commons
				print("FAIL valley timeout ",g.my," cloud ",g.cloud.confirmed," queued ",g.cloud.queue.size()," parties ",chapter.book().party," work ",chapter.book().work," shop ",chapter.row(0)," votes ",g.life.gather.pending," slots ",g.life.haul.units.keys()," active ",g.life.routes.index_of(4))
			if "--island" in args:
				var v = g.life.voyage
				print("FAIL cottage state ",g.my," rev ",v.revision()," meshes ",v.house.bodies.size() if v.house else 0," plan ",v.info())
			if "--dealer" in args and g.site: print("FAIL dealer ",g.my," ",g.village.vehicle_colors," ",g.book.data.cash," ",g.site.rigs[8].finish_id," ",g.site.rigs[9].finish_id," ",g.site.rigs[8].kind)
			if why=="street yield" or why=="guest saw stop":
				var sim = g.site.traffic
				print("FAIL traffic ",g.my," seq ",sim.serial," car ",sim.centre[0]," speed ",sim.pace[0]," ped ",sim.centre[28]," player ",g.players[1].position)
			fail(why+" / "+g.info.text+" / "+g.cloud.phase+" / job "+str(g.job)+" / online "+str(g.online))
			await process_frame
			return
		await process_frame

func start():
	root.add_child(g)
	var acc = g.account
	if not acc.box.visible or not "--test-accounts" in args:
		fail("expected sign-in")
		return
	if "--create" in args:
		acc.swap()
	acc.ident.text = OS.get_environment("CH_TEST_HANDLE")
	acc.secret.text = OS.get_environment("CH_TEST_PASSWORD")
	acc.again.text = acc.secret.text
	var relogin: String = acc.secret.text if rejoin and not host and "--wardrobe" in args else ""
	OS.unset_environment("CH_TEST_PASSWORD")
	await acc.submit()
	if not g.menu.visible or acc.box.visible or acc.secret.text!="" or g.cloud.token.length()!=64:
		fail("sign in "+acc.note.text)
		return
	print("PASS cloud account via Godot")
	if host:
		g.invitation_ready.connect(func():
			var f := FileAccess.open(ticket,FileAccess.WRITE)
			f.store_string(g.room_code)
			f.close())
		g.connecting(true,"" if "--internet" in args else "127.0.0.1")
	else:
		g.code_field.text = FileAccess.get_file_as_string(ticket)
		g.join_game()
	if "--old-backend" in args:
		await wait_until(func():return g.menu.visible and not g.started and not g.online,"clean rejection")
		if g.cloud.town or g.cloud.lease or g.cloud.queue or (host and not "버전" in g.info.text):
			fail("old server opened or unexpected notice "+g.info.text)
			return
		await acc.sign_out()
		print("PASS refused old store without entering or saving")
		print("PASS cloud client clean shutdown")
		quit()
		return
	var expected_job := 3 if swap and "--parallel" in args else int(g.Job.VILLAGE)
	await wait_until(func():return g.online and g.job==expected_job,"pair")
	# A connected guest can still be in the temporary village. Keep the
	# regular physics loop alive until Yard consumes the first real frame
	# and enables the HUD. The scripted drivers later replace that loop.
	var staged: bool = g.awaiting_scene or not g.hud.visible
	await wait_until(func():return g.online and g.job==expected_job and g.hud.visible and not g.awaiting_scene and (host or not g.target.is_empty()),"first playable frame")
	print("PASS playable frame ",g.my," waited for scene ",staged)
	g.field_ui(0.016)
	if g.hint.visible and "저장 오류" in g.hint.text:
		fail("incorrect guest save error")
		return
	print("PASS cloud pair ",g.my)
	if "--before-star" in args or "--after-star" in args or "--read-star" in args:
		await star_migration()
	elif "--before-upgrade" in args or "--after-upgrade" in args or "--read-upgrade" in args:
		await migration()
	elif "--starlight" in args or "--valley" in args:
		if OS.get_environment("CH_TEST_WALL")!="loopback" or not g.cloud.Service.URL.begins_with("http://127.0.0.1:"):
			fail("the district test requires the isolated database")
			return
		await load("res://tests/starlight_cloud.gd" if "--starlight" in args else "res://tests/valley_cloud.gd").new().play(self)
	elif "--wardrobe" in args:
		await wardrobe(relogin)
		relogin = ""
	elif "--props" in args or "--preferences-only" in args:
		await props()
	elif "--living" in args:
		await living()
	elif "--island" in args:
		await island()
	elif "--dealer" in args:
		await dealer()
	elif "--parallel" in args:
		await two_sites()
	elif "--delivery" in args:
		await delivery()
	else:
		if not swap:
			if host:
				if g.book.data.cash!=0 or g.book.cloud!=g.cloud:
					fail("wrong initial wallet")
					return
				g.book.begin(3)
				g.book.record(0,-1,3,660)
				g.sync_book()
				await wait_until(func():return g.book.data.cash==2535 and g.cloud.confirmed==2,"guest spend")
				g.calendar.restore(1899.0)
				g.calendar.flush(g)
				g.calendar.transmit(g)
				await wait_until(func():return g.cloud.queue.is_empty(),"flush")
			else:
				await wait_until(func():return g.book.data.cash==2625,"reward")
				g.request("buy1")
				await wait_until(func():return g.book.data.cash==2535 and 1 in g.book.data.owned,"confirmed")
				if int(g.book.data.rows[0][1])!=1:
					fail("guest actor")
					return
			if rejoin:
				await reconnect()
		else:
			var funds := 2415 if rejoin else 2535
			await wait_until(func():return g.book.data.cash==funds and g.calendar.seconds>=1899,"reverse")
			if g.book.data.rows.size()!=(3 if rejoin else 2) or 1 not in g.book.data.owned or int(g.book.data.rows[0][1])!=0 or int(g.book.data.rows[-1][1])!=1:
				fail("history after changing host")
				return
			print("PASS cloud host switch, inventory, ledger and calendar")
	if host:
		await wait_until(func():return not g.online,"guest left")
		g.leave_room()
		await wait_until(func():return not g.cloud.finishing,"lease release")
	else:
		await create_timer(1.8).timeout
		g.leave_room()
	if not g.menu.visible:
		fail("menu after save")
		return
	await wait_until(func():return not g.album.remote.jobs and not g.album.busy,"album finished")
	await acc.sign_out()
	if g.cloud.token or not acc.box.visible:
		fail("logout")
		return
	print("PASS cloud client clean shutdown")
	quit()

func reconnect():
	if host:
		var previous: Array = [g.cloud.town,g.cloud.lease,g.room_code]
		await wait_until(func():return not g.online,"disconnect during play")
		await wait_until(func():return g.online and g.cloud.confirmed==3,"returning buyer",65000)
		if not g.started or previous!=[g.cloud.town,g.cloud.lease,g.room_code] or g.book.data.cash!=2415:
			fail("host world changed on rejoin")
			return
		print("PASS invitation, town and lease survived a rejected account and reconnect")
		return
	await wait_until(func():return g.calendar.seconds>=1899,"night signal")
	await create_timer(0.68).timeout
	g.leave_room()
	var previous := [g.cloud.token,g.cloud.handle]
	if "--create" in args:
		# This is a disposable third account. A stolen room code does not
		# establish membership of the waiting pair.
		var outsider: Dictionary = await g.cloud.query("account",{"p_handle":previous[1]+"_x","p_password":g.cloud.key(),"p_create":true})
		if not outsider.has("token"):
			fail("spare profile "+str(outsider.get("error","")))
			return
		g.account.show_account(outsider.token,outsider.handle)
		g.code_field.text = FileAccess.get_file_as_string(ticket)
		g.join_game()
		await wait_until(func():return g.online or not g.started,"refuse outsider")
		if g.online or g.info.text!=g.cloud.NOTES.different:
			fail("outsider response "+g.info.text)
			return
		await g.cloud.query("session",{"p_token":outsider.token,"p_logout":true})
		g.account.show_account(previous[0],previous[1])
		print("PASS a third account could not open the interrupted pair")
	await create_timer(1.0).timeout
	g.code_field.text = FileAccess.get_file_as_string(ticket)
	g.join_game()
	await wait_until(func():return g.online and g.book.data.cash==2535,"rejoin pair")
	g.request("buy0")
	await wait_until(func():return g.book.data.cash==2415 and g.book.data.rows.size()==3,"buy after rejoin")

const L = preload("res://home/layout.gd")
const PURCHASES := [60,47,41,42,43,44,45,46,48,49,50,51,52,53,54,55,56,57,58,59]

# Use both real clients and wait for their shared state at each boundary.
# The host fixture only stages the paydays and player positions. Purchases,
# storage, interaction, and the return visit use the in-game commands.
func living():
	var sim = g.site.traffic
	await wait_until(func():return sim.serial>3 and (host or sim.received),"live traffic")
	if not host and OS.get_environment("CH_TEST_LATE_TRAFFIC")=="1":
		await create_timer(4.8).timeout
	# A guest loading the scene may first see the already stopped vehicle.
	# Acknowledge the initial traffic sample over the game connection before
	# the host steps into the lane. Keep the movement checks on both sides.
	if host:
		await wait_until(func():return g.playtime.gentle[1],"guest has traffic")
		await wait_until(func():return sim.pace[0]>3. and sim.forward[0].dot(sim.paths[0].direction(sim.phase[0]+13.5))>.995,"straight approach")
	print("PASS initial traffic ",g.my," seq ",sim.serial," car ",sim.centre[0]," speed ",sim.pace[0]," ped ",sim.centre[28]," player ",g.players[1].position)
	var first: int = sim.serial
	var walk: Vector2 = sim.centre[28]
	var journey: Vector2 = sim.centre[0]
	if host:
		var ahead: Vector2 = sim.paths[0].sample(sim.phase[0]+13.5)
		g.players[1].position = Vector3(ahead.x,.05,ahead.y)
		g.players[1].force_update_transform()
	else:
		g.request("gentle")
		await wait_until(func():return g.playtime.gentle[1],"traffic acknowledged")
	await wait_until(func():return sim.pace[0]<.01 and sim.serial>=first+6 and sim.centre[28].distance_to(walk)>1.2 and sim.centre[0].distance_to(journey)>1. and sim.centre[0].distance_to(g.site.flat(g.players[1].position))<4.6,"street yield")
	var stop: Vector2 = sim.centre[0]
	print("PASS traffic role ",g.my," walked ",sim.centre[28].distance_to(walk)," travelled ",stop.distance_to(journey)," stopped ",stop," speed ",sim.pace[0])
	if host:
		await wait_until(func():return not g.playtime.gentle[1],"guest saw stop")
		for p in 2:
			g.players[p].position = g.site.residents[1].position+Vector3((float(p)-.5)*1.18,.05,1.19)
			g.players[p].force_update_transform()
	else:
		g.request("gentle")
	await wait_until(func():return sim.pace[0]>3. and sim.centre[0].distance_to(stop)>3.,"traffic restarts")
	if host:
		if not swap:
			for p in 2:
				g.book.begin(3)
				if not g.book.record(p,-1,3):
					fail("two moving fees")
					return
			g.sync_book()
		await wait_until(func():return g.cloud.queue.is_empty() and g.site.nearby_resident(0)==1,"host at home invitation")
		g.request("vote6")
	else:
		await wait_until(func():return g.votes[0]==6,"home invite")
		g.request("vote6")
	await wait_until(func():return g.job==g.Job.HOME and g.home.space and g.home.space.visible,"home entered")
	var uid: int = L.initial().rows.size()+1
	if swap:
		await wait_until(func():return g.book.data.cash==290 and g.home.layout.rev==22 and g.book.data.rows.size()==22,"reload balance and home layout")
	else:
		await wait_until(func():return g.book.data.cash==4200,"two payments")
		var expected := 4200
		for i in PURCHASES.size():
			var k: int = PURCHASES[i]
			if g.my==1-i%2:
				if not furniture(k,1+i%6):
					fail("planner unavailable "+str(k))
					return
			expected -= L.price(k)
			# Two confirmed receipts may arrive in one network poll. Read the
			# balance of this receipt rather than requiring a one-frame balance.
			await wait_until(func():return g.home.layout.rev>=i+1 and not g.planner.pending and g.book.data.rows.size()>=i+3 and int(g.book.data.rows[-(i+3)][4])==expected and (not host or g.cloud.confirmed>=i+3),"purchase "+str(k))
			if g.planner.active:
				g.planner.close()
			if g.home.layout.rows[uid-1+i][L.KIND]!=k:
				fail("wrong furniture "+str(k))
				return
		if host:
			g.planner.open()
			g.planner.select(g.home.layout.rows[uid].duplicate())
			g.planner.store_item()
		await wait_until(func():return g.home.layout.rev>=21 and not g.planner.pending and (host or not g.home.space.pieces.has(uid+1)),"store aquarium")
		if host:
			g.planner.close()
		elif not furniture(47,5):
			fail("recover aquarium")
			return
		await wait_until(func():return g.home.layout.rev==22 and g.home.space.pieces.has(uid+1) and not g.planner.pending,"free recolor")
		if g.planner.active:
			g.planner.close()
		if host:
			await wait_until(func():return g.cloud.queue.is_empty() and g.cloud.confirmed==22,"22 confirmed receipts")
	if g.home.layout.rows.size()!=uid+19 or g.book.data.cash!=290 or g.book.data.rows.size()!=22:
		fail("unexpected cash, items or entries")
		return
	for i in PURCHASES.size():
		var item: Array = g.home.layout.rows[uid-1+i]
		var bill: Array = g.book.data.rows[19-i]
		var k: int = PURCHASES[i]
		var dye := 5 if k==47 else 1+i%6
		var payer := i%2 if swap else 1-i%2
		if item[L.KIND]!=k or item[L.DYE]!=dye or not item[L.OUT] or int(bill[1])!=payer or int(bill[3])!=-L.price(k) or bill[2]!=L.title(k):
			fail("object, finish or ledger "+str(i))
			return
	print("PASS all 20 items, ten purchases each, 3910 coins, aquarium restored and recolored, 290 left, swapped=",swap)
	var seat = g.home.space.pieces[uid]
	if host:
		for p in 2:
			g.players[p].position = seat.to_global(Vector3((p-.5)*1.04,.041,1.267))
			g.players[p].force_update_transform()
	await wait_until(func():return g.players[g.my].position.distance_to(seat.global_position)<1.51,"stand at swing")
	g.request("grab")
	await wait_until(func():return g.home.seated==[uid,uid] and g.home.seat_side[0]!=g.home.seat_side[1],"shared swing")
	await process_frame
	await process_frame
	var a: Vector3 = g.players[0].position
	await wait_until(func():return g.players[0].position.distance_to(a)>.13,"swing travel")
	for f in 45:
		await process_frame
		var gap: float = g.players[0].position.distance_to(g.players[1].position)
		if absf(gap-1.02)>.002:
			fail("seat spacing "+str(gap))
			return
		for p in 2:
			var local: Vector3 = g.home.space.moving[uid].to_local(g.players[p].position)
			if absf(local.z-.31)>.019:
				fail("detached from swing "+str(local))
				return
	if not host:
		g.request("home/set,%d,60,0,0,0,0,0,1"%uid)
	await create_timer(1.15).timeout
	if g.home.layout.rev!=22 or g.home.seated!=[uid,uid]:
		fail("occupied swing moved")
		return
	if not host:
		g.request("gentle")
	else:
		await wait_until(func():return g.playtime.gentle[1],"guest checked motion")
		g.request("gentle")
	await wait_until(func():return g.playtime.gentle[0],"host checked motion")
	g.request("jump")
	await wait_until(func():return g.home.seated==[-1,-1],"both stand")
	print("PASS paired swing motion, occupied storage rejected and both stand")

func furniture(k: int,dye: int) -> bool:
	var ui = g.planner
	ui.open()
	ui.category(5+(k-41)/10)
	ui.choose((k-41)%10)
	ui.dye(dye)
	if ui.selection.is_empty() or ui.selection[L.KIND]!=k:
		return false
	var targets := PackedVector2Array()
	if k in [60,107]:
		targets.append(Vector2(4.,3.25))
	elif k==100:
		targets.append(Vector2(4.,3.25))
	elif k in [47,110]:
		targets.append(Vector2(-4.,6.75))
	else:
		for z in range(16,-16,-4):
			for x in range(20,-22,-4):
				targets.append(Vector2(x,z)*.5)
	var aisle := L.rectangle(Vector2(4.,4.91),Vector3(3.1,1.,1.44),0.)
	for pos in targets:
		ui.pointer = g.cam.unproject_position(Vector3(pos.x,.761 if k==100 else .083,pos.y))
		ui.ghost()
		if ui.available and not L.overlap(L.footprint(ui.selection),aisle):
			ui.place()
			return true
	return false

func dealer():
	var desk = g.motor_desk
	var last := "--check-colors" in args
	var modern := "life" in g and "tuning" in g.life and "--old-pair" not in args
	var tune = g.life.tuning if modern else null
	if last or swap:
		var digger := 7 if last else 6
		await wait_until(func():return g.village.color_for(4)==digger and g.village.color_for(1)==5 and g.village.color_for(10)==8 and g.book.data.cash==1125 and g.site.rigs[9].finish_id==8,"load purchased colors")
		if g.book.data.rows.size()!=3 or int(g.book.data.rows[0][1])!=int(not swap) or int(g.book.data.rows[1][1])!=int(not swap):
			fail("paint receipts or payer")
			return
		if modern:
			await wait_until(func():return tune.rev()==2 and tune.spec(1)[11]=="골목17" and tune.spec(4)[4]==3,"Korean plate and powertrain restored")
			if not last:
				# Repaint only after the joining guest inspected the old paint.
				# A fast host may legally submit before the first client frame.
				if host: await wait_until(func():return g.life.cursor[1]==Vector2(7,5),"guest confirmed previous paint")
				else: g.life.ask("pin/route/28/20")
		if last:
			await wait_until(func():return g.site.rigs[8].finish_id==7,"check free repaint")
			print("PASS third login retained free repaint and the two unchanged purchase receipts")
			return
		if host:
			g.players[0].position = Vector3(-107.88,0.04,105.8)
			g.players[0].force_update_transform()
			await wait_until(func():return g.site.near_desk(0),"host by dealer")
			desk.open()
			desk.select(4)
			if desk.selection!=6 or g.site.rigs[8].finish_id!=5:
				fail("stored or active color lost")
				return
			desk.select_bay(0)
			desk.choose_finish(7)
			desk.submit()
			desk.close()
			await wait_until(func():return g.cloud.queue.is_empty(),"free repaint saved")
		await wait_until(func():return g.site and g.site.rigs[8].finish_id==7 and g.village.color_for(4)==7,"guest confirmed free color")
		if modern:
			await wait_until(func():return g.site.rigs[8].tuning.spec[4]==3,"stored drivetrain on recall")
			print("PASS tuned digger and Korean pickup plate with flipped seats")
		print("PASS stored blue digger recovered on host swap, repaint shared without charge")
		return
	if host:
		g.book.begin(3)
		g.book.record(0,-1,3,660)
		g.sync_book()
		for i in 2:
			g.players[i].position = Vector3(-107.88-1.4*i,0.04,105.8)
			g.players[i].force_update_transform()
	else:
		await wait_until(func():return g.book.data.cash==2625 and g.site.near_desk(1),"guest showroom")
		desk.open()
		for order in [[4,6,0,1225],[10,8,1,1125],[1,5,0,1125]]:
			desk.select(order[0])
			desk.choose_finish(order[1])
			desk.select_bay(order[2])
			desk.submit()
			await wait_until(func():return not desk.pending and g.site.rigs[8+order[2]].finish_id==order[1] and g.book.data.cash==order[3],"purchase or recall "+str(order[0]))
			await create_timer(0.48).timeout
		desk.close()
	await wait_until(func():return g.site.rigs[8].finish_id==5 and g.site.rigs[9].finish_id==8 and g.village.color_for(4)==6 and g.book.data.rows.size()==3,"both pads and stored blue")
	if modern:
		if not host:
			tune.edit("골목17",1,0)
			tune.edit("중복",1,0)
			await wait_until(func():return tune.rev()==1,"2P fitted pickup")
			g.life.ask("tune/set/4/1/4/3")
		await wait_until(func():return tune.rev()==2 and g.site.rigs[8].tuning.spec[11]=="골목17" and tune.spec(4)[4]==3,"both customizations")
	if host:
		await wait_until(func():return g.cloud.queue.is_empty(),"saved all three")
	print("PASS 2P bought a blue excavator and a pink cart, then recalled mint pickup without another debit")

func two_sites():
	# The last lamp stands 695 m beyond the old west boundary.
	var rural := [0,0,-7339,-2178,7,2,1,0]
	if swap:
		await wait_until(func():return g.job==3 and g.roster.second and g.roster.second.job==4 and g.roster.second.spots[0].value>=0.9,"simultaneous jobs restored")
		if g.street().job_id()!=3 or g.roster.second.street().job_id()!=4 or g.book.data.cash!=0 or not g.book.data.rows.is_empty():
			fail("two contracts or unpaid progress")
			return
		if g.village.layout.rows.size()!=4:
			fail("lost free lamps")
			return
		var row: Array = g.village.layout.rows[3]
		if row.slice(1,7)!=rural.slice(1,7) or preload("res://village/layout.gd").pose(row).origin.y<=0.:
			fail("country lamp location, rotation or tint")
			return
		print("PASS remote lamp, moving and wash sites, foam and unpaid balance after host switch")
		return
	if host:
		for i in 4:
			g.request(preload("res://village/controller.gd").key(rural if i==3 else [0,0,4+8*i,76,0,0,1,0],0))
	await wait_until(func():return g.village.layout.rev==4 and g.cloud.queue.is_empty(),"four rapid starter placements")
	print("PASS four free lamps before the two contracts")
	var pilot = preload("res://tests/live_parallel.gd").new()
	g.set_physics_process(false)
	while pilot.phase!=16:
		await physics_frame
		g.link.poll()
		if not g.online:
			fail("worker disconnected "+g.info.text)
			return
		pilot.step(g,g.my,1.0/60,g.request)
		g.simulate(1.0/60)
	g.set_physics_process(true)
	g.motion.fill(Vector2.ZERO)
	if host:
		g.shifts.save_current(g)
		await wait_until(func():return g.cloud.queue.is_empty(),"double shift")
		if not g.book.data.has("visit") or not g.book.data.get("side",{}).has("visit"):
			fail("two ledgers")
			return
		print("PASS parallel sites stored in one world")

func delivery():
	if swap:
		await wait_until(func():return g.book.data.rows.size()==2 and g.book.data.cash in [314,350,386],"payment restore")
		if int(g.book.data.rows[0][1])!=0 or int(g.book.data.rows[0][3])!= -64 or g.book.data.rows[0][2]!="픽업트럭 주유 · 64칸":
			fail("fuel receipt")
			return
		if host and g.site.rigs[2].controls_cab.fuel!=100:
			fail("saved tank")
			return
		if host and (g.site.rigs[5].controls_cab.fuel<=0.0 or g.site.rigs[5].controls_cab.fuel>6.0):
			fail("saved emergency reserve")
			return
		print("PASS restored regular and emergency fuel, payment, driver credit and current balance")
		return
	var pilot = preload("res://tests/live_delivery.gd").new()
	g.set_physics_process(false)
	while pilot.phase!=16:
		await physics_frame
		g.link.poll()
		if not g.online:
			fail("driver disconnected during delivery at "+str([g.my,pilot.phase,pilot.age,g.job,g.board.visible,g.dialogue.friend,g.dialogue.job,g.votes,g.players[g.my].position]))
			return
		if pilot.phase in [1,2,3] and (pilot.age<.001 or int(pilot.age*60)%300==299):
			var person: int = g.street().nearby_resident(g.my)
			print("Driver trace ",g.my," phase ",pilot.phase," t ",snappedf(pilot.age,.01)," worker ",g.players[g.my].position," near ",person," menu ",g.board.visible," friend ",g.dialogue.friend," task ",g.dialogue.job," votes ",g.votes," hud ",g.hud.visible," staged ",g.awaiting_scene)
		pilot.step(g,g.my,1.0/60,g.request)
		g.simulate(1.0/60)
	g.set_physics_process(true)
	g.motion.fill(Vector2.ZERO)
	if host:
		await wait_until(func():return g.cloud.confirmed==1,"payment confirmed")
		await create_timer(1.6).timeout
		var r = g.site.rigs[2]
		r.transform = Transform3D(Basis.IDENTITY,Vector3(-32.62,0,-37.67))
		r.target_pose = r.transform
		r.controls_cab.fuel = 36.24
		r.force_update_transform()
		for p in 2:
			g.players[p].position = r.to_global(Vector3(1.79+p*0.12,0.05,p*1.2))
			g.players[p].force_update_transform()
		await wait_until(func():return g.cloud.confirmed==2,"actual station payment")
		var empty = g.site.rigs[5]
		empty.transform = Transform3D(Basis.IDENTITY,Vector3(98,0,46))
		empty.target_pose = empty.transform
		empty.force_update_transform()
		empty.controls_cab.fuel = 0.0
		empty.controls_cab.ignition = false
		g.players[0].position = empty.to_global(Vector3(-1.87,0.03,0.2))
		g.players[0].force_update_transform()
		await physics_frame
		g.request("dash/%d/5/0/rescue"%g.round_id)
		if empty.controls_cab.fuel<=0 or empty.controls_cab.fuel>6:
			fail("rescue unavailable")
			return
		await wait_until(func():return g.cloud.queue.is_empty(),"emergency tank saved")
		print("PASS emergency reserve, no spare charge")
	else:
		await wait_until(func():return g.site and g.cockpit(1)==g.site.rigs[2].controls_cab and g.site.rigs[2].controls_cab.fuel<37,"at the pump")
		g.dashboard.begin()
		await create_timer(0.65).timeout
		g.dashboard.end()
		if not g.dashboard.menu.visible or g.dashboard.buttons.refill.disabled:
			fail("dashboard unavailable")
			return
		g.dashboard.select("refill")
		g.dashboard.select("refill")
		await wait_until(func():return g.book.data.rows.size()==2,"guest received payment")
		g.dashboard.close()
	if g.book.data.rows[0][3]!= -64 or g.book.data.rows[0][1]!=1 or g.book.data.cash not in [314,350,386]:
		fail("incorrect fuel debit")
		return
	print("PASS online delivery plus single P2 refuel")

# Dedicated test accounts only. Switch hosts to check that the custom keys
# stay with the player, while the complete furniture set stays with the town.
func physical(k: Key,down: bool):
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func props():
	var b = g.binds
	await wait_until(func():return b.loaded and g.hand_available(),"ready for keys")
	var personal := KEY_F7 if host!=swap else KEY_F8
	var diary_key := KEY_K if host!=swap else KEY_L
	if not swap:
		if b.bound.photo!=KEY_F12:
			fail("fresh profile")
			return
		b.open()
		b.capture("photo")
		var ev := InputEventKey.new()
		ev.pressed = true
		ev.keycode = personal
		b.key(ev)
		if "notebook" in b.DEFAULT:
			b.capture("notebook")
			ev.keycode = diary_key
			b.key(ev)
		await b.apply()
		if b.visible():
			fail("save "+b.notice.text)
			return
		var bad = await g.album.remote.query({"p_action":"controls","p_info":{"use":74,"ride":74}})
		if bad.get("error","")!="invalid":
			fail("reject duplicate")
			return
		g.album.frame_style = 1 if host else 2
		await g.album.remote.options()
	if b.bound.photo!=personal or g.album.frame_style!=(1 if host!=swap else 2):
		fail("preferences followed wrong player")
		return
	if "notebook" in b.DEFAULT:
		if b.bound.notebook!=diary_key or not g.life.journal.fallback.text.ends_with(b.label("notebook")):
			fail("notebook key lost on role change")
			return
		print("PASS notebook key ",b.label("notebook")," swapped=",swap)
	print("PASS private capture key ",b.label("photo"),", theme ",g.album.frame_style," swapped=",swap)
	if "--preferences-only" in args:
		return
	# Use the non-destructive gesture toggle to acknowledge each input edge
	# through a normal state snapshot. The guest always holds the key until
	# the host has seen it, regardless of relay latency.
	if host:
		await wait_until(func():return g.sprinting[1] and g.motion[1].length()>.92 and g.stride(1)>6.5 and not g.acting[1],"guest sprint")
		g.request("gentle")
		await wait_until(func():return not g.sprinting[1] and g.motion[1].is_zero_approx() and g.stride(1)<4.8,"guest released")
		g.request("gentle")
		await wait_until(func():return g.playtime.gentle[1],"guest ready for home")
	else:
		physical(KEY_SHIFT,true)
		physical(KEY_W,true)
		await wait_until(func():return g.playtime.gentle[0],"sprint acknowledged")
		physical(KEY_W,false)
		physical(KEY_SHIFT,false)
		await wait_until(func():return not g.playtime.gentle[0],"walking acknowledged")
		g.request("gentle")
	print("PASS guest Shift+W, release, no false use")
	if host:
		if not swap:
			for j in 3:
				g.book.begin(3)
				if not g.book.record(j%2,-1,3):
					fail("fixture pay")
					return
			g.sync_book()
		for p in 2:
			g.players[p].position = g.site.residents[1].position+Vector3((float(p)-.5)*1.18,.05,1.19)
			g.players[p].force_update_transform()
		await wait_until(func():return g.cloud.queue.is_empty() and g.site.nearby_resident(0)==1,"invitation")
		g.request("vote6")
	else:
		await wait_until(func():return g.votes[0]==6,"guest invite")
		g.request("vote6")
	await wait_until(func():return g.job==g.Job.HOME and g.home.space and g.home.space.visible,"enter home")
	var start_id: int = L.initial().rows.size()+1
	var pieces := [107,100,110]
	for k in range(61,111):
		if k not in pieces:
			pieces.append(k)
	if not swap:
		await wait_until(func():return g.book.data.cash==6300 and g.book.data.rows.size()==3,"three incomes")
		var expected := 6300
		for i in 50:
			var k: int = pieces[i]
			if g.my==i%2:
				if not furniture(k,i%7):
					fail("planner item "+str(k))
					return
			expected -= L.price(k)
			await wait_until(func():return g.home.layout.rev>=i+1 and not g.planner.pending and g.book.data.rows.size()>=i+4 and int(g.book.data.rows[-(i+4)][4])==expected and (not host or g.cloud.confirmed>=i+4),"buy "+str(k))
			if g.planner.active:
				g.planner.close()
		if host:
			var row: Array = g.home.layout.rows[start_id-1].duplicate()
			row[L.ANGLE] = 12
			g.request("home/set,"+",".join(row))
	await wait_until(func():return g.home.layout.rev==51 and g.book.data.rows.size()==53 and g.book.data.cash==1795 and (not host or g.cloud.queue.is_empty()),"50 purchases and table turn")
	if g.home.layout.rows.size()!=start_id+49:
		fail("layout count")
		return
	for i in 50:
		var k: int = pieces[i]
		var item: Array = g.home.layout.rows[start_id-1+i]
		var line: Array = g.book.data.rows[49-i]
		var payer := 1-i%2 if swap else i%2
		if item[L.KIND]!=k or item[L.DYE]!=i%7 or int(line[1])!=payer or int(line[3])!=-L.price(k) or line[2]!=L.title(k):
			fail("mismatch "+str(k))
			return
	var candles: Node3D = g.home.space.pieces[start_id+1]
	if not is_equal_approx(candles.position.y,.763) or g.home.layout.rows[start_id][L.ANGLE]!=12:
		fail("group rotation "+str(candles.position))
		return
	print("PASS 50 props, 25 per player, 4505 coins, 53 entries, 1795 balance, two candles on rotated table, swapped=",swap)
	var uid := start_id+2
	var bench: Node3D = g.home.space.pieces[uid]
	if host:
		for p in 2:
			g.players[p].position = bench.to_global(Vector3((p-.5)*1.03,.041,1.257))
			g.players[p].force_update_transform()
	await wait_until(func():return g.players[g.my].position.distance_to(bench.global_position)<1.51,"at pergola")
	g.request("grab")
	await wait_until(func():return g.home.seated==[uid,uid] and g.home.seat_side[0]!=g.home.seat_side[1],"paired pergola")
	await create_timer(.75).timeout
	g.request("jump")
	await wait_until(func():return g.home.seated==[-1,-1],"stand")
	print("PASS both players on new bench")

# Load clothing only in wardrobe scenarios. This same driver opens 1.1
# packages without an outfit script to test pre-upgrade preferences.
# Explicit opt-in on disposable accounts. Cross the room roles, sign out
# completely between launches, and verify the same private appearance.
func wardrobe(relogin: String):
	var O = load("res://home/outfit.gd")
	var legacy := "--legacy-closet" in args
	await wait_until(func():return g.hand_available() and g.album.remote.ready and not g.outfits.saving,"outfit index")
	var outfits := [O.SETS[1].duplicate(),O.SETS[7].duplicate()]
	outfits[0][5] = 9
	outfits[0][10] = 8
	outfits[1][6] = 6
	outfits[1][10] = 2
	if swap: outfits.reverse()
	var w = g.wardrobe
	if legacy or not (swap or "--check-outfits" in args):
		if g.outfits.mine!=O.PLAIN or g.outfits.version!=(g.outfits.SESSION if legacy else 0):
			fail("unexpected initial outfit")
			return
		w.open()
		if not w.visible():
			fail("outfit panel")
			return
		var blue := host!=swap
		w.choose(1 if blue else 7)
		w.choose_tab(O.COAT if blue else O.BOOT)
		w.choose_color(false,9 if blue else 6)
		w.choose_color(true,8 if blue else 2)
		if g.dolls[g.my].look!=O.PLAIN or w.draft!=outfits[g.my]:
			fail("preview isolation")
			return
		await w.apply()
		if w.visible() or g.outfits.version!=(g.outfits.SESSION if legacy else 1):
			fail("outfit was not confirmed "+w.status.text)
			return
	await wait_until(func():return g.outfits.worn==outfits,"two personal outfits")
	if not check_outfits(outfits):
		return
	var fresh: Dictionary = await g.album.remote.query({"p_action":"index"})
	if legacy:
		if fresh.has("outfit"):
			fail("legacy session wrote outfit")
			return
	else:
		if O.read(fresh.get("outfit"))!=outfits[g.my] or int(fresh.outfit_revision)!=1:
			fail("outfit after switching hosts")
			return
		var stale: Dictionary = await g.album.remote.query({"p_action":"outfit","p_version":0,"p_info":O.PLAIN})
		if stale.get("error")!="conflict" or O.read(stale.get("outfit"))!=outfits[g.my]:
			fail("stale request")
			return
	if OS.get_environment("CH_TEST_WALL")=="loopback" and not legacy and "slots" in g.outfits and fresh.has("closet"):
		if not (swap or "--check-outfits" in args):
			if await g.outfits.store(g,4,outfits[g.my])!="ok":
				fail("slot not confirmed")
				return
		if g.outfits.slots[4]!=outfits[g.my] or g.outfits.closet_revision!=1:
			fail("private closet after role reversal")
			return
		var stale_slot: Dictionary = await g.album.remote.query({"p_action":"closet","p_version":0,"p_info":{"slot":4,"look":[]}})
		if stale_slot.get("error")!="conflict" or O.read(stale_slot.closet[4])!=outfits[g.my]:
			fail("stale closet")
			return
		print("PASS one private closet slot revision across role switch")
		await room_print()
	if g.book.data.cash!=0 or not g.book.data.rows.is_empty():
		fail("outfit affected wallet")
		return
	print("PASS personal wardrobe and peer meshes swap=",swap," legacy=",legacy)
	if rejoin and not legacy:
		await rejoin_with_outfits(outfits,relogin)

# The fitting room and old builds share the source material. Once dressed,
# each 3.0 actor owns a shader layer so the other player's rain and mud
# cannot bleed into this outfit. Validate ownership, shader AND dye.
func correct_dye(d: Dictionary,p: int,piece: MeshInstance3D,slot: int,spec: Array) -> bool:
	var O = load("res://home/outfit.gd")
	var colour: String = O.ink(g,p,spec,slot)
	var actual := piece.material_override
	var source = g.paint(colour) if slot==O.BASE else O.fabric(colour)
	if not "finish" in d.rig or d.rig.finish.dress or slot==O.FRAME:
		return actual==source
	if not actual is ShaderMaterial or actual.shader!=O.CLOTH: return false
	var dye = actual.get_shader_parameter("dye")
	if not dye is Color or not dye.is_equal_approx(Color(colour)): return false
	if not d.rig.finish.layers.values().has(actual): return false
	return not g.dolls[1-p].rig.finish.layers.values().has(actual)

func check_outfits(expected: Array) -> bool:
	var O = load("res://home/outfit.gd")
	if g.my!=int(not host) or g.outfits.worn!=expected or g.outfits.mine!=expected[g.my]:
		fail("account / seat mismatch")
		return false
	for p in 2:
		var d: Dictionary = g.dolls[p]
		if d.look!=expected[p] or not correct_dye(d,p,d.hood[0],O.BASE,expected[p]):
			fail("equipped hood and clothes")
			return false
		for slot in 5:
			var item: int = expected[p][slot]
			if item<O.FIRST[slot]: continue
			var parts: Array = d.pieces.get(slot,[])
			if parts.size()!=(2 if slot==O.BOOT else 1):
				fail("missing fitted pieces")
				return false
			for piece in parts:
				if not piece.visible or piece.mesh!=O.model(slot,item) or not correct_dye(d,p,piece,slot,expected[p]):
					fail("equipped mesh / dye")
					return false
	return true

# Keep the host alive while the guest clears the client, signs out and
# gets a fresh game session. Neither client opens the closet a second time.
func rejoin_with_outfits(expected: Array,relogin: String):
	var O = load("res://home/outfit.gd")
	if host:
		var prior := [g.cloud.town,g.cloud.lease,g.room_code]
		await wait_until(func():return not g.online,"wardrobe guest left")
		await wait_until(func():return g.online,"wardrobe guest joined",65000)
		if prior!=[g.cloud.town,g.cloud.lease,g.room_code] or not g.started:
			fail("wardrobe rejoin changed host room")
			return
	else:
		var acc = g.account
		var code := FileAccess.get_file_as_string(ticket)
		var who: String = g.cloud.handle
		await create_timer(1.5).timeout
		g.leave_room()
		await wait_until(func():return not g.cloud.finishing and not g.album.remote.jobs and not g.album.busy,"wardrobe sign-out")
		await acc.sign_out()
		if not acc.box.visible or g.cloud.token or g.outfits.mine!=O.PLAIN or g.outfits.worn!=[O.PLAIN,O.PLAIN] or g.outfits.version!=g.outfits.LOADING:
			fail("wardrobe logout reset")
			return
		acc.ident.text = who
		acc.secret.text = relogin
		await acc.submit()
		if g.cloud.handle!=who or not g.menu.visible or not acc.secret.text.is_empty():
			fail("wardrobe login")
			return
		await wait_until(func():return g.album.remote.ready,"wardrobe fresh index")
		if g.outfits.mine!=expected[1] or g.outfits.version!=1:
			fail("missing wardrobe on relogin")
			return
		if code!=FileAccess.get_file_as_string(ticket):
			fail("invitation changed")
			return
		g.code_field.text = code
		g.join_game()
		await wait_until(func():return g.online,"same room after wardrobe login",65000)
	await wait_until(func():return g.hand_available() and g.outfits.worn==expected,"wardrobe republished")
	if OS.get_environment("CH_TEST_WALL")=="loopback" and "slots" in g.outfits and g.outfits.closet_revision>=0 and (g.outfits.slots[4]!=expected[g.my] or g.outfits.closet_revision!=1):
		fail("private slots lost on rejoin")
		return
	if not check_outfits(expected):
		return
	if g.book.data.cash!=0 or not g.book.data.rows.is_empty() or g.outfits.version!=1:
		fail("wardrobe reconnect changed ledger or version")
		return
	print("PASS wardrobe reconnect, personal dyes, both rigs, same invitation, no duplicate save, seat ",g.my)

# Only tests/local_store.py sets the opt-in, on an isolated database.
func room_print():
	if not str(g.cloud.Service.URL).begins_with("http://127.0.0.1:"):
		fail("local board required")
		return
	var wall = g.album.wall
	await wait_until(func():return wall.eligible(),"joined wall")
	await wall.refresh()
	if wall.state.is_empty():
		fail("wall initial read")
		return
	if not swap and not "--check-outfits" in args and host:
		var sample := Image.create(230,101,false,Image.FORMAT_RGB8)
		sample.fill(Color("de7a58"))
		var stamp := "2028-02-29 11:22:33"
		var record := {"date":stamp,"unix":5,"memo":"비공개","job":"해안","captured_at":stamp,"captured_unix":5,"frame":"햇살"}
		await g.album.remote.upload(sample,record)
		if not await g.album.remote.refresh() or g.album.file_list.size()!=1 or wall.state.own!=null:
			fail("print upload")
			return
		await wall.refresh(true,g.album.file_list[0])
		if wall.state.get("mine_v")!=1:
			fail("owner print")
			return
	var owner := host!=swap
	var cutoff := Time.get_ticks_msec()+14000
	while not wall.state.get("peer",false) and not owner and Time.get_ticks_msec()<cutoff:
		await create_timer(.5).timeout
		await wall.refresh()
	var slot := 0 if owner==wall.state.get("left") else 1
	if wall.state.get("peer",false)==owner or (wall.state.get("own") is String)!=owner or not wall.snapshots[slot] or wall.snapshots[1-slot]:
		fail("photo reference followed wrong seat")
		return
	if not owner and not g.album.file_list.is_empty():
		fail("private metadata crossed")
		return
	print("PASS room print, role switch and no private metadata, owner=",owner)

# A real receipt is generated by the isolated fixture, after the same begin
# event as a normal shift. Full movement and payment are in tests/voyage.
func island():
	if OS.get_environment("CH_TEST_WALL")!="loopback" or not g.cloud.Service.URL.begins_with("http://127.0.0.1:"):
		fail("island fixture expects a local store")
		return
	var v = g.life.voyage
	var last := "--check-house" in args
	var coast = load("res://village/islet.gd")
	var plan = load("res://home/beach_plan.gd")
	if g.life.edition!=20:
		fail("outdated store")
		return
	if host:
		for i in 2:
			var at: Vector2 = coast.COTTAGE+Vector2(11.97,0.) if i else coast.COTTAGE+Vector2(0,12.16)
			g.players[i].position = Vector3(at.x,.092,at.y)
			g.players[i].force_update_transform()
	if not last and not swap:
		if host:
			g.life.ask("isle/build/0")
			if v.built():
				fail("house before work")
				return
			g.book.begin(64)
			if not g.book.record(1,-1,64,970.):
				fail("island payment")
				return
			g.sync_book()
			await wait_until(func():return g.cloud.confirmed==1 and g.cloud.queue.is_empty(),"payment stored")
			g.life.ask("isle/build/0")
			g.life.ask("isle/build/0")
		else:
			await wait_until(func():return v.can_build(1) and v.revision()==1 and v.house.built,"access for guest")
			g.life.ask("isle/sample/1")
			g.life.ask("isle/sample/1")
			g.life.ask("isle/erase/1/3")
		# A single link.poll() can apply two revisions. The host sees
		# revision 2 before painting. The guest needs the exact same
		# furniture at revision 3, whether or not frame 2 was drawn.
		await wait_until(func():return v.revision()>=2,"at least one placement")
		var first_seen: int = v.revision()
		var template_rev := 2 if host else 3
		await wait_until(func():return v.revision()==template_rev and v.house.bodies.size()==12,"template and roof")
		var colors: Array = plan.BASE.duplicate()
		if not host: colors[0] = 5
		if v.info().r!=plan.SAMPLE or v.info().skin!=colors:
			fail("wrong cottage template or roof")
			return
		for row in plan.SAMPLE:
			if not v.house.bodies.has(row[0]):
				fail("missing cottage mesh")
				return
		print("PASS exact template 12 positions, revision ",v.revision()," roof ",colors[0]," first observed ",first_seen)
		if host:
			g.life.ask("isle/paint/2/0/5")
			g.life.ask("isle/erase/2/3")
		else:
			g.life.ask("isle/erase/3/7")
			g.life.ask("isle/undo/3")
		await wait_until(func():return v.revision()==4 and v.house.bodies.size()==11,"erase exactly one")
		var remaining: Array = plan.SAMPLE.duplicate(true)
		remaining.remove_at(plan.index_of(remaining,7))
		colors[0] = 5
		if v.info().r!=remaining or v.info().skin!=colors or v.house.bodies.has(7) or not v.house.bodies.has(3):
			fail("stale erase or undo affected cottage")
			return
		if host:
			for p in 2:
				var beach: Vector2 = coast.SHELLS[5*p]
				g.players[p].position = Vector3(beach.x,.091,beach.y)
				g.players[p].force_update_transform()
		await wait_until(func():return v.day.choose(g.my)==10+5*g.my,"assigned beaches")
		g.life.intercept("grab")
		g.life.intercept("grab")
		await wait_until(func():return v.flags()==2144 and v.day.shell_count()==2,"two shell saves")
	elif swap:
		await wait_until(func():return v.revision()==4 and v.flags()==2144 and v.house.bodies.size()==11,"loaded after changing host")
		if plan.index_of(v.info().r,7)>=0 or v.info().skin[0]!=5 or not v.house.bodies.has(3):
			fail("house save mismatch")
			return
		if host:
			await wait_until(func():return g.life.cursor[1]==Vector2(50,37),"other person saw old plan")
			g.life.ask("isle/put/4/7/35/3/6")
		else:
			g.life.ask("pin/route/200/148")
			await wait_until(func():return v.revision()==5,"filled empty slot")
			g.life.ask("isle/paint/5/1/3")
			g.life.ask("isle/erase/5/7")
	if last or swap:
		await wait_until(func():return v.revision()==6 and v.house.bodies.size()==12,"remodelled both times")
		if v.info().r.back()!=[7,35,3,6] or v.info().skin!=[5,3,6,4,1] or v.flags()!=2144:
			fail("lost furnishings")
			return
	await wait_until(func():return g.book.data.cash==7100 and g.book.data.rows.size()==1,"one salary")
	if int(g.book.data.rows[0][1])!=int(not swap):
		fail("account actor changed")
		return
	if host: await wait_until(func():return g.cloud.queue.is_empty(),"save and inspect")
	print("PASS cottage validation ",v.revision()," ",v.flags()," ",v.house.bodies.size())

func star_migration():
	if OS.get_environment("CH_TEST_WALL")!="loopback" or not g.cloud.Service.URL.begins_with("http://127.0.0.1:"):
		return fail("upgrade must be isolated")
	var enabled := not "--before-star" in args
	await wait_until(func():return g.book.data.cash==2535 and g.calendar.seconds>=1899 and (host or g.life.accepted>=0),"4.0 wallet")
	if g.life.starlight!=enabled or not g.life.extended or 1 not in g.book.data.owned or g.book.data.rows.size()!=2:
		return fail("4.0 permissions, vehicle or balance")
	var ui = g.life.journal
	var r = g.life.rail
	if not enabled:
		ui.open()
		for k in range(ui.STAR_LEAF,ui.tabs.size()):
			ui.select(k)
			if not "저장 서버" in ui.blurb.text or ui.records.size()!=1: return fail("4.0 server exposes page "+str(k))
		ui.close()
		if host: r.request("touch/1/0")
		if g.life.state().has("rail"): return fail("4.0 unexpected rail")
	else:
		if host and "--after-star" in args:
			var pos: Vector2 = r.contact(1,0)+Vector2(0,.62)
			var p = g.players[0]
			p.position = r.world(pos,.205)-g.road_origin()
			p.velocity = Vector3.ZERO
			p.force_update_transform()
			r.request("touch/1/0")
		await wait_until(func():return r.rev()==1 and r.sheet().bar==1,"new visit after migration")
		if host: await wait_until(func():return g.cloud.queue.is_empty(),"crossing saved")
	print("PASS upgrade check 4 to 5 ",g.my," storage ",enabled," ledger ",g.book.data.rows.size())

# Only invoked on the isolated copy. See tests/valley_upgrade.py.
func migration():
	if OS.get_environment("CH_TEST_WALL")!="loopback" or not g.cloud.Service.URL.begins_with("http://127.0.0.1:"):
		fail("migration rehearsal requires local storage")
		return
	var enabled := not "--before-upgrade" in args
	var district = g.life.commons
	await wait_until(func():return g.book.data.cash==2535 and g.calendar.seconds>=1899 and (host or g.life.accepted>=0),"migrated wallet")
	if g.life.extended!=enabled or 1 not in g.book.data.owned or g.book.data.rows.size()!=2:
		fail("wrong server capabilities or inventory")
		return
	if not enabled:
		var ui = g.life.journal
		ui.open()
		for k in range(ui.FIRST_LEAF,ui.tabs.size()):
			ui.select(k)
			if not "저장 서버" in ui.blurb.text or ui.records.size()!=1:
				fail("old server must disable page "+str(k))
				return
		ui.close()
		if not g.life.haul.units.is_empty():
			fail("spawned freight without storage")
			return
		print("PASS 3.0 server keeps the original town and disables unsupported actions")
		return
	if host and "--after-upgrade" in args:
		await wait_until(func():return district.picked(0),"plot selection")
		var p = g.players[0]
		p.position = district.door(0)*district.C.BOARD+Vector3.UP*.1-g.road_origin()
		p.velocity = Vector3.ZERO
		p.force_update_transform()
		district.request(district.click_tag("start",0))
	await wait_until(func():return district.book().work[0]==0 and g.life.haul.body(39)!=null,"restoration work after upgrade")
	if host: await wait_until(func():return g.cloud.queue.is_empty(),"sync restoration")
	print("PASS migrated work at same neighbourhood ",g.my," revision ",district.rev())
