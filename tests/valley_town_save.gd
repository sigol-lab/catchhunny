extends "res://tests/long_save.gd"
## The legacy annex and island, all saved chapters, a deep ledger and
## two pending orders in the same household. No live account or filesystem.
const Blue = preload("res://home/blueprint.gd")
const Isle = preload("res://home/beach_plan.gd")
const Log = preload("res://village/diary.gd")
const K = preload("res://valley/build_kit.gd")
const T = preload("res://valley/ticket.gd")
const H = preload("res://valley/commons_plan.gd")
const Find = preload("res://valley/finds.gd")
const Van = preload("res://valley/camper.gd")
const Shop = preload("res://valley/shops.gd")
const Event = preload("res://valley/rescue.gd")

func previous_year() -> Dictionary:
	var d := {"rev":12542,"seen":7,"last":14951,"travel":1271,"house":{"r":[],"v":1340},"isle":Isle.empty(),"diary":Log.empty()}
	for j in 192:
		var loc := [j/64-1,j%8,j/8%8]
		d.house.r.append(loc+[Blue.TILES,j%4,j%8])
		d.house.r.append(loc+[Blue.LIGHT,j%4,(j+1)%8])
	d.isle.flags = 4095
	d.isle.v = 49
	for j in 36: d.isle.r.append([j,j%9,j%4,j%7])
	d.diary.m.fill(25658)
	d.diary.g = 63
	return d

func build() -> Dictionary:
	var doc := {"v":7849,"next":871880,"rows":[],"plans":[[],[],[]]}
	for page in 4:
		var rows: Array = doc.rows if page==0 else doc.plans[page-1]
		for j in K.MAX:
			var k: int = [65,124,121,125,103,63][(j+page*37)%6]
			var row := K.row(k,Vector2(j%20-10,j/20-6),-1,18*((page*2+j)%4),871879-j*47)
			row[K.TONE] = (page*53+j*17)%11
			rows.append(row)
	return doc

func next_year() -> Dictionary:
	var d := previous_year()
	d.rev += 1
	d.studio = build()
	d.finds = Find.initial()
	d.finds.v = 14935
	d.finds.seen = 4095
	d.finds.broken = 3
	d.commons = H.blank()
	d.commons.v = 17216
	d.commons.plots = [0,0,0]
	for j in H.HOMES:
		d.commons.shops[j] = [127,j,3,j+1,1,74,290,106,287,3,j,1]
	d.commons.date = [148,1,1,1,2,148,1300]
	d.commons.party = [-1,0,0,100,268,2,2,1436]
	for j in H.LIMIT: d.commons.log.append([298-j,2390-j*5,H.DESIGN,4,j%2,871873-j*7,17102-j*13])
	d.axles = {"v":399,"t":[14864,26017,628],"c":[]}
	for j in 60:
		if j in [8,9]: continue
		var kind: int = (j-10)%25 if j>=10 else j
		var a := [j,kind,78923574+j,0,0,j+474,j,1]
		for k in 6: a.append(198+(j+k*31)%131)
		d.axles.c.append(a)
	d.campers = Van.initial()
	d.campers.owned = 7
	d.campers.v = 642
	for j in 3:
		var row: Array = d.campers.cars[j]
		row[0] = 3
		row[4] = j+1
		row[5] = 0
		row[6] = 15
		for k in 14: d.campers.rooms[j].append([[3,5,7][(j+k)%3],(k%3-1)*76,(k/3-2)*64,k%4,k%2])
	d.shops = Shop.empty()
	d.shops.v = 911
	for j in 4:
		d.shops.stores[j] = [1,j,6,19,6,4,0,0,0,874+j,0,180]
		for k in 18: d.shops.rooms[j].append([[1,2,9][(j+k)%3],(k%6)*91-227,(k/6-1)*92,k%4,1])
	d.rescue = Event.initial()
	d.rescue.v = 816
	d.rescue.event = 32
	d.rescue.won = 29
	d.trails = {"v":77,"visits":4095,"power":15,"keys":3}
	d.routes = {"v":982,"n":256,"wins":201,"runs":[T.variation(0,255,372,0,1),T.variation(2,256,761,8,6)]}
	return d

