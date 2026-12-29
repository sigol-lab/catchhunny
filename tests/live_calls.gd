extends RefCounted
var traced := -1
var since := .0
var sent_at := -3.
## A request outstanding before reconnect cannot be replayed by a fresh peer.
func before_return(g):
	g.life.ask("call/3")

func step(g,_dt: float) -> bool:
	var r = g.life.radio
	if traced!=g.step_id:
		traced = g.step_id
		since = g.marker
		print("Receipt 41 phase ",g.my,"/",traced," serial ",g.life.accepted," requests ",g.life.last_request," rows ",r.rows())
	if g.marker-since>8. and traced>=0 and g.my==1: g.fail("answer not delivered "+str([g.step_id,r.rows(),r.shown,r.followed,g.hand_available(),g.life.request_id]))
	if g.marker>30.: g.fail("call state "+str(r.calls))
	match g.step_id:
		0:
			if r.active(1): g.fail("stale call")
			if g.my==0:
				g.set_actor(0,Vector2(-20,-12))
				g.set_actor(1,Vector2(120,-12))
				g.life.ask("call/0")
			g.step_id = 1
		1:
			if not r.active(0): return false
			if g.my==1:
				if r.shown!=0: return false
				g.street().goal = Vector3(20,0,13)
				r.accept()
				if r.followed!=0: g.fail("follow")
			g.step_id = 2
		2:
			if g.my==0:
				if not r.calls[0].get("answered",false): return false
				g.life.ask("call/cancel/"+str(r.calls[0].id))
			elif r.active(0) or r.followed>=0: return false
			elif g.street().goal!=Vector3(20,0,13): g.fail("lost prior destination")
			if g.my==1: g.life.ask("call/2")
			g.step_id = 3
		3:
			if not r.active(1): return false
			# Even an ordered stream can deliver the request and its
			# cancellation in one game tick. Observe the request on both
			# screens before the other player replies "잠깐만".
			if g.my==1:
				if r.calls[1].kind!=2: g.fail("wrong request")
				g.mark(Vector2(118,-10))
				sent_at = g.marker
			else:
				if r.shown!=1 or g.life.cursor[1]!=Vector2(118,-10): return false
				r.defer_call()
			g.step_id = 4
		4:
			if r.active(1):
				if g.my==1 and g.marker-sent_at>.63:
					g.mark(Vector2(118,-10))
					sent_at = g.marker
				return false
			print("Receipt 41 role ",g.my," target confirmed, cancel and wait restored")
			return true
	return false
