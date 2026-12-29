extends "res://tests/starlight_journey.gd"
## From the two work sites to the first free trip. Only the
## starting approaches are fixtures. All six repairs, the door, both window
## seats and the bell must be reachable by ordinary movement and buttons.
var meters := [0.,0.]
var before_cash := 0
var initial_count := 0
var proofs := {}
var together := "--together" in OS.get_cmdline_user_args()

func walk_to(p: int,v: Vector2,radius:=.142):
	if errors: return
	var n:=0
	var stuck:=0
	for k in 2640:
		var start: Vector2 = rail.here(p)
		var diff:=v-start
		if diff.length()<radius: break
		var axis: Vector2=(diff*3.68).limit_length()
		if p==0: await step(axis)
		else: await step(Vector2.ZERO,axis)
		n+=1
		var step0: float=start.distance_to(rail.here(p))
		meters[p]+=step0
		stuck=stuck+1 if step0<.0076 else 0
		if stuck>30 or step0>1.4: break
	await run_for(9)
	var gap: float=rail.here(p).distance_to(v)
	print("Walk ",p," ",n," ticks -> ",v," actual ",rail.where(p)," remaining ",snappedf(gap,.001))
	check(gap<radius+.216,"walk "+str([p,gap,rail.where(p),v]))

func fix(p: int,i: int,k: int,offset: Vector2):
	if errors: return
	await walk_to(p,rail.contact(i,k)+offset,.196)
	if errors: return
	switch(p)
	await run_for(5)
	var version: int=rail.rev()
	var token: String="touch/%d/%d"%[i,k]
	var actual: String=rail.local_action(p,"grab")
	check(actual==token,"repair contact "+str([rail.where(p),i,k,actual,rail.sheet()]))
	if errors: return
	click()
	await run_for(6)
	check(rail.rev()==version+1,"single repair "+str([rail.sheet(),token,version]))
	proofs[token]=true

func station(p: int,x: float,z: float):
	await walk_to(p,rail.mid(0,Vector3(x,0,z)))

func do_repairs():
	if together:
		await walk_to(0,Vector2(-713.,-1020.25))
		await walk_to(1,Vector2(-674.,-1018.42))
		await walk_to(1,Vector2(-626.,-1014.24))
	await fix(0,0,0,Vector2(-.88,.68))
	await fix(1,1,1,Vector2(.061,-1.17))
	await fix(0,0,1,Vector2(-1.026,.47))
	await fix(1,1,0,Vector2(-.04,1.187))
	if errors: return
	await walk_to(0,Vector2(-713.,-1020.25))
	await station(0,-14.46,-.672)
	await station(0,-6.17,-.672)
	await fix(0,2,0,Vector2(.35,-1.04))
	await walk_to(1,Vector2(-674.,-1018.42))
	await station(1,-14.52,.713)
	await station(1,-6.158,.7)
	await fix(1,2,1,Vector2(-.264,-1.04))
	if errors: return
	await run_for(24)
	check(rail.ready() and c.active() and rail.rev()==6 and proofs.size()==6,"six contacts ready "+str(rail.sheet()))
	print("Station ",rail.sheet()," walked ",meters," ticks ",clock_ticks)

func window(p: int):
	if errors: return
	await station(p,-5.582,.003)
	await station(p,.0,.004)
	if errors: return
	check(c.aboard(p),"sliding door "+str(c.local_pos(p)))
	await station(p,.02,-2.97 if p==0 else -3.412)
	if errors: return
	switch(p)
	await run_for(4)
	check(c.nearest_seat(p)==p,"window available "+str([c.local_pos(p),c.seats]))
	if errors: return
	key(KEY_F)
	await run_for(9)
	check(c.seats[p]==p,"window "+str(c.seats))

func ride_line():
	switch(1)
	await run_for(4)
	print("Seats ",c.seats," clock ",g.calendar.seconds," station ",rail.station_name(0))
	click()
	await run_for(12)
	check(j.running() and rail.running and c.seats==[0,1] and j.sheet().memory==0 and j.sheet().mode==0,"first journey starts without collection")
	if errors: return
	var began:=clock_ticks-12
	var scenes:={}
	var peak:=.0
	for k in 26100:
		await step()
		if not rail.running: break
		if k%18: continue
		scenes[j.last_mark]=true
		for p in 2: peak=maxf(peak,c.local_pos(p).distance_to(c.Art.SEAT[p]))
		if k%6000==0: print("Line ",rail.meters," spring ",j.last_mark," seats ",c.seats)
	var ticks:=clock_ticks-began
	print("Arrival ",rail.dock," took ",ticks," marks ",scenes," peak ",peak," ticket ",j.sheet())
	check(rail.dock==1 and not rail.running and c.seats==[0,1] and ticks>17999 and ticks<25201 and scenes.size()==5 and peak<.005,"arrival seated")
	check(j.sheet().first==0 and j.sheet().trips==[1,0,0,0] and not j.sheet().live,"ticket on January 1")
	check(g.album.file_list.size()==initial_count and not g.album.busy and before_cash==g.book.data.cash,"no fee or automatic snapshot")

func aisle(p: int,v: Vector3):
	var pos: Vector3=c.deck.transform*v
	await walk_to(p,Vector2(pos.x,pos.z),.198)

func step_off(p: int):
	if errors: return
	switch(p)
	key(KEY_F)
	await run_for(9)
	check(c.seats[p]==-1,"stand up at other shore")
	print("Stand ",p," local ",c.local_pos(p))
	await aisle(p,Vector3(.0,.0,.022))
	await aisle(p,Vector3(-5.33,.0,.0))
	await aisle(p,Vector3(-5.15,.0,3.92 if not p else -3.92))
	check(not c.aboard(p) and c.local_pos(p).x< -3.,"walk off")

func start():
	await town()
	g.solo.assist=false
	g.solo.follow=false
	rail=g.life.rail
	c=g.life.carriage
	j=g.life.journey
	before_cash=g.book.data.cash
	initial_count=g.album.file_list.size()
	if together:
		for p in 2: stand(p,rail.mid(0,Vector3(-14.81,0.,1.32-2.64*p)))
	else:
		stand(0,rail.contact(0,0)+Vector2(-5.3,2.91))
		stand(1,rail.contact(1,1)+Vector2(2.9,-4.08))
	await run_for(39)
	check(not rail.ready() and not c.active() and rail.rev()==0 and j.rev()==0,"fresh practice")
	await do_repairs()
	for p in 2: await window(p)
	if not errors: await ride_line()
	if not errors:
		await step_off(0)
		await step_off(1)
	print("Walked ",meters," ticks ",clock_ticks)
	await end("4.8-5.0 continuous player inputs, all six repairs, walk aboard, two windows, first trip, both disembark, first ticket and no fee")
