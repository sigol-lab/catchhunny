extends "res://tests/starlight_journey.gd"
func loaded_history():
	var a = g.life.heirloom
	var clock: Dictionary = a.BLANK.duplicate(true)
	clock.won = 1
	clock.runs = 1
	check(a.save(0,clock),"clock fixture")
	check(g.life.film.save(0,{"bits":16400,"last":14}),"prints fixture")
	var b = g.life.barge
	var d: Dictionary = b.BLANK.duplicate(true)
	d.won = 1
	d.runs = 1
	check(b.save(0,d),"old sign fixture")
	var m = g.life.snacks
	var food: Dictionary = m.BASE.duplicate(true)
	food.served = 3
	food.runs = 1
	food.fans = 56
	check(m.save(1,food),"cinema cart regulars")
	check(g.life.cinema.save(0,{"cloth":2,"focus":2}),"focus fixture")
	check(j.marks()==63 and j.depart_orders()==[3,4,5],"memory "+str([j.marks(),j.depart_orders()]))
	await run_for(36)

func final_curve():
	# Use position fixtures only for the long middle section. The first
	# continuous run is covered separately by starlight_journey.
	var people := []
	var items := {}
	for p in 2:
		if c.aboard(p): people.append([p,c.local_pos(p),g.players[p].rotation.y-c.deck.rotation.y])
	for k in h.units:
		if h.body(k) and c.deck.contains(h.body(k).global_position,.22,3.7):
			items[k] = c.deck.global_transform.affine_inverse()*h.body(k).global_transform
	rail.meters = rail.home_m(1-rail.dock)-rail.direction*2.76
	c.deck.jump(c.pose())
	for row in people: c.place(row[0],row[1],row[2],true)
	for k in items:
		var body = h.body(k)
		body.global_transform = c.deck.global_transform*items[k]
		body.linear_velocity = Vector3.ZERO
		body.angular_velocity = Vector3.ZERO
		body.reset_physics_interpolation()
	h.follow_decks()
	await run_for(172)
	check(not rail.running and not j.sheet().live,"arrival settled "+str([rail.pack(),j.sheet()]))

func first():
	await prepare_trip()
	await loaded_history()
	click()
	await run_for(12)
	check(j.running() and j.sheet().memory==63 and j.patron()=="시계공 토리","remembered scenery "+str(j.sheet()))
	if not j.running(): return
	await final_curve()
	before_ticket = j.sheet().duplicate(true)
	check(before_ticket.first==0 and before_ticket.trips[0]==1,"first ticket")

func repeat_mode(k: int):
	switch(0)
	j.request("choose/%d/%d"%[j.rev(),k])
	check(j.sheet().mode==k,"repeat "+str([k,j.sheet()]))
	var token: String = "ring/"+str(rail.stamp)
	c.request(token)
	c.request(token)
	await run_for(23)
	check(j.running(),"departure "+str([rail.pack(),j.sheet(),c.seats]))
	if not j.running(): return
	j.request("choose/%d/1"%j.rev())
	check(j.sheet().mode==k,"mode locked")

func from_kitchen(p: int,k: int):
	switch(p)
	if c.sitting(p): await controls(p,"ride")
	at(p,Vector3(.0,.0,-4.759))
	await run_for(5)
	for i in 3:
		if j.menu==k: break
		await controls(p,"strap")
	var token: String = j.local_action(p,"grab")
	click()
	j.request(token)
	await run_for(8)
	check(j.food() and h.grip[p]==j.TRAY and h.units[j.TRAY].model==k,"take one item "+str([j.sheet(),j.menu,h.grip,c.local_pos(p),token]))
func walk_to(p: int,target0: Vector3,max_steps:=276):
	for n in max_steps:
		var dist: Vector3 = target0-c.local_pos(p)
		if Vector2(dist.x,dist.z).length()<.26: break
		var pad: Vector2 = c.flat(c.deck.basis*dist).limit_length()
		await step(pad if not p else Vector2.ZERO,pad if p else Vector2.ZERO)
func start():
	await first()
	if errors: return await end("")
	var cash: int = g.book.data.cash
	var before: int = g.book.data.rows.size()
	await repeat_mode(2)
	if not j.running(): return await end("")
	check(j.patron()=="솔","regular")
	await from_kitchen(0,1)
	if errors: return await end("")
	await walk_to(0,Vector3(.184,.0,3.403))
	check(j.at_guest(0) and h.grip[0]==57,"carry wrong dish "+str([h.grip,c.local_pos(0)]))
	await controls(0,"ride")
	check(j.food() and g.book.data.cash==cash and not j.sheet().served,"wrong dish not billed")
	await walk_to(0,Vector3(.0,.0,-4.993))
	check(j.at_counter(0) and h.grip[0]==57,"return wrong dish "+str([h.grip,c.local_pos(0)]))
	await controls(0,"strap")
	check(not j.food() and not h.busy(0),"exchanged at counter")
	var sold := 0
	for k in 3:
		var p := k%2
		if k and not c.sitting(1-p):
			at(1-p,Vector3(.0,.0,-3.171-.95*(1-p)))
			await controls(1-p,"ride")
		var name0: String = j.patron()
		await from_kitchen(p,k)
		if errors: return await end("")
		await walk_to(p,Vector3(.118,.0,3.312))
		check(j.at_guest(p) and h.grip[p]==57,"walk service "+str([p,c.local_pos(p),h.grip,j.food().position if j.food() else null]))
		var key0: String = j.hand(p,"ride")
		await controls(p,"ride")
		j.request(key0)
		await run_for(6)
		sold += g.life.snacks.MONEY[k]
		check(g.book.data.cash==cash+sold and g.book.data.rows.size()==before+k+1 and j.sheet().served==k+1 and not j.food(),"order paid once "+str([key0,j.sheet(),g.book.data.cash]))
		print("Market ",name0," dish ",k," cash ",g.book.data.cash," time ",rail.meters)
		if errors: return await end("")
	await final_curve()
	check(g.book.data.cash==cash+140 and j.sheet().trips==[1,0,1,0],"three different dishes")
	check(j.sheet().ticket==before_ticket.ticket and j.sheet().first==before_ticket.first,"preserve")
	await repeat_mode(1)
	await run_for(81)
	check(j.patron()=="별자리 사진사" and not j.mail() and not j.food(),"scenic run")
	await final_curve()
	check(j.sheet().trips==[1,1,1,0] and g.book.data.cash==cash+140,"no sightseeing fee")
	await end("5.0 all memories, cinema regulars, wrong dish, counter return, 3 walking deliveries, same ticket, sightseeing")
