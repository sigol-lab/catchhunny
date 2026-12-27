extends "res://tests/contract_play.gd"
## Reusable probes for the later trades. Never write an objective flag.
var options := OS.get_cmdline_user_args()
var walked := 0

func story(first: int,last: int,message: String):
	await town()
	g.album.folder = "res://.tests/road20/shifts_%s"%OS.get_process_id()
	g.album.enabled = false
	for n in range(first,last+1):
		if "--one" in options and not ("--job"+str(n)) in options: continue
		clock_ticks = 0
		if not await arrive(n,n%2): break
		await contract(n)
		if errors>0: break
		await verify_reward()
		await leave_site()
	if full_walk: print("Walked complete legs ",walked)
	if images:
		g.sound.stop_all()
		g.queue_free()
		await process_frame
		await process_frame
		if not errors: print("PASS rendered "+message)
		quit(int(errors>0))
		return
	await end(message)

func contract(_n: int):
	pass

func carry_to(j: int,route: Array,delay:=0,confirm:=true,goal:=true) -> bool:
	if not await stage_hand(j): return false
	for v in route:
		if not await walk_leg(j,v): return false
	if goal and not await walk_leg(j,s.flat(s.goals[j])): return false
	await lay_down()
	if delay>0: await run_for(delay)
	walked += 1
	print("Transport ",j," pos=",s.goods[j].position," result=",s.state[j]," condition=",snappedf(s.amount[j],.01))
	if confirm:
		check(s.state[j]==s.FIXED,"physical rest "+str(j))
		return s.state[j]==s.FIXED
	return true

func mirror():
	if DisplayServer.get_name()!="headless": return
	var body: PackedByteArray = g.encode_state()
	check(body.size()<=1072,"frame budget %d"%body.size())
	var other = preload("res://net/session.gd").new()
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	root.add_child(viewport)
	viewport.add_child(other)
	other.my = 1
	other.create_game(false)
	other.setup_work()
	other.online = true
	other.started = true
	other.configure_work(active_id,true)
	check(other.receive_state(body),"resume packed state")
	check(other.site.state==s.state and other.site.completed==s.completed and other.site.total==s.total,"resume objectives")
	var first := PackedFloat32Array()
	var second := PackedFloat32Array()
	s.pack_extra(first)
	other.site.pack_extra(second)
	check(first==second,"custom frame roundtrip %s / %s"%[first,second])
	viewport.queue_free()
