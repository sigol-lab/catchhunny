extends "res://tests/contract_play.gd"
## The road graph is static but the shops stream in. Check the physical
## street again after the facades and interior shapes have actually arrived.
const Front = preload("res://valley/storefront.gd")
const Layout = preload("res://village/layout.gd")
var n := 0

func lane(p: Vector2,span: Vector2):
	var space := g.players[0].get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var hull := BoxShape3D.new()
	hull.size = Vector3(span.x,3.786,span.y)
	query.shape = hull
	query.transform = s.scenery.global_transform.translated_local(Vector3(p.x,2.113,p.y))
	query.collision_mask = 1
	var output := space.intersect_shape(query,5)
	n += 1
	for e in output:
		var collider = e.collider
		check(false,"blocked lane "+str([p,span,collider.global_position,collider.get_parent(),e.shape]))

func start():
	await town()
	s = g.street()
	var shops = g.life.shops
	for j in 2:
		var x: float = [-20.,100.][j]
		place(j,Vector2(x,132.))
	await run_for(59)
	check(shops.parcels.size()==4,"all buildings present")
	for x in [-20.,100.]:
		for i in 34: lane(Vector2(x,133.+i),Vector2(7.78,1.07))
	for k in 4:
		var start: Vector2 = Front.PLOTTED[k]
		for z in 12:
			lane(Vector2(start.x+(z-5.5)*2.12,168.),Vector2(2.14,9.1))
		for b in g.village.index.fixed:
			if b[2]=="가게 앞 하역장을 비워 주세요": continue
			check(not Layout.intersects(start+Vector2(.96,1.),Vector2(8.855,7.509),0.,b[0],b[1],.0),"clash "+str([k,b]))
	for t in 556:
		await step(Vector2.DOWN,Vector2.DOWN)
		if minf(shops.here(0).y,shops.here(1).y)>164.383: break
	check(minf(shops.here(0).y,shops.here(1).y)>164.,"both roads walked "+str([shops.here(0),shops.here(1)]))
	await end("3.4 and 4.0 two restored avenues %d car clearances, both players on foot"%n)
