extends "res://tests/live_village.gd"
## Host drives. The passenger releases the straps twice, tightens between
## manoeuvres, walks back and retrieves the original second box.
const START := Vector3(-61,0,-15)
var shifted := 0.
var stored := false
var caught := false

func straps(g,key: String,send: Callable):
	var action := "dash/%d/2/1/%s"%[g.round_id,key]
	send.call(action)
	send.call(action)
	sent = true

func step(g,p: int,dt: float,send: Callable) -> bool:
	age += dt
	g.motion[p] = Vector2.ZERO
	g.sprinting[p] = false
	if phase==16: return age>2.4-1.23*p
	if g.job!=g.Job.VILLAGE or not g.site or (p and g.target.is_empty()): return false
	var s = g.site
	var r = s.rigs[2]
	var b = s.goods[1]
	var straps_free: int = s.tie_down.free_count(r)
	if age>16.:
		print("FAIL bed side ",p," phase ",phase," seat ",g.seat," loose ",straps_free," state ",s.state.slice(0,2)," hand ",s.hand," car ",r.position," speed ",r.speed," box ",b.position," actor ",g.players[1].position," moved ",shifted)
		g.get_tree().quit(1)
		return false
	match phase:
		0:
			if p==0 and not sent and (g.book.memory_only or g.book.path.get_file().begins_with("test_")):
				r.transform = Transform3D(Basis.IDENTITY,START)
				r.target_pose = r.transform
				r.update_gear()
				r.contacts.sync_guard()
				g.Space.place_vehicle(r)
				for i in 2:
					s.mount_item(r,i,i)
					g.players[i].position = r.to_global(Vector3((i*2-1)*1.88,.08,r.spec[5]))
					g.players[i].force_update_transform()
				s.settling.clear()
				s.follow_cargo()
				sent = true
			if age>.73 and s.tie_down.count(r)==2 and absf(r.position.z-START.z)<.15:
				if p==0: send.call("ride")
				advance(1)
		1:
			if r.pilot==0:
				if p==1: send.call("ride")
				advance(2)
		2:
			if r.rider==1:
				if p==1 and not sent: straps(g,"loosen",send)
				if straps_free==2 and not s.lines[1].visible: advance(3)
		3:
			if p==0 and age<1.08: g.motion[0] = Vector2.UP
			var delta: Vector4 = s.tie_down.motion.get(1,Vector4.ZERO)
			shifted = maxf(shifted,delta.y)
			if shifted>.57 and absf(r.speed)<.06 and delta.y<.1:
				advance(4)
		4:
			if p==1 and not sent: straps(g,"secure",send)
			if s.lines[1].visible and s.tie_down.motion.is_empty():
				stored = true
				if p==0: send.call("strap")
				advance(5)
		5:
			if r.open and r.tail.rotation.x>1.32:
				if p==1 and not sent: straps(g,"loosen",send)
				if straps_free==2: advance(6)
		6:
			if s.state[0]==s.LOOSE and s.state[1]==s.LOOSE:
				advance(7)
			elif p==0: g.motion[0] = Vector2.UP
		7:
			if age>1.5 and absf(r.speed)<.05 and b.visible and b.position.y<.54:
				if g.seat[p] and not sent:
					send.call("ride")
					sent = true
				if not g.seat.has(true): advance(8)
		8:
			if p==1 and not sent and walk(g,b.position.x+1.04,b.position.z,.36):
				send.call("grab")
				sent = true
			if s.hand[1]==1: advance(9)
		9:
			if s.hand[1]==1 and age>.92 and b.visible and b.position.distance_to(g.players[1].position)<2.4 and not s.lines[1].visible:
				caught = true
				print("Bed ",p," shift ",shifted," hand ",s.hand," box ",b.position," actor ",g.players[1].position)
				advance(16)
	return false
