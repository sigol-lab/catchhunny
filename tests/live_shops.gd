extends RefCounted
const S = preload("res://valley/shops.gd")
var served := false
var manual := false
var auto := false
var reached := false
var crowd := 0

func prepare(g):
	var shop = g.life.shops
	var doc = S.empty()
	for j in [0,3]:
		doc.stores[j][S.OWN] = 1
		doc.stores[j][S.STOCK] = 1
		doc.stores[j][S.OPEN_AT] = 0
		doc.stores[j][S.CLOSE_AT] = 0
		doc.stores[j][S.DOORS] = 1
	doc.stores[3][S.STAFF] = 6
	doc.stores[3][S.HIRES] = 1
	if not shop.save(0,doc): return g.fail("prior shop")
	if not S.valid(JSON.parse_string(JSON.stringify(doc))): return g.fail("json shop")
	if not g.life.valid(JSON.parse_string(JSON.stringify(g.life.state()))): return g.fail("json ledger")

func step(g,_dt: float) -> bool:
	var shop = g.life.shops
	var actor: bool = g.my==0
	var d = shop.book()
	var hand = shop.visitors[0]
	var employee = shop.visitors[3]
	if g.marker>30.:
		print("Field QA shops ",d," phase ",hand," other ",employee," manual ",manual," auto ",auto," at ",shop.here(1))
		g.fail("store timer")
		return false
	if hand.phase==S.WORK and hand.service==1: manual = true
	if employee.phase==S.WORK and employee.service==2: auto = true
	if shop.path.has(0) and shop.path.has(3): crowd += 1
	match g.step_id:
		0:
			if g.marker<.61 or d.stores[0][0]!=1 or d.stores[3][5]!=6: return false
			if actor:
				g.set_actor(1,shop.counter(0)+Vector2(1.81,1.1))
				g.set_actor(0,shop.counter(3)+Vector2(1.81,1.1))
				g.mark(Vector2(103,151))
			else:
				if g.life.cursor[0]!=Vector2(103,151) or shop.counter_for(1)!=0: return false
				shop.sign_text("우리 오후",0,shop.rev())
			g.step_id = 1
		1:
			if d.names[0]!="우리 오후": return false
			if not actor:
				if hand.phase!=S.WAIT: return false
				var text: String = shop.local_action(1,"grab")
				if not text.begins_with("tender/"): return false
				shop.request(text)
				shop.request(text)
			g.step_id = 2
		2:
			if d.stores[0][4] or d.stores[3][4] or g.book.data.cash!=319: return false
			if hand.phase!=S.LEAVE and hand.phase!=S.NONE: return false
			if not manual or not auto or crowd<12 or d.stores[3][5]!=5 or d.stores[0][9]!=1 or d.stores[3][9]!=1:
				g.fail("orders "+str([crowd,manual,auto]))
				return false
			if not reached:
				print("Receipt 34 side ",g.my," overlap ",crowd," manual ",manual," worker ",auto," sales ",g.book.data.cash-130)
				reached = true
			return true
	return false
