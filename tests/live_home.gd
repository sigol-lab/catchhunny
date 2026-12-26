extends RefCounted
var phase := 0
var age := 0.0
var uid := 0
var fired := false

func change(next: int):
	phase = next
	age = 0.0
	fired = false

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	if age>14:
		print("Home stalled ",phase," peer ",p," revision ",g.home.layout.rev," balance ",g.book.data.cash," selected ",g.planner.selection)
		g.get_tree().quit(1)
		return false
	g.motion[p] = Vector2.ZERO
	match phase:
		0:
			if g.job!=6 or age<0.68:
				return false
			uid = g.home.layout.rows.size()+1
			if p==0 and g.book.path.get_file().begins_with("test_"):
				g.book.record(0,-1,3)
				g.sync_book()
			change(1)
		1:
			if g.book.data.cash==2100:
				if p==1:
					g.planner.open()
					g.planner.choose(0)
					g.planner.dye(1)
					g.planner.pointer = g.cam.unproject_position(Vector3(4,0.085,3.25))
					g.planner.place()
				change(2)
		2:
			if g.home.layout.rev>=1 and g.book.data.cash==1915 and g.book.data.rows[0][1]==1:
				if p==1:
					g.planner.close()
				if p==0 and age>0.9:
					send.call("home/set,%d,0,275,325,6,2,1,1"%uid)
					change(3)
				elif p==1:
					change(3)
		3:
			if g.home.layout.rev>=2:
				if p==1:
					send.call("home/set,%d,0,325,725,0,0,1,1"%uid)
					send.call("strap")
				change(4)
		4:
			if g.home.layout.rev==3 and g.home.layout.night and g.home.layout.rows.back()[2]==275:
				send.call("vote3")
				change(5)
		5:
			if g.job==3 and age>0.92:
				send.call("vote6")
				change(6)
		6:
			if g.job==6 and g.home.space and g.home.space.pieces.has(uid):
				if g.home.layout.rev==3 and g.book.data.cash==1915 and g.home.space.night:
					g.planner.open()
					g.planner.show_lots()
					# Use the replicated play preference as a persistent handshake.
					# Invitations now intentionally interrupt the other player's editor.
					# Never rely on the other peer seeing a one-frame intermediate revision.
					if p==0:
						send.call("gentle")
					change(7)
		7:
			if p==1 and g.playtime.gentle[0] and g.planner.survey.visible and not fired:
				fired = true
				g.planner.purchase()
			if g.home.layout.rev==4 and g.book.data.cash==665 and g.home.layout.wings==1 and not g.planner.survey.visible:
				if p==0:
					send.call("home/expand,1,3")
					send.call("gentle")
				elif not g.planner.pending and not g.playtime.gentle[0] and g.planner.active:
					g.planner.choose(0)
					g.planner.pointer = g.cam.unproject_position(Vector3(2,0.085,-13))
					g.planner.place()
				else:
					return false
				change(8)
		8:
			if g.home.layout.rev==5 and g.book.data.cash==480 and g.home.space.pieces.has(uid+1):
				if g.home.layout.rows.back()[3]== -1300 and g.bounds.position.y== -18.5 and g.book.data.rows[1][1]==1:
					g.planner.close()
					send.call("vote3")
					change(9)
		9:
			if g.job==3 and age>0.50:
				send.call("vote6")
				change(10)
		10:
			if g.job==6 and g.home.layout.rev==5 and g.home.space.pieces.has(uid+1) and g.book.data.cash==480:
				if not g.home.compact:
					print("FAIL no incremental home updates on peer ",p)
					g.get_tree().quit(1)
					return false
				print("Expansion confirmed on peer ",p," rev ",g.home.layout.rev," cash ",g.book.data.cash)
				change(16)
		16:
			return age>1.06-0.45*p
	return false
