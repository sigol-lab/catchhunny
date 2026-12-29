extends "res://tests/contract_play.gd"
## Older towns can occupy a work site. Also test that R cannot serve as
## a second winch or hoist, and that the line codec preserves room IDs.
const HShape = preload("res://valley/shape.gd")
const Addr = preload("res://village/addresses.gd")

func start():
	await town()
	g.solo.follow = false
	g.solo.assist = false
	var rail = g.life.rail
	var stop: Vector2 = rail.end_pos(0)
	var before0: int = rail.rev()
	place(1,stop+Vector2(1.38,.0),18.12)
	await frames(35)
	check(rail.art.stations[0].is_empty() and rail.art.cells.is_empty(),"remote trim not drawn")
	check(absf(g.players[1].position.y-17.945)<.39,"remote platform remains solid")
	switch(1)
	await frames(4)
	check(not rail.art.stations[0].is_empty() and not rail.art.cells.is_empty(),"local camera rebuilds immediate station")
	switch(0)
	await frames(5)
	check(rail.art.stations[0].is_empty() and rail.art.cells.is_empty() and rail.rev()==before0,"switch back without progress change")
	var h = g.life.heirloom
	var field = h.variants
	for id in [1,3,12]:
		check(field.offered(g,id),"open normal site "+str(id))
		var mid: Vector2 = Addr.plot(id).get_center()
		var row := [1,0,roundi(mid.x*4),roundi(mid.y*4),1,0,1,1]
		g.village.layout.rows.append(row)
		check(not field.offered(g,id),"legacy street light in site "+str(id))
		row[6] = 0
		check(field.offered(g,id),"stored street light "+str(id))
		g.village.layout.rows.pop_back()
	var kit = g.life.rigging
	var blank: Dictionary = kit.pack().duplicate(true)
	for anchor in range(250,258):
		kit.read({"d":[],"j":[],"p":[[0,anchor,-1],[]]})
		check(kit.picked[0]==[0,anchor,-1],"public street object "+str(anchor))
	for bad in [[0,258,-1],[0,259,-1],[4,252,-1],[2,257,-1],[0,290,-1]]:
		kit.read({"d":[],"j":[],"p":[bad,[]]})
		check(kit.picked[0]==[0,257,-1],"reject wrong scope "+str(bad))
	var joint := [501,0,254,290,1,-1,600,0,0,0,0]
	kit.read({"d":[],"j":[joint],"p":[[],[]]})
	check(kit.joints==[joint] and kit.picked==[[],[]],"external hand line accepted")
	for bad in [1,4,13]:
		var copy: Array = joint.duplicate()
		copy[1] = bad
		kit.read({"d":[],"j":[copy],"p":[[],[]]})
		check(kit.joints==[joint],"interior joint rejected "+str(bad))
	kit.read(blank)
	check(kit.picked==[[],[]] and kit.joints.is_empty(),"blank hands")
	var c: Vector2 = h.LOTS[h.site]
	place(0,h.flat(h.patron(0))+Vector2(0,-1.))
	await frames(6)
	click()
	await frames(7)
	var b: RigidBody3D = g.life.haul.body(50)
	if not b: check(false,"no clock"); return await end("")
	var paid: int = g.book.data.cash
	var pos := c+Vector2(.0,-11.4)
	place(0,pos+Vector2(0,1.77),.1)
	g.players[0].rotation.y = PI
	b.transform = Transform3D(Basis(Vector3.RIGHT,PI*.5),h.world(pos,.326))
	b.linear_velocity = Vector3(2.,0.,0.)
	b.angular_velocity = Vector3.ZERO
	var t: Transform3D = b.transform
	check(not g.life.haul.set_upright(50,b) and b.transform==t,"moving clock")
	b.linear_velocity = Vector3.ZERO
	await run_for(102)
	var lid := HShape.fixed(b.get_parent(),b.position+Vector3.UP*1.37)
	HShape.shape(lid,Vector3.ZERO,Vector3(3.,.29,3.))
	await run_for(6)
	var y0 := b.position.y
	var age: int = g.life.haul.ages[0]
	key(KEY_R)
	await run_for(12)
	check(g.life.haul.ages[0]==age and b.basis.y.y<.05,"clock must not clip through ceiling")
	lid.queue_free()
	await run_for(6)
	# A line that pulls a tipped clock is not a free upright command.
	joint[2] = 250
	kit.read({"d":[],"j":[joint],"p":[[],[]]})
	check(kit.tied(0,250) and not g.life.haul.set_upright(50,b),"tethered clock")
	kit.read(blank)
	key(KEY_R)
	await run_for(29)
	var y1 := b.position.y
	print("R at ",b.position," bottom y ",y0-.26," to ",y1-.98," tilt ",b.basis.y.y," age ",age," to ",g.life.haul.ages[0])
	check(g.life.haul.ages[0]==age+1 and b.basis.y.y>.995 and absf(y1-y0-.72)<.071,"clock righted with bottom fixed")
	for i in 25:
		key(KEY_R)
		await step()
	check(g.life.haul.ages[0]==age+1 and absf(b.position.y-y1)<.063,"no repeat lift")
	check(h.task()==0 and g.book.data.cash==paid,"no payout from recovery")
	await end("legacy lot conflicts, line scopes, stationary R, obstruction and repeat protection")
