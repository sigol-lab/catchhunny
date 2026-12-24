extends SceneTree
const Game = preload("res://net/session.gd")
var host := Game.new()
var peer := Game.new()
var remote := SubViewport.new()
var errors := 0
var dt := 1./60.

func _initialize():
	call_deferred("run")

func check(ok: bool,what: String):
	if not ok:
		errors += 1
		print("FAIL ",what)

func run():
	remote.own_world_3d = true
	root.add_child(remote)
	root.add_child(host)
	remote.add_child(peer)
	peer.my = 1
	for g in [host,peer]:
		g.create_game(g==host)
		g.setup_work()
		g.online = true
		g.book.path = "res://.tests/roadmap_%d_%d.json"%[OS.get_process_id(),g.my]
		g.configure_work(3,g==peer)
	host.round_id = 1
	await physics_frame
	var origin := Vector3(0,0,-18)
	for p in 2:
		host.players[p].position = origin+Vector3.RIGHT*p*.7
	host.loads[9].position = origin+Vector3(.6,.6,.7)
	host.loads[14].position = origin+Vector3(-.65,.6,.9)
	await physics_frame
	host.decide(1,"grab")
	host.decide(1,"offhand")
	var a: int = host.grabbing[1]
	var b: int = host.spare_grip[1]
	check(a>=0 and b>=0 and a!=b,"two independent grips")
	host.decide(0,"grab")
	check(host.grabbing[0]!=a and host.grabbing[0]!=b,"ownership")
	var payload := host.live_frame()
	peer.on_packet("F",payload)
	check(peer.spare_grip==host.spare_grip and peer.grabbing==host.grabbing and payload.size()<=1080,"guest sees both in budget")
	host.decide(1,"grab")
	check(host.grabbing[1]==b and host.left_only[1],"release primary")
	host.decide(1,"offhand")
	check(host.grabbing[1]<0 and host.spare_grip[1]<0,"release second")
	host.decide(1,"offhand")
	host.decide(1,"grab")
	host.stumble(1)
	check(host.grabbing[1]<0 and host.spare_grip[1]<0 and not host.players[1].get_collision_exceptions().has(host.loads[9]),"fall releases both")
	host.free()
	peer.free()
	remote.free()
	await process_frame
	if errors==0: print("PASS ",ProjectSettings.get_setting("application/config/version")," two worlds, interrupted commands and snapshots")
	quit(int(errors>0))
