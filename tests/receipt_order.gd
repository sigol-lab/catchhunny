extends SceneTree
## Use RPC-shaped floating-point JSON, including replies from a closed room.
const Game = preload("res://yard.gd")
class Answer:
	signal received(response: Dictionary)
class Delayed:
	extends "res://net/cloud.gd"
	var calls := []
	func query(_method: String,_params: Dictionary) -> Dictionary:
		var reply := Answer.new()
		calls.append(reply)
		return await reply.received

var g := Game.new()
var cloud := Delayed.new()
var errors := 0
var rejected := 0

func _initialize():
	call_deferred("start")

func check(ok: bool,what: String):
	if not ok:
		print("FAIL ",what)
		errors += 1

func bad(d: Dictionary,event: Dictionary):
	var before := [cloud.revision,cloud.confirmed,g.book.data.duplicate(true)]
	check(not cloud.acknowledge(d,event),"reject "+str(d))
	check(before==[cloud.revision,cloud.confirmed,g.book.data],"atomic rejection")
	rejected += 1

func wire(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d))

func start():
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.add_child(cloud)
	g.cloud = cloud
	cloud.setup(g)
	cloud.set_process(false)
	cloud.town = "test room 1"
	cloud.lease = cloud.key()
	g.book.cloud = cloud
	g.book.writable = true
	g.book.data.rows = [["",1,"cover",-90,2535],["",0,"move",2625,2625]]
	g.book.data.cash = 2535
	var event := {"kind":"job","by":0,"id":3}
	var reward := {"revision":1,"count":1,"cash":2625,"rows":[["2026-01-01 10:09:08",0,"move",2625,2625]]}
	for key in reward:
		var missing := reward.duplicate(true)
		missing.erase(key)
		bad(missing,event)
		for value in [null,false,[],{},-1,1.5,NAN,INF,"1"]:
			var broken := reward.duplicate(true)
			broken[key] = value
			bad(broken,event)
	for j in 5:
		for value in [null,[true],INF,1.5]:
			var broken := reward.duplicate(true)
			broken.rows[0][j] = value
			bad(broken,event)
	for field in [[1,1],[1,2],[3,2500],[4,2626],[4,0]]:
		var broken := reward.duplicate(true)
		broken.rows[0][field[0]] = field[1]
		bad(broken,event)
	bad(reward,{"kind":"save"})
	bad(reward,{"kind":"job","by":1})
	check(cloud.acknowledge(wire(reward),event),"first confirmed with later purchase")
	bad(wire(reward),event)
	check(g.book.data.cash==2535 and cloud.confirmed==1 and cloud.revision==1,"no provisional rollback")
	var payment := {"revision":2,"count":2,"cash":2535,"rows":[["",1,"cover",-90,2535]]}
	check(cloud.acknowledge(wire(payment),{"kind":"item","by":1}),"second actor")
	var wager := {"kind":"fair","id":2,"by":1,"choice":1,"stake":10,"room":1}
	g.book.data.rows.push_front(["",1,"bet",-10,2525])
	g.book.data.cash = 2525
	var win := {"revision":3,"count":4,"cash":2545,"rows":[["",1,"win",20,2545],["",1,"bet",-10,2525]],"roll":[3,2],"won":true}
	for pair in [["won",false],["roll",null],["roll",[0,1]],["roll",[4,2]],["roll",[1.3,2]],["roll",[1,2,3]],["roll",["3",2]],["cash",2535],["count",3]]:
		var broken := win.duplicate(true)
		broken[pair[0]] = pair[1]
		bad(wire(broken),wager)
	bad(win,{"kind":"item","by":1})
	check(cloud.acknowledge(wire(win),wager) and g.book.data.cash==2545 and cloud.confirmed==4,"confirmed 2x payout")
	check(cloud.acknowledge(wire({"revision":3}),{"kind":"ping"}),"keepalive")
	bad({"revision":2},{"kind":"ping"})
	cloud.enqueue(g.book.data)
	cloud.send_head()
	cloud.send_head()
	check(cloud.calls.size()==1 and cloud.sending,"single writer")
	cloud.clear_pair()
	cloud.town = "test room 2"
	cloud.lease = cloud.key()
	cloud.revision = 73
	cloud.enqueue(g.book.data)
	cloud.send_head()
	var waiting := cloud.queue.duplicate(true)
	cloud.calls[0].received.emit({"error":"stale"})
	check(cloud.revision==73 and cloud.sending and waiting==cloud.queue and cloud.town=="test room 2","stale response must not affect new room")
	cloud.calls[1].received.emit(wire({"revision":74,"count":4,"cash":2545,"rows":[]}))
	check(cloud.revision==74 and not cloud.sending and cloud.queue.is_empty(),"new response")
	cloud.clear_pair()
	await process_frame
	if not errors:
		print("PASS ",rejected," rejected receipt variants, 2 actors, pending purchase, payout, response after room replacement")
	quit(int(errors>0))
