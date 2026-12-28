extends "res://tests/roll_resume.gd"
## Stopped on each side of the excavator elbow. A zeroed sub-quantum
## velocity must not latch a wheel onto the side of the boom forever.
func start():
	setup_pair()
	g.book.memory_only = true
	peer.book.memory_only = true
	g.started = true
	for checkpoint in [1,2,3]:
		await restore_case(true,false,true,true,checkpoint)
		if errors: break
	if not errors: print("PASS old stationary pickup, both boom faces, grazing cab, two loose crates, crew, support and exit")
	quit(int(errors>0))
