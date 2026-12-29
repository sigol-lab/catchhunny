extends "res://tests/commons_steps.gd"
const L = preload("res://village/layout.gd")

func put(k: int,where: Vector2,angle:=0) -> Array:
	var before: int = g.village.layout.rev
	g.request("town/put/0/%d/%d/%d/%d/0/0/10000"%[k,roundi(where.x*4.),roundi(where.y*4.),angle])
	await frames(4)
	check(g.village.layout.rev>before,"place "+str([k,where,g.village.layout]))
	return g.village.layout.rows.back() if g.village.layout.rows else []

func observe(id: int,focus: Vector2):
	place(0,focus)
	var visits = c.walking
	g.calendar.seconds = 280.+fposmod(11.-id*13.727,visits.INTERVAL)
	await frames(49)
	if not visits.live.has(id):
		check(false,"no visitor "+str([id,visits.live.keys(),focus]))
		return
	var info: Dictionary = visits.live[id]
	check(info.use and info.actor.visible,"visitor using "+str(id))
	check(info.actor.position.distance_to(visits.angles(s,info.row).origin)<.112,"actual amenity pose")
	var src: Vector3 = info.actor.position
	g.calendar.seconds += 10.84
	await frames(16)
	g.calendar.seconds += 1.
	await frames(9)
	check(info.actor.position.distance_to(src)>.54,"leave naturally")
	g.calendar.seconds += 16.
	await frames(8)
	check(info.actor.visible and info.use,"next visit")

func start():
	await begin()
	var seen = c.walking
	var mid: Vector2 = C.AREAS[0][0]
	var chair := [1,32,int(mid.x*4.),int(mid.y*4.),0,0,1,1]
	check(not g.village.index.problem(chair,s).is_empty(),"no chair under a reserved foundation")
	# Existing 3.0 facilities win. Load an old plot inside the preferred
	# site, then create it using the normal town scenery projection.
	var old := L.empty()
	old.rows = [chair.duplicate()]
	old.rev = 1
	old.last = 1
	g.village.layout = L.clean(old)
	g.book.data.village = g.village.layout.duplicate(true)
	g.village.publish([],chair)
	c.cache = -1
	c.version = -1
	c.ready()
	print("CHECK previous layout, choices ",c.choices," index ",g.village.index.fixed.size())
	check(c.choices[0]>0 and c.picked(0),"alternate site chosen")
	check(not c.reserved(mid,Vector2.ONE,0.) and c.reserved(c.square(0),Vector2.ONE,.0),"old bench kept")
	place(0,mid+Vector2(.0,7.))
	place(1,mid+Vector2(-7.,8.))
	await frames(25)
	if errors: return await end("")
	var garden := await put(8,mid+Vector2(-5.,.0),4)
	var stall := await put(36,mid+Vector2(5.,.0))
	var seat := await put(33,mid+Vector2(10.,0.))
	await put(76,mid+Vector2(-11.,.0))
	if errors: return await end("")
	await observe(chair[L.ID],mid+Vector2(0.,4.7))
	if errors: return await end("")
	check(seen.live.size()<=4 and seen.live[1].prop.visible,"reader, bounded draw set")
	var goal = s.scenery.to_global(seen.live[1].actor.position)
	await shot("40_bench",goal+Vector3.UP*.84,goal+Vector3(2.7,2.174,3.27))
	place(0,mid+Vector2(-.55,1.25))
	await frames(3)
	click()
	await frames(8)
	check(s.seated[0]==1 and (not seen.live.has(1) or not seen.live[1].actor.visible),"immediate priority to resident player "+str(s.seated))
	if errors: return await end("")
	click()
	await frames(6)
	check(s.seated[0]==-1,"release")
	await observe(garden[L.ID],L.point(garden)+Vector2(0.,6.))
	await observe(stall[L.ID],L.point(stall)+Vector2(0.,6.))
	await observe(seat[L.ID],L.point(seat)+Vector2(0.,6.))
	place(0,L.point(seat)+Vector2(0.,5.))
	await frames(3)
	var id: int = seat[L.ID]
	g.request("town/store/%d/%d/0/0/0/0/%d/0"%[id,seat[L.KIND],seat[L.REV]])
	await frames(5)
	check(not seen.live.has(id),"no hovering when user packs a chair")
	c.checkpoint_now()
	check(c.book().log.any(func(e): return e[2]==C.CHANGE and e[3]<0),"journal of build actions")
	place(0,c.square(2))
	place(1,c.square(1))
	await frames(55)
	check(seen.live.is_empty(),"distant visits unloaded")
	await end("4.0 legacy bench, chosen alternative lot, flower and snack stands, reader, vacate, furniture removed, distance culling")
