extends RefCounted
## Rebuild the game and deserialize just the wallet. No actors, machines,
## labels, input history or in-memory flags survive the interruption.
static func reopen(t,stage: String,j: int) -> bool:
	var g = t.g
	var n: int = g.job
	var before: int = g.work_done
	var elapsed: float = g.elapsed
	var hands = t.s.hand.duplicate()
	var fixed = t.s.state.duplicate()
	var receipt := [g.book.data.cash,g.book.data.rows.size()]
	var pts := [g.players[0].position,g.players[1].position]
	var at: Vector3 = t.s.goods[j].position
	if g.my!=0 or not g.started or g.finished or not g.street_plot or not g.book.memory_only or g.cloud or g.link.active:
		t.check(false,"invalid practice interruption")
		return false
	if not g.shifts.save_current(g) or not g.book.data.has("visit") or not g.book.data.get("shifts",{}).has(str(n)):
		t.check(false,"missing street or work snapshot")
		return false
	var payload := JSON.stringify(g.book.data)
	g.started = false
	g.sound.stop_all()
	g.free()
	t.g = t.Game.new()
	await t.town()
	g = t.g
	g.album.enabled = false
	g.solo.assist = false
	g.online = false
	if not g.book.restore(JSON.parse_string(payload)):
		t.check(false,"new wallet rejected the serialized game")
		return false
	g.shifts = g.Shifts.new()
	g.configure_work(g.Job.VILLAGE,true)
	if not g.shifts.restore_outbound(g) or g.job!=n or not g.street_plot or g.street().job_id()!=n:
		t.check(false,"failed to rebuild job "+str(n))
		return false
	g.start_play()
	t.s = g.site
	if t.s.hand!=hands or t.s.state!=fixed or g.work_done!=before or g.finished or absf(g.elapsed-elapsed)>.021:
		print("Before ",hands," ",fixed," tally ",before," seconds ",elapsed)
		print("After ",t.s.hand," ",t.s.state," tally ",g.work_done," seconds ",g.elapsed)
		t.check(false,"changed work or grips on "+stage)
		return false
	if [g.book.data.cash,g.book.data.rows.size()]!=receipt or g.street().supplied() or g.link.active or g.cloud:
		t.check(false,"award or equipment changed across "+stage)
		return false
	var drift := 0.
	for p in 2:
		drift = maxf(drift,g.players[p].position.distance_to(pts[p]))
	var delta: float = t.s.goods[j].position.distance_to(at)
	if drift>.052 or delta>.267:
		print("Actors ",pts," -> ",g.players[0].position," ",g.players[1].position," object ",at," -> ",t.s.goods[j].position)
		t.check(false,"position jump "+str([drift,delta]))
		return false
	print("Rebuilt ",n," ",stage," item ",j," hands ",hands," tally ",before," rows ",receipt[1]," shift ",elapsed," drift ",drift," load ",delta)
	return true
