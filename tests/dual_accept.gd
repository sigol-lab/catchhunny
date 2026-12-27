extends "res://tests/two_jobs.gd"
## A second plot initially constructs the starter sofa. It must not issue
## a third job to the account, even when the second plot is the sofa itself.
const Writer = preload("res://net/cloud.gd")

func queued(c) -> Array:
	var ids := []
	for packet in c.queue:
		if packet.event.get("kind")=="begin":
			ids.append(packet.event.id)
	return ids

func scenario(first: int,next: int):
	if not is_instance_valid(g): g = Game.new()
	g.book.memory_only = true
	await boot()
	var c := Writer.new()
	c.game = g
	c.town = "never connected"
	# Detached queue object. No processing, credentials or backend.
	g.book.memory_only = false
	g.book.cloud = c
	take(0,first)
	check(queued(c)==[first],"one offer")
	var initial = g.roster.ensure(g)
	check(initial and initial.job==41 and queued(c)==[first],"no offer when creating secondary plot "+str(queued(c)))
	take(1,next)
	check(b and b.street().job_id()==next and queued(c)==[first,next],"actual second offer "+str(queued(c)))
	await arrive(0,g)
	await arrive(1,b)
	check(g.job==first and b.job==next and queued(c)==[first,next],"one registration each after entering")
	g.book.cloud = null
	c.free()
	g.started = false
	g.free()
	b = null

func run():
	join()
	await scenario(60,64)
	await scenario(3,0)
	await scenario(0,51)
	peer.free()
	view.free()
	await process_frame
	if not errors: print("PASS two actual contracts and no default sofa on secondary plot creation")
	quit(int(errors>0))
