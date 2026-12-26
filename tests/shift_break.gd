extends RefCounted
## Break the older workshop scripts at a real milestone. Do not change
## the job totals, completion flags, crew positions, clock or receipts.
static func resume(g) -> bool:
	var id: int = g.job
	var work: int = g.work_done
	var when: float = g.elapsed
	var panes: int = g.route.shattered if g.route else 0
	var contents: Array = g.held.duplicate()
	if work<=0 or g.finished or not g.book.data.rows.is_empty(): return false
	var file: String = g.book.path
	g.started = true
	for k in 2: g.decide(k,"vote6")
	if g.job!=g.Job.HOME: return false
	g.book = g.Wallet.new()
	g.book.path = file
	g.book.load_book()
	g.shifts = g.Shifts.new()
	g.shifts.refresh(g)
	if not g.shifts.cards.has(id): return false
	for k in 2: g.decide(k,"vote"+str(g.Shifts.RESUME+id))
	if g.job!=id or g.work_done!=work or g.finished or not g.book.data.rows.is_empty(): return false
	if absf(g.elapsed-when)>.02 or contents!=g.held or (g.route and panes!=g.route.shattered): return false
	if g.moving_job():
		g.visit.fleet.clear()
		g.visit.prepare_fleet(g)
		if g.truck.visible: return false
	print("RESUMED ",id," ",work," at ",when," s")
	return true
