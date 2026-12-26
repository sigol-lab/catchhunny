extends SceneTree
## Serialize a full town, full storage and two bulky job records. Use the
## actual save queue, but never issue an HTTP request or use a player token.
const Store = preload("res://net/cloud.gd")
var cloud := Store.new()
var issues := 0
var finished := false
var encoded := ""
var samples := PackedInt64Array()
var ready := PackedInt64Array()
var start := 0
var n := 35 if "--long" in OS.get_cmdline_user_args() else 6

func _initialize():
	call_deferred("run")

func check(ok: bool,label: String):
	if not ok:
		print("FAIL ",label)
		issues += 1

func payload() -> Dictionary:
	var street := []
	for j in 1536:
		street.append([j+1,j%77,-660+(j%64)*20,-540+(j/64)*15,j%24,j%10,1,j+1])
	var room := []
	for j in 288:
		room.append([j+1,67,-1100+(j%40)*78,-1554+j/40*68,j%24,j%7,1,j+1])
	var pieces := []
	for i in 160:
		pieces.append([i,-1,.7924,-2.4749,75.04,.0018,-.00004,.302,.43021,"이사 · 부두"])
	var saved := {"items":pieces}
	return {"cash":4900,"rows":[["",0,"private local entry",4900,4900]],"owned":[1],
		"village":{"last":1536,"rev":1536,"rows":street},"plot":{"wings":3,"rev":288,"rows":room},
		"shifts":{"3":saved,"48":saved.duplicate(true)},"village_seconds":10778.25,"tanks":{}}

func format(params: Dictionary):
	encoded = await cloud.pack_commit(params)
	finished = true

func run():
	root.add_child(cloud)
	cloud.set_process(false)
	cloud.town = "isolated"
	var save := payload()
	check(cloud.enqueue(save),"accept")
	var first := cloud.queue.front() as Dictionary
	var params := {"p_request":first.id,"p_state":first.state,"p_event":first.event,"p_revision":1,"p_close":false}
	var expected := JSON.stringify(params)
	check(not expected.contains("private local") and expected.to_utf8_buffer().size()>55000,"only game state")
	for i in n:
		finished = false
		start = Time.get_ticks_usec()
		format(params)
		samples.append(Time.get_ticks_usec()-start)
		save.village.rows[0][4] = (i+1)%24
		save.village_seconds += 35
		while not finished: await process_frame
		ready.append(Time.get_ticks_usec()-start)
		check(encoded==expected,"immutable on later movement")
		await process_frame
	samples.sort()
	ready.sort()
	print("bytes ",expected.to_utf8_buffer().size()," n ",n," input us ",samples[n/2],"/",samples[n*95/100],"/",samples[-1]," wall us ",ready[n/2],"/",ready[n*95/100],"/",ready[-1])
	check(cloud.encoders.is_empty(),"reader joined")
	var short := {"p_state":{"plot":{"rows":[]}},"p_event":{}}
	check(await cloud.pack_commit(short)==JSON.stringify(short),"small checkpoint")
	check(await cloud.pack_commit({"p_state":null})=='{"p_state":null}',"heartbeat")
	finished = false
	format(params)
	cloud.writer_generation += 1
	while not finished: await process_frame
	check(encoded.is_empty() and cloud.encoders.is_empty(),"drop stale room")
	finished = false
	format(params)
	root.remove_child(cloud)
	await process_frame
	await process_frame
	check(cloud.encoders.is_empty() and finished and encoded.is_empty(),"teardown during encoding")
	cloud.queue.clear()
	cloud.free()
	if not issues: print("PASS isolated large snapshots, unchanged bytes, independent live state, rejoin and teardown")
	quit(int(issues>0))
