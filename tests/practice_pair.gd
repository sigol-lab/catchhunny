extends SceneTree
## Exercise the separate no-account launcher against a loopback invitation.
## This script runs in an isolated copy of the actual playable Windows zip.
const Game = preload("res://yard.gd")
const D = preload("res://village/directory.gd")
const O = preload("res://home/outfit.gd")
var g := Game.new()
var args := OS.get_cmdline_user_args()
var host := "--host" in args
var comeback := "--returning" in args
var clean := "--new-town" in args
var ticket := OS.get_environment("CH_TEST_INVITE")
var count := 0
var ended := false

func _initialize():
	if not "--qa-duo" in args or not ticket.is_absolute_path() or not g.duo_practice or g.test or DisplayServer.get_name()!="headless":
		quit(1)
		return
	call_deferred("start")

func fail(note: String):
	if ended: return
	ended = true
	print("FAIL duo ",note," host=",host," ret=",comeback," cash=",g.book.data.cash," job=",g.job," connected=",g.online," count=",count," pins=",g.roster.pins," help=",g.info.text)
	quit(1)

func expect(condition: Callable,note: String,wait:=36.):
	var timeout := Time.get_ticks_msec()+int(wait*1000.)
	while not condition.call():
		if Time.get_ticks_msec()>timeout:
			fail(note)
			await process_frame
			return
		await process_frame

func publish():
	if not g.room_code.begins_with("DUO-") or g.cloud:
		fail("production setup")
		return
	count += 1
	var f := FileAccess.open(ticket,FileAccess.WRITE)
	f.store_string(g.room_code)
	f.close()

func offer(id: int):
	if not g.talk_here():
		fail("resident "+str(id))
		return
	for i in 32:
		if g.dialogue.job==id: break
		g.dialogue.cycle()
	if g.dialogue.job!=id:
		fail("contract list")
		return
	g.dialogue.take()

func start():
	root.add_child(g)
	if g.solo or g.cloud or g.album.remote or not g.book.memory_only or g.album.folder!="user://duo_albums" or g.album.picture_path!="user://duo_picture.txt" or not g.menu.visible:
		fail("unisolated menu")
		return
	if host:
		g.invitation_ready.connect(publish)
		g.waiting_again.connect(publish)
		g.connecting(true,"127.0.0.1")
	else:
		var invite := FileAccess.get_file_as_string(ticket)
		if not invite.begins_with("DUO-"):
			fail("wrong type")
			return
		if not comeback and not clean:
			g.code_field.text = invite.trim_prefix("DUO-")
			g.join_game()
			await expect(func():return not g.started and g.menu.visible and g.info.text.contains("DuoTest"),"reject ordinary invitation")
			if g.online or g.album.remote or g.cloud:
				fail("connected to a normal game")
				return
			print("PASS duo rejected an ordinary invitation")
		g.code_field.text = invite.to_lower()
		g.join_game()
	await expect(func():return g.online and g.hud.visible and g.book.data.rows.size()>0 and g.life.stage_id>0,"first packet")
	if not g.book.memory_only or not g.duo_practice or g.album.remote or g.book.cloud or g.cloud or not g.book.data.rows.back()[2].contains("연습"):
		fail("ledger not isolated")
		return
	if not comeback:
		if g.book.data.cash!=100000 or g.book.data.rows.size()!=1 or g.job!=41 or g.street().ticket!=-1 or g.roster.second or g.book.data.owned:
			fail("dirty practice money")
			return
	if clean:
		print("PASS duo fresh town 100000 duty-free start")
		await stop()
		return
	if not comeback:
		if host:
			for p in 2:
				var n = g.street().residents[D.resident(63+p)]
				g.players[p].global_position = n.global_position+Vector3.BACK*1.47
				g.players[p].velocity = Vector3.ZERO
				g.players[p].force_update_transform()
			await expect(func():return g.book.data.cash==99910 and g.street().nearby_resident(0)==D.resident(63),"guest payment")
			offer(63)
		else:
			await expect(func():return g.street().nearby_resident(1)==D.resident(64),"guest by resident")
			g.request("buy1")
			g.request("buy1")
			await expect(func():return g.street().ticket==63,"host wind farm")
			offer(64)
		await expect(func():return g.roster.second and g.roster.pins==[63,64] and g.roster.second.street().ticket==64,"both jobs")
		if host:
			for p in 2:
				var u = g if not p else g.roster.second
				var point: Vector3 = u.street().scenery.to_global(u.street().check_in()-Vector3.BACK*.53)
				for other in [g,g.roster.second]:
					other.players[p].global_position = point
					other.players[p].velocity = Vector3.ZERO
					other.players[p].force_update_transform()
	await expect(func():return g.job==63 and g.roster.second and g.roster.second.job==64 and g.current(1).job==64,"walk through both check-ins")
	if not host and not comeback:
		g.life.ask("pin/route/20/96")
		await expect(func():return g.life.cursor[1]==Vector2(5.,24.),"first step")
		print("PASS duo guest first pair of jobs")
		await stop()
		return
	if host:
		await expect(func():return count==2 and g.online,"reconnect with two sites",72.)
	if g.roster.pins!=[63,64] or g.book.data.cash!=99910 or g.book.data.rows.size()!=2 or g.book.data.owned!=[1] or g.book.data.rows.front()[1]!=1:
		fail("wallet or assignment")
		return
	if await g.outfits.equip(g,g.my,O.SETS[g.my])!="session":
		fail("saved account")
		return
	await expect(func():return g.outfits.worn==[O.SETS[0],O.SETS[1]],"wardrobe on each site")
	print("PASS duo simultaneous 63 and 64, repeated purchase, 99910 coins and matching outfits on rejoin")
	await stop()

func stop():
	if host: await expect(func():return not g.online,"guest departure")
	else: await create_timer(.6).timeout
	g.leave_room()
	await process_frame
	if g.online or g.started or not g.menu.visible or not g.book.memory_only or not g.book.data.rows.is_empty() or g.book.data.cash!=0 or g.outfits.mine!=O.PLAIN:
		fail("reset when leaving")
		return
	print("PASS duo return to empty lobby")
	quit()
