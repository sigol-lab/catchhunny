extends "res://tests/two_jobs.gd"
## Simulate the last two controls on two separate plots. tools/finish_together.py
## generates both saves at the end of complete, continuous traversal tests.
## Approach fixtures only. Neither progress nor the two payouts are assigned.
var order := ""
var fan_id := 0
var light_id := 1
var fan
var light
var receipts := {}

func reset_world():
	g.started = false
	g.free()
	peer.free()
	view.free()
	g = Game.new()
	peer = Game.new()
	view = SubViewport.new()
	join()
	await boot()
	await step(2)

func fresh_prior() -> Dictionary:
	return {"cash":0,"owned":[],"rows":[],"shifts":{}}

func begin_payments() -> bool:
	return true

func commit_payments() -> bool:
	return true

func prepare() -> bool:
	var token := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--order="): order = arg.trim_prefix("--order=")
		if arg.begins_with("--prepare-last="): token = arg.trim_prefix("--prepare-last=")
	if not RegEx.create_from_string("^[a-z0-9_]{8,32}$").search(token): return false
	if order not in ["direct","swapped","restart","swapped-restart"]: return false
	if order.begins_with("swapped"):
		fan_id = 1
		light_id = 0
	var prior := fresh_prior()
	if not prior.has("shifts"): return false
	for n in [60,64]:
		var save = JSON.parse_string(FileAccess.get_file_as_string("res://.tests/last-%s/%d.json"%[token,n]))
		if not save is Dictionary: return false
		prior.shifts[str(n)] = save
	var out := FileAccess.open(file,FileAccess.WRITE)
	if not out: return false
	out.store_string(JSON.stringify(prior))
	out.close()
	return true

func both_valid() -> bool:
	fan = g if fan_id==0 else b
	light = b if fan_id==0 else g
	if not check(fan and light and fan.job==60 and light.job==64 and g.roster.side==[false,true],"independent plots"): return false
	if not check(fan.site.completed==fan.site.total-3 and light.site.completed==light.site.total-1 and light.site.found==3,"resume both loads"): return false
	return check(g.book.data.rows.is_empty() and g.book.data.cash==0,"no advance payments")

func receipts_valid() -> bool:
	var rows: Array = g.book.data.rows
	if not check(rows.size()==2 and g.book.data.cash==receipts[60]+receipts[64],"two deposits"): return false
	var seen := {}
	var balance := 0
	for i in [1,0]:
		var r: Array = rows[i]
		var n := 60 if r[2].begins_with(g.Atlas.TITLE[60]) else 64
		balance += receipts[n]
		if not check(not seen.has(n) and r[2].begins_with(g.Atlas.TITLE[n]) and r[1]==(fan_id if n==60 else light_id) and r[3]==receipts[n] and r[4]==balance,"author and running balance "+str(r)): return false
		seen[n] = true
	var packet := {"cash":balance,"owned":[],"rows":rows,"start":0,"last":true,"count":2}
	peer.on_packet("L",JSON.stringify(packet).to_utf8_buffer())
	if not check(peer.book.data.cash==balance and peer.book.data.rows==rows,"both books agree"): return false
	return check(g.book.data.get("shifts",{}).is_empty() and g.shifts.cards.is_empty(),"no resumable paid shifts")

func finish_pair():
	if not await begin_payments(): return
	g.shifts.refresh(g)
	if not check(g.shifts.cards.has(60) and g.shifts.cards.has(64),"two real resume offers"): return
	take(0,160 if not fan_id else 164)
	take(1,164 if not fan_id else 160)
	if not check(b and g.street().ticket>=100 and b.street().ticket>=100,"accept both resumes"): return
	await arrive(0,g)
	await arrive(1,b)
	if not both_valid(): return
	sync()
	if order.ends_with("restart"):
		if not check(g.shifts.save_current(g),"both open at exit"): return
		await reset_world()
		if not both_valid(): return
		sync()
	stand(fan_id,fan,fan.site.FAN+Vector3.BACK*1.57)
	stand(light_id,light,light.site.selector(2)+Vector3.BACK*1.38)
	await step(4)
	var lens = light.site
	for _i in 8:
		if posmod(lens.aims[2]+1,8)==lens.TURNS[2]: break
		var old: int = lens.aims[2]
		g.decide(light_id,"grab")
		await step(36)
		if not check(lens.aims[2]==(old+1)%8,"rotate with a click"): return
	if not check(lens.found==3 and lens.phase[2]==0. and not fan.site.running,"machines not ready"): return
	g.decide(fan_id,"grab")
	if not check(fan.site.running,"fan switch"): return
	# Fan takes 190 ticks. Last lens rotates 18 ticks and locks after
	# 72 ticks in alignment, including the first matching frame.
	var delay := 101
	await step(delay)
	g.decide(light_id,"grab")
	var a := 0
	var c := 0
	for i in range(1,126):
		await step(1)
		if fan.finished and not a: a = i+delay
		if light.finished and not c: c = i+delay
		if a and c: break
	print("Ticks ",a," ",c," receipts ",g.book.data.rows," errors ",g.save_error," ",b.save_error)
	if not check(a>0 and a==c and not g.save_error and not b.save_error,"both paid on one step"): return
	receipts = {60:g.Atlas.payment(60,fan.elapsed),64:g.Atlas.payment(64,light.elapsed)}
	if not await commit_payments(): return
	if not receipts_valid(): return
	sync()
	for i in 3:
		g.decide(i%2,"grab")
		await step(3)
	if not receipts_valid(): return
	if not check(g.shifts.save_current(g),"persist two deposits"): return
	await reset_world()
	g.shifts.refresh(g)
	if not receipts_valid(): return
	if not check(g.job==41 and (not b or b.job==41) and not g.book.data.has("visit") and not g.book.data.has("side") and not g.book.data.has("crew"),"no duplicate after closing"): return
	if not errors: print("PASS two receipts in one step ",order," ",a," ",c," total ",g.book.data.cash)

func run():
	if not prepare():
		print("FAIL use tools/finish_together.py")
		quit(1)
		return
	join()
	await boot()
	await finish_pair()
	g.started = false
	g.free()
	peer.free()
	view.free()
	quit(int(errors>0 or receipts.is_empty()))
