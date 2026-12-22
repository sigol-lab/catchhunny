extends SceneTree
const Game = preload("res://yard.gd")
const Fair = preload("res://village/fair.gd")
var g := Game.new()
var failures := 0
var seen := {}

func _initialize():
	call_deferred("start")

func check(ok: bool,msg: String):
	if not ok:
		if failures<8:
			print("FAIL ",msg)
		failures += 1

func inspect(d: Dictionary):
	seen = d

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.started = true
	g.online = true
	g.book.path = "res://.tests/fair_%d.json"%OS.get_process_id()
	g.enter()
	g.configure_work(g.Job.VILLAGE,false)
	g.fair.result.connect(inspect)
	g.book.data.cash = 4000
	g.decide(0,"play/0/1/0/100/0")
	check(seen.has("error") and g.book.data.cash==4000,"no gambling away from the market")
	for i in 2:
		g.players[i].position = g.site.stall+Vector3(i-0.5,0.05,-1.9)
	check(g.talk_here() and g.arcade.menu.visible,"open at stall")
	g.arcade.select_game(2)
	g.arcade.select_option(1)
	g.arcade.select_stake(1)
	g.arcade.ticket = 1
	g.arcade.start_round()
	check(g.arcade.recent.get("mode")==2 and g.arcade.recent.stake==25,"interactive draw")
	g.arcade.close()
	var heard := Fair.new()
	heard.result.connect(inspect)
	var initial: int = g.book.data.cash
	g.fair.random.seed = 38884
	for mode in 3:
		var totals := [0,0,0,0]
		for i in 12000:
			var draw: Array = g.fair.draw(mode)
			for j in (4 if mode==0 else 2):
				totals[j] += int(Fair.won(mode,j,draw))
		for j in (4 if mode==0 else 2):
			check(abs(totals[j]-6000)<240,"seeded 1/2 distribution")
		for i in 14:
			var amount: int = Fair.STAKES[i%4]
			var pn := i%2
			g.elapsed += 3.5
			var before: int = g.book.data.rows.size()
			var key := "play/0/%d/%d/%d/%d"%[4+mode*20+i,mode,amount,i%(4 if mode==0 else 2)]
			g.decide(pn,key)
			check(not seen.has("error"),"valid game %d"%mode)
			if seen.has("error"):
				continue
			var copy := JSON.stringify(seen)
			seen = {}
			heard.receive(JSON.parse_string(copy))
			check(seen and seen.mode==mode and seen.by==pn,"guest receives draw")
			if not seen: continue
			var win := Fair.won(mode,seen.choice,seen.roll)
			initial += amount if win else -amount
			var rows: Array = g.book.data.rows
			check(g.book.data.cash==initial and rows.size()==before+1+int(win),"atomic 2x payout")
			check(rows[int(win)][3]==-amount and (not win or rows[0][3]==amount*2),"ledger settlement")
			g.decide(pn,key)
			check(g.book.data.cash==initial,"no duplicate")
	var b := g.Wallet.new()
	b.path = g.book.path
	b.load_book()
	check(b.data.cash==initial and b.data.rows==JSON.parse_string(JSON.stringify(g.book.data.rows)),"ledger reload")
	g.elapsed += 4.2
	g.book.data.cash = 10
	g.decide(1,"play/0/90/2/100/1")
	check(g.book.data.cash==10 and seen.has("error"),"funds check")
	g.book.writable = false
	g.decide(1,"play/0/91/0/10/1")
	check(g.book.data.cash==10 and seen.has("error"),"write failure")
	g.started = false
	if failures==0:
		print("PASS 3 arcade games, 36000 seeded trials, host/guest shared settlement, duplicates, insufficient coins and save failure")
	quit(mini(1,failures))
