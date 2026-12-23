extends "res://tests/live_village.gd"
## A guest buys and controls a digger while the host takes out a ladder truck.
## The two actual games use separate viewports and share one isolated save.
func step(g,p: int,dt: float,send: Callable) -> bool:
	g.motion[p] = Vector2.ZERO
	age += dt
	if phase==16:
		return age>1.6-0.81*p
	if g.job!=41 or not g.site or (p==1 and g.target.is_empty()):
		return false
	var s = g.site
	var machine = s.rigs[8+1-p]
	var desk = g.motor_desk
	if age>12:
		print("FAIL garage phase ",phase," side ",p," pos ",g.players[p].position," wallet ",g.book.data.cash," revisions ",s.revisions," desk ",desk.menu.visible," status ",desk.status.text," kind ",machine.kind," operator ",machine.pilot," head ",machine.height," reach ",machine.reach," curl ",machine.tilt)
		g.get_tree().quit(1)
		return false
	match phase:
		0:
			if age<0.6:
				return false
			if p==0 and g.book.path.get_file().begins_with("test_"):
				# Cross sunset while both purchase confirmations are in transit.
				g.calendar.restore(g.calendar.DAY-1.25)
				g.calendar.transmit(g)
				g.book.record(0,-1,3)
				g.book.record(1,-1,7)
				g.sync_book()
				g.players[0].position = Vector3(-107.86,0.04,105.8)
				g.players[1].position = Vector3(-109.28,0.04,105.8)
			advance(1)
		1:
			# A relay may deliver the starting wallet and the other player's
			# confirmed sale before the same frame. Both are valid opens.
			var already_sold: bool = s.revisions[p]==1 and g.book.data.cash==4250-s.Fleet.PRICES[13 if p else 4]
			if (g.book.data.cash==4250 or already_sold) and s.near_desk(p):
				if age<0.41:
					return false
				click(g)
				advance(2)
		2:
			if not desk.menu.visible or age<0.22:
				return false
			click(g,Vector2(326,198) if p else Vector2(176,270))
			advance(3)
		3:
			if desk.pick==(4 if p else 13) and age>0.21:
				click(g,desk.swatches[6 if p else 7].get_global_rect().get_center())
				advance(10)
		10:
			if age>0.18 and desk.selection==(6 if p else 7):
				click(g,Vector2(853 if p else 1059,512))
				advance(4)
		4:
			if desk.bay==1-p and age>0.32:
				click(g,Vector2(973,612))
				advance(5)
		5:
			if machine.kind==(4 if p else 13) and s.revisions==[1,1] and g.book.data.cash==900 and desk.pending==0 and s.rigs[8].finish_id==6 and s.rigs[9].finish_id==7:
				print("PASS 2PC shared blue digger and lilac ladder")
				desk.close()
				advance(6)
		6:
			if walk(g,-111.82 if p else -105.31,114.5,0.28):
				send.call("ride")
				advance(7)
		7:
			if machine.pilot==p and g.seat==[true,true]:
				send.call("strap")
				if p:
					send.call("punch")
				advance(8)
		8:
			if machine.operating and (not p or machine.magnetic):
				if p and machine.tilt<0.686:
					g.acting[p] = true
					g.motion[p] = Vector2(0.61,-0.765)
				elif not p and machine.height<0.62:
					g.motion[p] = Vector2.UP
				else:
					g.acting[p] = false
					advance(9)
		9:
			if g.calendar.night() and (p==0 or g.calendar.synced) and s.rigs[8].tilt>=0.63 and s.rigs[8].reach>4.65 and s.rigs[9].height>=0.58 and g.book.data.rows.size()==4:
				print("Calendar ",p," ",g.calendar.date_text()," night ",g.calendar.countdown())
				print("Shared garage ",p," balance ",g.book.data.cash," height ",s.rigs[9].height," bucket ",s.rigs[8].tilt," ",g.quality)
				advance(16)
	return false
