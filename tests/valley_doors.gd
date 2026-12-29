extends "res://tests/contract_play.gd"
const K = preload("res://valley/build_kit.gd")
var exercised := 0

func make(k: int) -> int:
	var start: int = s.plan().next
	g.life.ask("studio/put/%d/"%s.rev()+"/".join(K.row(k,Vector2(6.8,4.38))))
	await run_for(3)
	check(s.pieces.has(start),"installation "+str([k,s.plan(),g.life.notice_line.text]))
	return start

func cycle(k: int):
	var id := await make(k)
	if not s.pieces.has(id): return
	var obj: Dictionary = s.pieces[id]
	var a := Vector2(6.8,4.38+(K.KIT[k][2]*.005+1.493)*(-1. if k>=15 and k<20 else 1.))
	if k==93: a = Vector2(7.963,5.61) # Stand on the handle side, clear of the 1.445 m leaf.
	place(0,a)
	await run_for(5)
	var token: String = s.local_action(0,"grab")
	click()
	s.request(token)
	await run_for(34)
	check(s.lids.get(id,false) and obj.pose==1.,"open once k="+str([k,token,obj.pose,g.life.notice_line.text]))
	click()
	await run_for(34)
	check(not s.lids.get(id,true) and obj.pose==0.,"close k="+str(k))
	place(0,Vector2(2.,5.8))
	g.life.ask("studio/erase/%s/%s"%[s.rev(),id])
	await run_for(2)
	check(s.pieces.is_empty(),"erase "+str(k))
	exercised += 1

func start():
	await town(6)
	s = g.life.studio
	place(1,Vector2(1.,4.97))
	var id := await make(12)
	if errors:
		await end("door")
		return
	var obj: Dictionary = s.pieces[id]
	place(0,Vector2(6.8,6.33))
	for j in 44: await step(Vector2.UP)
	check(g.players[0].position.z>4.65,"shutter solid")
	place(0,Vector2(6.8,5.93))
	await run_for(3)
	click()
	await run_for(118)
	check(obj.pose==1.,"fully retracted "+str([obj.pose,s.lids,g.life.notice_line.text]))
	for j in 40: await step(Vector2.UP)
	check(g.players[0].position.z<3.754,"walk under shutter")
	place(0,Vector2(6.8,3.229))
	place(1,Vector2(6.82,4.38))
	await run_for(4)
	click()
	await run_for(228)
	check(s.lids.get(id,false) and obj.pose==1. and g.hit[1]<.11,"reverse without pinning the second player "+str([obj.pose,s.lids,g.life.notice_line.text]))
	place(1,Vector2(1.,4.97))
	click()
	await run_for(115)
	check(obj.pose==0.,"close after clearing")
	g.life.ask("studio/erase/%s/%s"%[s.rev(),id])
	await run_for(3)
	for k in K.JOINTS:
		if k!=12: await cycle(k)
		if errors>1: break
	await end("3.8 body-size door opening, reversing overhead shutter + %d door and furniture joints via duplicate input"%exercised)
