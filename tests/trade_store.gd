extends "res://tests/contract_play.gd"
## Offline half of tests/trade_store.py. Two runs in different instances
## read and write only ephemeral fixtures created by the isolated SQL test.
var out := {}
var restored := false

func take(n: int):
	if not await arrive(n,n%2): return
	var item := -1
	for j in s.goods.size():
		if s.heavy(j) and s.can_carry(0,j) and s.state[j] in [s.RACK,s.RESTING,s.LOOSE]:
			item = j
			break
	if item<0 or not await stage_hand(item): return
	var origin: Vector3 = s.goods[item].position
	var d := Vector2.DOWN if origin.z<0. or n in [57,58] else Vector2.UP
	for i in 32: await step(d*.58,d*.58)
	if not g.shifts.save_current(g) or not g.book.data.has("visit") or not g.book.data.get("shifts",{}).has(str(n)) or s.hand!=[item,item] or g.finished:
		check(false,"no open joint shift "+str(n))
		return
	var limit := Names.target_seconds(n)
	var seconds: int = [limit,limit+1,int(1.5*limit),int(1.5*limit)+1,2*limit,2*limit+1,-1][(n-50)%7]
	var p: Vector3 = s.goods[item].position
	out[str(n)] = {"visit":g.book.data.visit,"shifts":g.book.data.shifts,"item":item,"grips":s.grip_side,
		"at":[p.x,p.y,p.z],"seconds":seconds,"amount":Names.payment(n,seconds),"label":Names.TITLE[n]}
	print("Stored ",n," hands ",s.hand," value ",Names.payment(n,seconds))

func recover(n: int,row: Dictionary):
	if not g.shifts.restore_outbound(g) or g.job!=n or g.street().job_id()!=n or not g.street_plot:
		check(false,"missing site "+str(n))
		return
	g.start_play()
	s = g.site
	var j := int(row.item)
	var a: Array = row.at
	var grip: Array = row.grips
	var position := Vector3(a[0],a[1],a[2])
	check(s.hand==[j,j] and s.grip_side[0]==int(grip[0]) and s.grip_side[1]==int(grip[1]),"two handles "+str(n))
	check(s.goods[j].position.distance_to(position)<.1,"object placement "+str(n))
	check(g.book.data.rows.size()==n-50 and g.book.data.cash==int(row.balance) and not g.finished,"earlier transactions")
	var start: Vector3 = s.goods[j].position
	var d := Vector2.DOWN if start.z<0. or n in [57,58] else Vector2.UP
	for i in 42: await step(d*.6,d*.6)
	check(s.hand==[j,j] and s.goods[j].position.distance_to(start)>.074,"both can walk again "+str(n))
	await lay_down()
	check(s.hand==[-1,-1] and not g.finished and g.book.data.rows.size()==n-50,"no free payment "+str(n))
	print("Restored SQL ",n," released ",j," rows ",g.book.data.rows.size())

func start():
	var key0 := OS.get_environment("CH_QA_SHIFT_ID")
	var allowed := RegEx.create_from_string("^[a-z0-9_]{8,32}$")
	if not allowed.search(key0) or "--tour" not in OS.get_cmdline_user_args():
		check(false,"needs local temporary fixture")
		quit(1)
		return
	var prefix := "res://.tests/store-"+key0+"/"
	restored = "--restore" in OS.get_cmdline_user_args()
	var src = JSON.parse_string(FileAccess.get_file_as_string(prefix+("return.json" if restored else "initial.json")))
	if not src is Dictionary or src.is_empty():
		check(false,"missing temporary data")
		quit(1)
		return
	both_at_gate = true
	for n in range(50,65):
		if n!=50:
			g.started = false
			g.sound.stop_all()
			g.free()
			g = Game.new()
		await town()
		g.album.enabled = false
		g.solo.assist = false
		g.online = false
		var row: Dictionary = src[str(n)] if restored else src
		if not g.book.restore(row.data.duplicate(true)):
			check(false,"cannot load "+str(n))
			break
		g.calendar.restore(g.book.data.village_seconds)
		g.configure_work(g.Job.VILLAGE,true)
		if restored:
			await recover(n,row)
		else:
			g.start_play()
			await take(n)
			if not out.has(str(n)): check(false,"missing frame "+str(n))
		if errors: break
	if not restored and out.size()==15:
		var f := FileAccess.open(prefix+"holds.json",FileAccess.WRITE)
		f.store_string(JSON.stringify(out))
		f.close()
	await end("15 restored SQL visits released" if restored else "15 separate hand and street snapshots")
