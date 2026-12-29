extends "res://tests/contract_play.gd"
const K = preload("res://valley/build_kit.gd")
func put(k: int,x: float,z: float,level:=0,turn:=0,w:=0,d:=0):
	var a := K.row(k,Vector2(x,z),level,turn)
	if w: a[K.W] = w
	if d: a[K.D] = d
	var next: int = s.rev()+1
	g.life.ask("studio/put/%d/"%s.rev()+"/".join(a))
	check(next==s.rev(),"build "+str([a,g.life.notice_line.text]))
	await run_for(3)

func walk_to(dest: Vector2,n: int,max_y: float,low: float,p:=0):
	for j in n:
		var v := dest-K.axis(g.players[p].position)
		if v.length()<.081: break
		await step(v*4.9 if not p else Vector2.ZERO,v*4.9 if p else Vector2.ZERO)
	await run_for(5)
	var pos := g.players[p].position
	check(K.axis(pos).distance_to(dest)<.23 and pos.y>=low and pos.y<=max_y,"walked "+str([p,pos,dest,low,max_y]))

func back():
	g.life.ask("studio/undo/%d"%s.rev())
	await run_for(2)

func start():
	await town(6)
	s = g.life.studio
	await put(30,4.48,4.46)
	await put(20,6.31,.755,1,0,700,224)
	await put(24,8.45,4.85,1,0,380,594)
	await put(31,8.45,4.83,1,36)
	await put(28,8.45,8.58,2,0,410,255)
	await put(61,8.45,9.19,2,36)
	await put(30,-3.05,5.91,-1)
	await put(51,-6.38,4.8,-1)
	if errors:
		await end("layout")
		return
	place(0,Vector2(4.48,7.821))
	place(1,Vector2(-3.05,2.266))
	await run_for(6)
	await walk_to(Vector2(4.48,.638),170,3.56,3.29)
	await walk_to(Vector2(8.45,.665),118,3.56,3.29)
	await walk_to(Vector2(8.45,8.03),205,6.94,6.7)
	g._process(DT)
	click()
	await run_for(3)
	check(s.seated[0]==6,"rooftop seat "+str([g.players[0].position,s.seated,s.nearby(0)]))
	await shot("38-roof",Vector3(5.72,4.64,4.72),Vector3(16.89,10.377,16.18))
	click()
	await run_for(6)
	check(not s.busy(0),"seat exit")
	await walk_to(Vector2(-3.05,9.13),182,-4.063,-4.29,1)
	await walk_to(Vector2(-6.38,8.03),114,-4.063,-4.29,1)
	await walk_to(Vector2(-6.38,4.81),178,-3.851,-4.29,1)
	check(s.wading[1],"bath")
	await walk_to(Vector2(-6.38,8.51),145,-4.01,-4.29,1)
	await walk_to(Vector2(-3.05,9.32),105,-4.018,-4.29,1)
	await walk_to(Vector2(-3.05,2.02),220,.126,-.075,1)
	var prev: int = s.rev()
	g.life.ask("studio/erase/%d/5"%prev)
	check(prev==s.rev(),"do not remove support under chair")
	if errors:
		await end("stairs")
		return
	place(0,Vector2(6.,-.91))
	place(1,Vector2(-3.,.03))
	await run_for(5)
	for j in 8: await back()
	check(s.rows().is_empty() and not s.lower.on and not g.home.space.floor_shape.disabled,"restore uncut yard "+str([s.rows(),g.life.notice_line.text]))
	await put(50,6.28,4.11)
	place(0,Vector2(6.28,8.24))
	await run_for(5)
	await walk_to(Vector2(6.28,4.08),174,.18,-.04)
	check(s.wading[0] and g.stride(0)<3.5,"pool wading")
	await walk_to(Vector2(6.28,8.24),174,.18,-.04)
	check(not s.wading[0] and g.stride(0)>4.,"pool exit")
	await end("3.8 walk two stair flights and rooftop seat, basement steps, spa, dependency-safe undo, swimming pool entry and exit")
