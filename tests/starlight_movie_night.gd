extends "res://tests/starlight_visit.gd"

var c
var sheltered:=false

func seat(p: int):
	var j:=p+(2 if sheltered else 0)
	var aim: Vector2=c.at(c.SetArt.CHAIRS[j])
	if sheltered:
		await walk(p,aim+Vector2(.0,4.7-p*1.38))
	await walk(p,aim+Vector2(.0,.76 if sheltered else -.72))
	if errors: return
	key(KEY_F)
	await run_for(9)
	check(c.sitting(p) and c.seats[p]==j,"take chosen chair "+str([c.seats,c.cue(p),j]))

func date():
	var center: Vector2=c.spot()
	print("Meet at ",center)
	arrive_on_foot(0,center+Vector2(0,20.4))
	arrive_on_foot(1,center+Vector2(17.3,17.6))
	await run_for(38)
	await walk(0,town_map.at(0,2))
	if errors: return
	var old: Transform3D=g.cam.global_transform
	g.cam.global_basis=Basis.looking_at(Vector3.BACK)
	click()
	await run_for(8)
	check(not town_map.known(0,2),"look away")
	g.cam.global_basis=Basis.looking_at(Vector3.FORWARD)
	click()
	g.cam.global_transform=old
	await run_for(8)
	check(town_map.known(0,2),"movie house framing "+str([town_map.sheet(),town_map.cue(0)]))
	await walk(1,town_map.at(0,3)+Vector2(1.3,0))
	if errors: return
	click()
	await run_for(9)
	check(town_map.known(0,3),"sign on the path")
	await walk(1,center+Vector2(12.38,-1.34))
	await walk(1,center+Vector2(.0,-1.34))
	if errors: return
	click()
	await run_for(9)
	check(town_map.found(0) and town_map.rev()==3 and c.art,"found the theater before borrowing a copy")
	await walk(1,c.at(c.SetArt.HANDLE)+Vector2(1.32,0))
	await walk(0,c.entry()+Vector2(1.31,.0))
	if errors: return
	for p in 2:
		switch(p)
		for k in 2:
			click()
			await run_for(9)
	check(c.restored() and c.rev()==4,"tune screen and projector "+str(c.sheet()))
	if errors: return
	switch(0)
	click()
	await run_for(8)
	var ui=g.life.journal
	check(ui.visible and ui.rows[0][4].text.contains("불 끄기"),"resident film button")
	if errors: return
	click(ui.rows[0][4].get_global_rect().get_center())
	await run_for(9)
	check(c.mode==1 and c.art.displayed==2 and c.selected==0 and c.art.glow.visible,"public film")
	if errors: return
	var watched:={}
	watched[c.art.displayed]=true
	await seat(0)
	await seat(1)
	if errors: return
	for k in 1300:
		if c.mode==2: break
		if not c.sitting(0) or not c.sitting(1): break
		watched[c.art.displayed]=true
		await step()
	print("Seen ",watched," seats ",c.seats," paid ",c.tickets)
	check(watched.size()==3 and c.mode==2 and c.tickets==0 and c.vote==0,"finish without a souvenir")
	# Outside, both stand before either leaves. Indoors, one person walks
	# away first. That closes the show and releases the other automatically.
	for p in (1 if sheltered else 2):
		switch(p)
		key(KEY_F)
		await run_for(15)
		check(not c.sitting(p),"leave seat")
	for p in 2:
		if p and sheltered:
			await run_for(54)
			check(not c.mode and not c.sitting(p),"partner released on closure")
		var door: Vector2=c.at(c.SetArt.CHAIRS[p+(2 if sheltered else 0)])
		await walk(p,door+Vector2(.0,18.))
	await run_for(62)
	check(not c.mode and not c.approved and c.restored() and town_map.found(0),"walk away without losing restoration")
	check(g.book.data.cash==initial_money and g.book.data.rows.size()==initial_count,"free date")

func start():
	await look_around()
	c=g.life.cinema
	sheltered="--sheltered" in OS.get_cmdline_user_args()
	await date()
	measured()
	await end("4.4/4.5 path to the movie theater, two clues, first setup, three resident slides, two %s seats and exit without photos"%("indoor" if sheltered else "outdoor"))
