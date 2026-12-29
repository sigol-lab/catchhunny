extends "res://tests/contract_play.gd"
func start():
	await town()
	var id := 3
	for flag in OS.get_cmdline_user_args():
		if flag.begins_with("--onsite="): id = int(flag.get_slice("=",1))
	await accept_change(id)
	if errors: return await end("")
	await inspect_variant(id)

func accept_change(id: int,both:=false):
	var friend := D.resident(id)
	var h = g.life.heirloom
	h.request("change/%d/0"%id)
	check(h.rev()==0,"not allowed at distance")
	Driver.stand(g,0,g.street().residents[friend].position+Vector3.BACK*1.51)
	await frames(3)
	click()
	await frames()
	for z in D.FOLK[friend][5].size():
		if g.dialogue.job==id or not g.board.visible: break
		click(g.dialogue.next.get_global_rect().get_center())
		await frames()
	check(g.board.visible and g.dialogue.job==id and g.dialogue.different.visible,"dialogue")
	if errors: return
	click(g.dialogue.different.get_global_rect().get_center())
	await frames(4)
	check(g.street().ticket==id and g.life.routes.index_of(id)<0 and h.sheet().variant==(1<<id),"no forced delivery")
	if errors: return
	var street = g.street()
	Driver.stand(g,0,street.check_in()-Vector3.BACK*.53)
	if both: Driver.stand(g,1,street.check_in()+Vector3(1.18,0,-.53))
	for n in 150:
		await frames()
		if g.job==id and h.variants.live.has(id): break
	check(g.job==id and h.variants.live.has(id),"alternate job site "+str([id,g.job,h.sheet()]))

func inspect_variant(id: int):
	var h = g.life.heirloom
	match id:
		3: check(g.moving_count()==12 and h.variants.live[id].root.get_child(0).collision_layer==1,"solid scaffolding")
		1:
			g.players[0].position = g.truck.position+Vector3(1.62,.08,2.49)
			await frames(3)
			check(g.canopy_closed and g.spots.size()==24,"covered wash")
			key(KEY_Q)
			await frames(28)
			check(not g.canopy_closed and h.sheet().flap==1,"open and brace")
			h.request("lid/%d/0"%g.round_id)
			check(h.sheet().flap==1,"no delayed re-close")
		12:
			check(absf(g.site.goods[0].rotation.y)>.95 and g.site.start_pose[0].origin.y>1.,"slope save pose")
	h.request("change/%d/0"%id)
	check(g.roster.count(g)==1 and g.life.routes.index_of(id)<0,"duplicate click ignored")
	await end("4.2 on-site variant %d, ordinary NPC & gate, no extra load"%id)