func start():
	for who in [g,guest]:
		root.add_child(who)
		who.create_game(false)
		who.setup_work()
		who.life.g = who
		who.book.memory_only = true
		who.online = true
	guest.my = 1
	g.link.authenticated = true
	var early := previous_year()
	var all := next_year()
	check(g.life.valid(early),"3.0 shape")
	var partial := early.duplicate()
	for k in all:
		partial[k] = all[k]
		check(g.life.valid(partial),"invalid at "+str(k))
	if failures: return cleanup()
	g.book.data.life = early
	g.life.extended = false
	g.life.send("state",g.life.snapshot())
	var legacy: PackedByteArray = g.link.output.duplicate()
	deliver()
	check(not guest.life.extended and guest.life.state()==early,"uncompressed old save")
	var wallet := {"cash":432000,"rows":[],"owned":[0,1,2],"life":all}
	for i in 4096: wallet.rows.append(["2026-01-01 17:32:12",i%2,"공연장 피아노",100,432000-i*100])
	var raw := JSON.stringify(wallet)
	check(g.book.restore(JSON.parse_string(raw)) and g.life.state()==all,"wallet reload")
	var raw_size := JSON.stringify({"type":"life","k":"state","data":g.life.snapshot()}).to_utf8_buffer().size()
	g.life.extended = true
	var cost := []
	var split_host := []
	var largest := 0
	var peak_follow := 0
	for i in 16:
		var data := all.duplicate()
		data.rev = 12550+i
		data.commons = all.commons.duplicate(true)
		data.commons.v += i
		data.commons.shops[i%6][H.REPUTATION] += i
		g.book.data.life = data
		var t := Time.get_ticks_usec()
		g.life.send("state",g.life.snapshot())
		split_host.append(Time.get_ticks_usec()-t)
		var size := g.link.output.size()
		largest = maxi(largest,size)
		if not i:
			check(size>13 and size<=96005 and g.link.output.decode_u32(5)==g.life.HEADER,"compressed")
		else:
			check(size>13 and size<8200,"only changed pages")
			peak_follow = maxi(peak_follow,size)
		deliver()
		cost.append(Time.get_ticks_usec()-t)
		check(guest.life.state()==data and guest.life.extended and guest.life.accepted==g.life.serial,"guest retained all pages")
		g.link.output = legacy.duplicate()
		deliver()
		check(guest.life.state()==data,"stale join after refresh")
	var edited: Dictionary = g.life.state().duplicate(true)
	edited.rev += 1
	edited.studio.v += 1
	edited.studio.rows[135][K.TONE] = 1
	g.book.data.life = edited
	g.life.send("state",g.life.snapshot())
	check(g.link.output.size()<12000,"single studio edit without saved sheets")
	deliver()
	check(guest.life.state()==edited,"same active project")
	# A missing predecessor must never make stale pages look current.
	var seq: int = guest.life.accepted
	var next: Dictionary = edited.duplicate(true)
	next.rev += 1
	next.studio.v += 1
	next.studio.plans[0][8][K.TONE] = 9
	g.book.data.life = next
	g.life.send("state",g.life.snapshot())
	var unsent: PackedByteArray = g.link.output.duplicate()
	g.link.output.clear()
	next.rev += 1
	next.commons.v += 1
	g.life.send("state",g.life.snapshot())
	deliver()
	check(guest.life.accepted==seq and guest.life.state()==edited,"out of order refuses stale base")
	g.life.bound = true
	g.life.command(1,"life/1/refresh/state")
	check(g.link.output.size()>12000,"full repair")
	deliver()
	g.link.output = unsent
	deliver()
	check(guest.life.state()==next and guest.life.accepted==g.life.serial,"repair and old delta rejected")
	g.life.command(1,"life/2/refresh/state")
	check(g.link.output.is_empty(),"refresh throttle")
	g.life.bound = false
	for key in g.life.wire.PAGES:
		var broken := next.duplicate()
		broken[key] = null
		check(not g.life.valid(broken),"reject nil page "+key)
	var bad := all.duplicate(true)
	bad.studio.plans[2][-1][K.ID] = bad.studio.rows[0][K.ID]
	var note := {"type":"life","k":"state","n":g.life.serial+1,"data":{"edition":20,"valley":true,"life":bad}}
	guest.receive_world(g.life.pack_state(JSON.stringify(note).to_utf8_buffer()))
	check(guest.life.accepted==g.life.serial and guest.life.state()==g.life.state(),"broken plan refused")
	var save := g.Wallet.new()
	var prev := g.book.data.duplicate(true)
	check(save.restore(JSON.parse_string(JSON.stringify(prev))) and save.data==prev,"coin and full ledger round trip")
	split_host.pop_front()
	split_host.sort()
	var first_cost: int = cost.pop_front()
	cost.sort()
	print("PERF full notebook ",raw_size," to ",largest," / change ",peak_follow," / ledger ",raw.to_utf8_buffer().size()," median host_us ",split_host[7]," median pair_us ",cost[7]," p95_us ",cost[14]," first_us ",first_cost," route sizes ",all.routes.runs[0][T.PACK].size()," and ",all.routes.runs[1][T.PACK].size())
	if not failures: print("PASS 3.0 to 4.0, 960 home parts, 384 annex, 36 beach, 58 service rows, 96 memories, two variants, 4096 receipts, 16 subsequent snapshots and old replays")
	cleanup()

func cleanup():
	g.online = false
	guest.online = false
	g.link.close()
	g.free()
	guest.free()
	quit(int(failures>0))
