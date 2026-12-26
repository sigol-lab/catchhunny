extends SceneTree
## Keep this test offline. Inject dropped receipts and a full queue at shutdown.
const Game = preload("res://yard.gd")
class Fake:
	extends "res://net/cloud.gd"
	var calls := []
	var reply := {}

	func query(method: String,params: Dictionary) -> Dictionary:
		calls.append([method,params.duplicate(true)])
		return reply.duplicate(true)

var g := Game.new()
var cloud := Fake.new()
var errors := 0

func _initialize():
	call_deferred("start")

func check(ok: bool,why: String):
	if not ok:
		errors += 1
		print("FAIL ",why)

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.add_child(cloud)
	g.cloud = cloud
	cloud.setup(g)
	cloud.set_process(false)
	cloud.town = "local checkpoint fixture"
	cloud.lease = cloud.key()
	g.book.cloud = cloud
	g.book.writable = true
	g.book.data.tanks = {"road-2-1":0.25}
	g.book.begin(3)
	g.book.begin(3)
	check(g.book.record(0,-1,3,660.69),"queue job")
	check(g.book.record(1,1),"queue purchase")
	check(cloud.queue.size()==3 and cloud.pending_money(),"begin once before reward and debit")
	for entry in cloud.queue:
		check(not entry.state.has("cash") and not entry.state.has("rows"),"no signed-off funds in state")
	g.book.data.tanks["road-2-1"] = 0.125
	check(cloud.queue.front().state.tanks["road-2-1"]==0.25,"immutable tank checkpoint")
	cloud.reply = {"revision":1,"count":0,"cash":0,"rows":[]}
	await cloud.send_head()
	cloud.reply = {"error":"network"}
	await cloud.send_head()
	check(cloud.queue.size()==2 and cloud.revision==1 and cloud.failures==1,"lost response pending")
	var first: Dictionary = cloud.calls.back()[1]
	cloud.reply = {"revision":2,"count":1,"cash":2625,"rows":[["2026-01-01 11:10:56",0,"이사",2625,2625]]}
	await cloud.send_head()
	check(first==cloud.calls.back()[1] and not cloud.failures,"same request on retry")
	check(g.book.data.cash==2535 and cloud.confirmed==1 and cloud.pending_money(),"retain subsequent purchase")
	cloud.reply = {"revision":3,"count":2,"cash":2535,"rows":[["2026-01-01 11:10:57",1,"커버",-90,2535]]}
	await cloud.send_head()
	check(cloud.queue.is_empty() and not cloud.pending_money(),"all receipts")
	check(g.book.data.rows[0][1]==1 and g.book.data.rows[1][2]=="이사","receipt actor and order")
	var money := g.book.data.duplicate(true)
	money.cash -= 10
	money.rows.push_front(["",1,"참가",-10,money.cash])
	g.book.save(money,{"kind":"fair","by":1,"stake":10,"id":2,"choice":1,"room":0})
	g.book.record(0,0)
	cloud.reply = {"revision":4,"count":4,"roll":[3,2],"won":true,"cash":2545,"rows":[["",1,"당첨",20,2545],["",1,"참가",-10,2525]]}
	await cloud.send_head()
	check(g.book.data.cash==2425 and g.book.data.rows[0][4]==2425 and g.book.data.rows[1][3]==20,"reconcile result under a later purchase")
	cloud.reply = {"revision":5,"count":5,"cash":2425,"rows":[["",0,"도장",-120,2425]]}
	await cloud.send_head()
	for j in 35:
		g.book.data.village_seconds = j
		cloud.enqueue(g.book.data)
	check(cloud.queue.size()==2 and cloud.queue.back().state.village_seconds==34,"coalesce only unsent checkpoints")
	cloud.finish()
	check(cloud.queue.size()==2 and cloud.queue.back().last and cloud.finishing,"last checkpoint closes lease")
	cloud.reply = {"revision":6,"count":5,"cash":2425,"rows":[]}
	await cloud.send_head()
	cloud.reply = {"error":"network"}
	await cloud.send_head()
	check(cloud.retry.visible and cloud.abandon.visible and cloud.finishing and cloud.town!="","offline during shutdown")
	cloud.retry_now()
	cloud.reply = {"revision":7,"count":5,"cash":2425,"rows":[]}
	await cloud.send_head()
	check(cloud.town=="" and cloud.queue.is_empty() and not cloud.finishing and not g.book.writable and g.menu.visible,"release only after receipt")
	cloud.town = "rapid village placements"
	for i in 5:
		var checkpoint := {"village":{"last":i,"rows":[]}}
		for j in i:
			checkpoint.village.rows.append([j+1,0,4+8*j,76,0,0,1,j+1])
		cloud.enqueue(checkpoint)
		cloud.enqueue(checkpoint)
	# The first checkpoint could already be in flight. A server commit can
	# append only one new facility, even when the first four cost nothing.
	var previous := 0
	for entry in cloud.queue:
		var added: int = entry.state.village.rows.size()-previous
		check(added in [0,1],"preserve every free placement")
		previous = entry.state.village.rows.size()
	check(previous==4 and cloud.queue.size()<=6,"merged time saves, kept four lamps")
	cloud.clear_pair()
	cloud.town = "second fixture"
	cloud.lease = cloud.key()
	for j in 230:
		cloud.enqueue({},{"kind":"begin","id":3})
	cloud.finish()
	check(cloud.queue.size()==221 and cloud.queue.back().last,"reserve final slot")
	cloud.clear_pair()
	await process_frame
	if not errors:
		print("PASS ordered cloud checkpoints, dropped receipts, queued purchases, reconciliation, retries, close and backpressure")
	quit(int(errors!=0))
