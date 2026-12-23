extends "res://tests/road_showcase.gd"
## No repositioning, timers skipped or credits injected. Both users use
## the same physical trip and delivery inputs as the live two-PC test.
const Driver = preload("res://tests/live_delivery.gd")
var drivers := [Driver.new(),Driver.new()]

func step():
	if stop:
		return
	if not arrival and (g.job==41 or (g.street_plot and not g.street().supplied())):
		controls()
	else:
		if not arrival:
			arrival = total
			for pilot in drivers:
				pilot.advance(23)
		for p in 2:
			g.my = p
			drivers[p].step(g,p,DELTA,func(key):g.decide(p,key))
			g.my = 0
		if drivers[0].phase==16 and drivers[1].phase==16:
			stop = true
			var saved := g.Wallet.new()
			saved.path = g.book.path
			saved.load_book()
			if saved.data.cash!=drivers[0].earnings or drivers[0].earnings<=360 or saved.data.rows.size()!=1 or saved.data.has("outbound") or saved.data.has("visit"):
				fail("ledger or ticket")
				return
			print("PASS uninterrupted route from proposal through shared delivery to the same street and saved payment in ",total," ticks")
			complete()
			return
	g.tick(DELTA)
	present_trip()
	total += 1
	if total>12000:
		fail("timeout")

func present_trip():
	if total%4==0:
		g.animate(DELTA*4)
	g.dialogue.update()

func complete():
	quit()
