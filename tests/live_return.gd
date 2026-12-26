extends "res://tests/live_village.gd"
## Two visits to Doto. One shared purchase, retained street on host,
## leave and rejoin indoors, then reuse the street prepared at entry.
var old_street := 0
var in_lane := false
const PARK := Vector3(-61,0,-15)
const ID := 2

func packed(s) -> bool:
	return s and s.rigs[ID].position.distance_to(PARK)<.28 and s.state[0]==s.CARGO and s.state[1]==s.CARGO and s.owner_id[0]==ID and s.owner_id[1]==ID

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	g.motion[p] = Vector2.ZERO
	if phase==16: return age>1.76-.84*p
	if age>8. and not index:
		index = 1
		print("Doto progress ",[phase,p,visit,g.job,g.votes,g.players[p].position,g.players[1-p].position,in_lane,sent,g.board.visible,g.dialogue.job,g.home.layout.rev,g.site.nearby_resident(p) if g.site and g.job==41 else -1])
	if age>20:
		print("FAIL Doto ",[phase,p,visit,g.job,g.votes,g.book.data.cash,g.home.layout.rev,g.players[p].position,g.dialogue.job,g.dialogue.pending,g.board.visible,g.planner.active,returning,old_street])
		g.get_tree().quit(1)
		return false
	if p and g.target.is_empty(): return false
	match phase:
		0:
			if returning:
				if g.job==6 and g.home.layout.rev==1 and g.book.data.cash==1915 and g.book.data.rows.size()==2 and g.visit.resting_town and not g.visit.resting_town.visible and age>.7:
					old_street = g.visit.resting_town.get_instance_id()
					visit = 1
					print("PASS 2PC guest rejoined indoors, one purchase")
					advance(5)
				return false
			if g.job!=41: return false
			if p==0 and not sent and g.book.path.get_file().begins_with("test_"):
				var car = g.site.rigs[ID]
				car.transform = Transform3D(Basis.IDENTITY,PARK)
				car.target_pose = car.transform
				car.update_gear()
				car.contacts.sync_guard()
				g.Space.place_vehicle(car)
				for i in 2: g.site.mount_item(car,i,i)
				g.site.settling.clear()
				g.site.follow_cargo()
				g.book.record(0,-1,3)
				g.sync_book()
				sent = true
			if g.book.data.cash==2100 and packed(g.site) and age>.65:
				old_street = g.site.get_instance_id()
				advance(1)
		1:
			if p!=visit and visit==1 and not sent and not g.board.visible and g.job==41:
				walk(g,-13.61,4.81)
			if p==visit and not sent:
				if not in_lane:
					in_lane = walk(g,-10.88,5.25,.14)
				elif g.job==41 and (walk(g,-10.88,1.15) or g.site.nearby_resident(p)==1 and g.players[p].position.z<1.94):
					g.motion[p] = Vector2.ZERO
					if g.talk_here() and g.dialogue.job==6:
						g.dialogue.accept()
						sent = true
			elif p!=visit and not sent and g.dialogue.from_partner and g.dialogue.job==6:
				g.dialogue.accept()
				sent = true
			if g.job==6:
				var cache = g.visit.resting_town
				if not packed(cache) or cache.visible or cache.get_instance_id()!=old_street:
					print("FAIL street changed indoors ",p)
					g.get_tree().quit(1)
					return false
				advance(2)
		2:
			if age<.62 or g.job!=6: return false
			if visit==0:
				if p:
					g.planner.open()
					g.planner.choose(0)
					g.planner.dye(1)
					g.planner.pointer = g.cam.unproject_position(Vector3(4,.085,3.25))
					g.planner.place()
				advance(3)
			elif g.home.layout.rev==1 and g.book.data.cash==1915:
				if p and rejoin:
					print("PASS 2PC guest left inside furnished house")
					advance(16)
				else:
					advance(5)
		3:
			if g.home.layout.rev==1 and g.book.data.cash==1915 and g.book.data.rows[0][1]==1:
				if p: g.planner.close()
				advance(5)
		5:
			if p==1 and not sent and age>.4:
				g.dialogue.task()
				g.dialogue.accept()
				sent = true
			elif not p and not sent and g.dialogue.from_partner and g.dialogue.job==41:
				g.dialogue.accept()
				sent = true
			if g.job==41:
				advance(6)
		6:
			if not packed(g.site) or age<.72 or g.seat.has(true) or g.visit.resting_town or g.home.space.visible:
				return false
			if old_street and g.site.get_instance_id()!=old_street:
				print("FAIL rebuilt street ",p)
				g.get_tree().quit(1)
				return false
			if g.home.layout.rev==1 and g.book.data.cash==1915 and g.book.data.rows.size()==2:
				visit += 1
				if visit==1:
					advance(1)
				else:
					if p: send.call("gentle")
					advance(7)
		7:
			if g.playtime.gentle[1] and packed(g.site):
				print("PASS 2PC Doto twice, one receipt and two retained boxes ",p)
				advance(16)
	return false
