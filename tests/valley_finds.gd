extends "res://tests/road.gd"
## Switch between both players through the actual input pipeline. Sites are
## fixtures. No item or grip is injected during the extraction tests.
const Finds = preload("res://valley/finds.gd")
const Y = Finds.Yard
const Art = Finds.A
var f
var h

func start():
	await town()
	# Manually take both grips. valley_helper covers the automatic partner.
	g.solo.assist = false
	f = g.life.finds
	h = g.life.haul
	check(g.life.extended and f.roads() and h.roads(),"shared streets ready")
	place(0,Y.SHOP+Vector2(1,4.6))
	place(1,Y.SETS[1]+Vector2(1.61,.13),3.28)
	await frames(40)
	check(f.workshop.has("keeper") and h.body(0)!=null and is_instance_valid(f.hatch),"two distant sites stream concurrently")
	await shot("31-shop",Chapter.point(Y.SHOP,1.6),Chapter.point(Y.SHOP+Vector2(4.6,13.6),4.28))
	if errors: return await end("sites")
	switch(1)
	place(1,Y.SETS[1]+Vector2(.3,3.06),3.22)
	await frames(3)
	check(f.interaction(1)==6,"pane accessible by hand")
	key(KEY_G)
	await frames(4)
	check(f.sheet().broken==1 and not is_instance_valid(f.pane),"G smashes the real glass")
	place(1,Y.SETS[1]+Vector2(1.56,0),3.22)
	place(0,Y.SETS[1]+Vector2(-1.56,0),3.22)
	await frames(5)
	var up = h.local_action(1,"grab")
	click()
	check(h.grip[1]==0,"guest grip "+str(up))
	h.request(up)
	check(h.grip[1]==0,"stale pickup rejected")
	await frames(18)
	check(h.grip==[-1,0] and h.body(0).position.y<4.55,"one person cannot lift the safe")
	switch(0)
	click()
	check(h.grip==[0,0],"grip together "+str(h.grip))
	await frames(21)
	check(h.body(0).position.y>3.98,"two-handed lift %s"%h.body(0).position)
	click()
	switch(1)
	click()
	await frames(9)
	check(not h.busy(0) and not h.busy(1),"both release")
	check(f.interaction(1)==7,"hatch within reach")
	key(KEY_Q)
	await frames(80)
	check(f.sheet().broken==3 and h.body(0).position.y<1.19,"drop safe intact through the hatch %s"%h.body(0).position)
	await shot("31-extract",Chapter.point(Y.SETS[1],2.45),Chapter.point(Y.SETS[1]+Vector2(-5.,14.6),5.4))
	for t in Y.SETS.size():
		place(0,Y.SETS[t]+Vector2(0,3.83))
		await frames(31)
		for k in Finds.COUNT:
			if Y.HOMES[k]==t: check(h.body(k)!=null and h.body(k).mass==Art.KG[k],"find %d"%k)
	await frames(84)
	check(f.blocks.size()<=2 and f.workshop.is_empty(),"far street unloading")
	await end("3.1 simultaneous sites / two grips / broken pane / gravity via trapdoor / twelve unique finds")
