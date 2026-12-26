extends "res://tests/rig_dynamics.gd"
## Both commands originate from the same guest frame. Retrying either one
## must never change the result, even while a different tool is visible.
func pair(kind: int,key: String,mode: String):
	g.round_id += 1
	await stage_site(g.Job.TEST_YARD)
	var r: Rig = yard.rigs[kind]
	await board(r,1)
	sync()
	var gear: String = peer.intent("strap")
	var next: String = peer.intent(key)
	check(gear.begins_with("intent/strap/") and next.begins_with("intent/"+key+"/"),"bound actions")
	g.decide(1,gear)
	g.decide(1,gear)
	check(r.operating,"one Q")
	match mode:
		"valid":
			g.decide(1,next)
			g.decide(1,next)
			check(r.magnetic and r.broken==0,"fast Q G "+str(kind))
			sync()
			var back: String = peer.intent("strap")
			var stale: String = peer.intent("punch")
			g.decide(1,back)
			g.decide(1,stale)
			check(not r.operating and not r.broken,"no glass when folding")
		"expired":
			g.tool_transition.expires = Time.get_ticks_msec()-1
			g.decide(1,next)
			check(not r.magnetic,"expired follow-up")
		"other":
			g.round_id += 1
			g.decide(1,next)
			check(not r.magnetic,"prior scene")
		"rejoin":
			g.start_play()
			g.decide(1,next)
			check(not r.magnetic,"previous link")
		"brake":
			g.decide(1,"dash/%d/%d/1/brake"%[g.round_id,r.machine_id])
			g.decide(1,next)
			check(r.controls_cab.brake and not r.magnetic,"intervening guest request")
		"lift":
			g.decide(1,next)
			g.decide(1,next)
			check(r.snare>=0,"lift weight without doubled drop")

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.legacy_test = true
	for mode in ["valid","expired","other","rejoin","brake"]:
		await pair(Rig.DIGGER,"punch",mode)
	await pair(Rig.CRANE,"punch","valid")
	await pair(Rig.CRANE,"grab","lift")
	if not errors: print("PASS guest Q + G or click within one frame, duplicates, stale mode, scene, expiry, rejoin and cabin command")
	quit(int(errors>0))
