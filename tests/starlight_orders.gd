extends "res://tests/contract_play.gd"
## W values remain ordered, but a guest may observe hire + open on one
## physics tick. Deliver the cooking state separately, on purpose.
class GuestKitchen:
	extends "res://valley/snacks.gd"
	var page := {}
	func authority() -> bool: return false
	func record() -> Dictionary: return page

func start():
	await town()
	g.solo.assist = false
	var host = g.life.snacks
	var late = GuestKitchen.new()
	late.setup(g,"snacks","guest")
	late.begin()
	late.mount(g.street())
	var money: int = g.book.data.cash
	place(1,host.vendor(0)+Vector2(0,1.42))
	await frames(5)
	host.act(1,"hire/0/0".split("/"))
	await frames(9)
	check(host.cart()!=null and host.rev()==1,"hire")
	if errors: return await end("")
	for p in 2: place(p,host.flat(host.cart().position)+Vector2(-.3+p*.72,1.23))
	await frames(5)
	host.act(0,"open/1/1".split("/"))
	await frames(1)
	check(host.opened() and host.meal()==0,"opened")
	late.page = host.sheet().duplicate(true)
	var now: String = late.local_action(1,"grab")
	var intended: String = host.local_action(1,"grab")
	late.sync()
	var after_view: String = late.local_action(1,"grab")
	var before: Dictionary = host.pack()
	late.read(before)
	var synced: String = late.local_action(1,"grab")
	print("First guest action before mesh / before pan / after both / host ",[now,after_view,synced,intended])
	check(now==intended and after_view==intended and synced==intended and now.begins_with("cook/2/"),"first action during batched state")
	host.act(1,now.split("/"))
	var active := int(host.token)
	host.act(1,after_view.split("/"))
	host.act(1,synced.split("/"))
	check(host.flight>=0. and host.token==active,"only one physical flip")
	late.read(host.pack())
	late.read(before)
	check(late.token==active,"late pan packet cannot rewind token")
	await frames(46)
	check(host.ready() and host.sheet().left==3,"one pancake, no sale yet")
	if errors:
		late.stop()
		return await end("")
	place(1,host.counter()+Vector2(.27,1.16))
	await frames(3)
	g.life.haul.take(1,host.FOOD)
	host.act(1,host.serve_key().split("/"))
	check(host.meal()==1 and host.sheet().served==1 and g.book.data.cash==money+15,"one sale")
	place(1,host.flat(host.cart().position)+Vector2(.35,1.22))
	await frames(4)
	late.page = host.sheet().duplicate(true)
	var pour := late.local_action(1,"grab")
	host.act(1,now.split("/"))
	check(host.tilt==0. and not host.ready(),"old order cannot pour a soda")
	host.act(1,pour.split("/"))
	host.act(1,pour.split("/"))
	check(host.tilt>.5,"new customer takes first click exactly once")
	late.read(before)
	late.read(host.pack())
	check(late.tilt>.5 and late.token==host.token,"new order snapshot")
	late.stop()
	await end("4.6 guest first click before sync, skipped kitchen versions, duplicate flip, late pan, one sale and next order")
