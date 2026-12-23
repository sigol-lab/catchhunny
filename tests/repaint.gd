extends SceneTree
const Game = preload("res://net/session.gd")
var g = Game.new()
var errors := 0

func _initialize():
	call_deferred("run")

func check(ok: bool,label: String):
	if not ok:
		errors += 1
		print("FAIL ",label)

func run():
	root.add_child(g)
	g.create_game(false)
	g.setup_work()
	g.started = true
	g.book.path = "res://.tests/paint_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.configure_work(9,false)
	var site = g.inn
	var panel = site.panel_bodies[0]
	for p in 2:
		g.players[p].position = panel.position+panel.basis.z*(1.1-2.2*p)
	site.state[0] = site.FIT
	g.act(0,"punch")
	check(site.state[0]==site.NAILED,"fasten before painting")
	g.acting[0] = true
	g.act(0,"strap")
	site.stroke(0,1.0)
	check(site.color[0]==0 and site.painted[0]>0,"first coat started")
	g.act(0,"strap")
	site.stroke(0,0.4)
	check(site.color[0]==1 and site.painted[0]<0.2,"wrong partial coat replaced")
	site.stroke(0,4.1)
	site.update_score()
	var before: int = g.work_done
	check(site.state[0]==site.FINISH,"completed first colour")
	g.act(0,"strap")
	site.stroke(0,1.0)
	site.update_score()
	check(site.undercoat[0]==1 and site.color[0]==2 and g.work_done==before,"recoating keeps nailed panels and score")
	g.acting[1] = true
	g.act(1,"strap")
	for i in 180:
		site.stroke(1,0.02)
		site.stroke(0,0.02)
	check(site.color[0]==2 and site.painted[0]==1.0,"two rollers do not reset each other")
	g.acting[0] = false
	site.stroke(0,0.02)
	site.stroke(1,1.2)
	check(site.undercoat[0]==2 and site.color[0]==0,"partner can take over")
	g.elapsed = 2.2
	g.shifts.save_current(g)
	g.shifts.refresh(g)
	g.shifts.agree(g,6)
	g.shifts.agree(g,109)
	check(site.undercoat[0]==2 and site.color[0]==0 and absf(site.painted[0]-0.3)<0.01,"restore halfway through a second coat")
	g.acting[1] = true
	site.stroke(1,4.0)
	site.update_score()
	check(g.work_done==before and site.undercoat[0]<0,"no duplicate work units")
	g.pay_work(1)
	g.act(1,"strap")
	site.stroke(1,4.0)
	g.pay_work(0)
	check(g.book.data.rows.size()==1 and site.color[0]==1 and site.painted[0]==1.0,"last panel editable after payment")
	for id in g.Wallet.PAY.size():
		var target: int = g.Atlas.target_seconds(id)
		var base: int = g.Wallet.PAY[id]
		if not base:
			check(g.Atlas.payment(id,0)==0,"free site stays free")
			continue
		for row in [[0,25],[target,25],[target+1,15],[target*1.5+1,5],[target*2+1,0]]:
			check(g.Atlas.payment(id,row[0])==base+roundi(base*row[1]/100.0),"bonus tier %s"%str(row))
	check(g.book.data.cash==3125 and g.book.data.rows[0][2].contains("+625"),"bonus included once in ledger")
	g.free()
	if not errors:
		print("PASS partial and complete repaint, contest, saved coat, single ledger and every timed reward tier")
	quit(int(errors>0))
