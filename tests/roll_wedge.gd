extends "res://tests/roll_resume.gd"

func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	await restore_case(true,false,true,true,4)
	if not errors: print("PASS wedged vehicle, denied midair exit, manual righting and dismount with both loose crates")
	quit(int(errors>0))
