extends "res://tests/contract_play.gd"
const Team = preload("res://valley/teamwork.gd")
const T = preload("res://valley/training.gd")
const Play = preload("res://jobs/playful.gd")
const BASE := 25
var team
var haul
var field := T.FIELD
var sss := 0

func right():
	mouse(true,CENTER,MOUSE_BUTTON_RIGHT)
	mouse(false,CENTER,MOUSE_BUTTON_RIGHT)

func at0(p: int,v: Vector2,theta:=0.,height:=.058):
	place(p,field+v,height)
	g.players[p].rotation.y = theta
	g.impulses[p] = Vector3.ZERO
	g.players[p].force_update_transform()
	g.footing[p].reset()

func start0():
	await town()
	s = g.street()
	team = g.life.team
	haul = g.life.haul
	g.solo.assist = false
	g.solo.follow = false
	at0(1,Vector2(5.11,-.3))
	at0(0,Vector2(-4.73,3.48))
	await run_for(81)
	check(team.court and team.hall!=null and haul.body(BASE+3)!=null,"timber stage "+str([team.court,team.hall,haul.units.keys()]))
	sss = g.book.data.cash

func start():
	await start0()
	if errors: return await end("")
	await shot("36-course",Chapter.point(field,.6),Chapter.point(field+Vector2(9.,14.),9.49))
	mouse(true,CENTER,MOUSE_BUTTON_RIGHT)
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(56.,-9.)
	root.push_input(drag,true)
	mouse(false,CENTER,MOUSE_BUTTON_RIGHT)
	await run_for(6)
	check(not haul.busy(0) and not team.mode[0],"camera only")
	click()
	await run_for(22)
	check(haul.grip[0]==BASE and not haul.left[0],"first grip "+str([haul.grip,haul.left]))
	var duplicate: String = haul.local_action(0,"offhand")
	right()
	await run_for(49)
	haul.request(duplicate)
	check(haul.grip[0]==BASE and haul.spare[0]==BASE+1,"two arms "+str([haul.grip,haul.spare,team.mode,duplicate]))
	check(haul.body(BASE).position.y>.765 and haul.body(BASE+1).position.y>.765,"two spring contacts")
	if errors: return await end("")
	await shot("36-grip",g.players[0].position+Vector3.UP*.85,g.players[0].position+Vector3(1.34,1.77,3.483))
	for t in 35: await step(Vector2.DOWN)
	var old: String = haul.local_action(0,"grab")
	click()
	await run_for(17)
	haul.request(old)
	check(haul.grip[0]==BASE+1 and haul.left[0] and haul.spare[0]==-1,"retain after primary release")
	check(haul.body(BASE+1).guided and not haul.body(BASE).guided,"one force released")
	right()
	await run_for(12)
	check(not haul.busy(0) and not haul.body(BASE+1).guided,"independent")
	var refresh = team.token(0,"kit",0,team.kit_id)
	team.request(refresh)
	at0(0,Vector2(-4.73,3.48))
	await run_for(42)
	right()
	await run_for(23)
	click()
	await run_for(24)
	team.request(refresh)
	check(haul.spare[0]==BASE and haul.grip[0]==BASE+1,"off hand first "+str([haul.spare,haul.grip,haul.left]))
	right()
	await run_for(7)
	check(haul.grip[0]==BASE+1 and haul.spare[0]==-1,"alternate")
	haul.peer_left(0)
	await run_for(7)
	check(not haul.busy(0) and not haul.body(BASE+1).guided and not haul.body(BASE).guided,"no stale guidance")
	check(g.live_frame().size()<=1076 and g.book.data.cash==sss,"no ledger or frame cost")
	await end("3.6 camera drag, both grip orders, single releases, stale taps, interrupted grip")
