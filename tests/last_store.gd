extends "res://tests/coincident.gd"
## This scene can only use a staged loopback service. For each job simulate
## a broken HTTP response *after* the real DB has committed. The client's
## normal replay must get the same receipt back with the same request ID.
class Interruption:
	extends "res://net/cloud.gd"
	var errors := ""
	var responses := {}
	var repeats := 0

	func query(method: String,params: Dictionary) -> Dictionary:
		if method!="commit" or Service.URL!="http://127.0.0.1:"+OS.get_environment("CH_QA_PORT"):
			errors = "only the local store"
			return {"error":"network"}
		var answer := await super.query(method,params)
		if answer.has("error"):
			errors = str(answer.error)
			return answer
		if params.p_event.get("kind","")=="job":
			var key0: String = params.p_request
			if not responses.has(key0):
				responses[key0] = answer.duplicate(true)
				return {"error":"network"}
			if responses[key0]!=answer: errors = "changed retry"
			repeats += 1
		return answer

	func fail(reason: String):
		errors = reason
		trapped = true

var cloud := Interruption.new()

func fresh_prior() -> Dictionary:
	var port := OS.get_environment("CH_QA_PORT")
	if not port.is_valid_int() or cloud.Service.URL!="http://127.0.0.1:"+port: return {}
	var initial = JSON.parse_string(FileAccess.get_file_as_string("res://.tests/initial.json"))
	if not initial is Dictionary or not initial.has("owned"): return {}
	initial.cash = 0
	initial.rows = []
	initial.shifts = {}
	return initial

func begin_payments() -> bool:
	if order not in ["direct","swapped"]: return false
	g.add_child(cloud)
	cloud.set_process(false)
	cloud.game = g
	cloud.token = OS.get_environment("CH_QA_TOKEN")
	cloud.town = OS.get_environment("CH_QA_TOWN")
	cloud.lease = OS.get_environment("CH_QA_LEASE")
	cloud.revision = OS.get_environment("CH_QA_REVISION").to_int()
	if not check(cloud.town.length()>0 and cloud.lease.length()==64,"ephemeral credentials"): return false
	g.cloud = cloud
	g.book.cloud = cloud
	return check(g.book.save(g.book.data.duplicate(true)),"save two pending shifts")

func commit_payments() -> bool:
	if not check(cloud.pending_money() and cloud.confirmed==0 and g.sent_count<2,"wait for receipts"): return false
	var events := []
	for item in cloud.queue:
		if item.event: events.append([item.event.kind,item.event.get("id",-1)])
	var first: int = g.job
	var second: int = b.job
	if not check(events==[["begin",first],["begin",second],["job",first],["job",second]],"only the two requested jobs "+str(events)): return false
	print("PASS enqueued operations ",events)
	var retries := 0
	var waiting := false
	var serial := ""
	var items := 0
	while not cloud.queue.is_empty() and items<30:
		items += 1
		var was: int = cloud.confirmed
		var head: Dictionary = cloud.queue.front()
		var reward: bool = head.event.get("kind","")=="job"
		var owed: int = g.book.data.cash
		var published: int = g.sent_count
		await cloud.send_head()
		if not check(not cloud.errors and not cloud.trapped,"SQL response "+cloud.errors): return false
		if not check(owed==g.book.data.cash and owed==receipts[60]+receipts[64],"keep both provisional payments"): return false
		if reward and not waiting:
			if not check(cloud.queue.front().id==head.id and cloud.confirmed==was and cloud.failures==1 and published==g.sent_count,"first response lost"): return false
			serial = head.id
			retries += 1
			waiting = true
		elif reward:
			if not check(head.id==serial and cloud.confirmed==was+1 and not cloud.failures,"ack retry"): return false
			waiting = false
		if not check(cloud.confirmed==2 or (cloud.pending_money() and g.sent_count<2),"no publication between retries"): return false
	if not check(cloud.queue.is_empty() and not waiting and retries==2 and cloud.repeats==2 and not cloud.pending_money() and g.sent_count==2,"two retries, two payments and one publication"): return false
	print("PASS delayed SQL receipts ",order," attempts ",items," retries ",retries," confirmed ",cloud.confirmed," revision ",cloud.revision)
	g.cloud = null
	g.book.cloud = null
	return check(g.book.save(g.book.data.duplicate(true)),"persist confirmed ledger for restart")
