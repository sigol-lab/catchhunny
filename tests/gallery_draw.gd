extends "res://tests/click.gd"
## Draw real 3D frames, but use an isolated in-memory album. The first
## successful upload loses its acknowledgement and is sent again.
class Storage:
	extends RefCounted
	var token := "fixture"
	var posts := 0
	var next := 0
	var record := {}
	var identical := true
	func request_id() -> String:
		next += 1
		return "local_"+str(next)
	func query(_method: String,d: Dictionary) -> Dictionary:
		await Engine.get_main_loop().process_frame
		match d.p_action:
			"capture":
				posts += 1
				if record.is_empty():
					record = d.duplicate(true)
					return {"error":"network"}
				identical = identical and record==d
				return {"ok":true}
			"index":
				return {"ids":[record.p_id],"theme":0,"automatic":false,"picture":null,"used":3000}
			"fetch":
				return {"image":record.p_image,"info":record.p_info,"version":3}
			"edit":
				posts += 1
				return {"version":4}
		return {"error":"fixture"}

var a
var remote = preload("res://net/gallery.gd").new()
var store := Storage.new()

func replace():
	remote.reset()
	a.busy = true
	a.caption.text = "new"

func start():
	if DisplayServer.get_name()=="headless": quit(1); return
	set_meta("practice_job",40)
	root.add_child(g)
	for k in 6: await process_frame
	a = g.album
	if not g.solo or g.cloud or a.remote or g.link.active: quit(1); return
	g.set_process(false)
	g.set_physics_process(false)
	g.cloud = store
	a.remote = remote
	remote.setup(g,a)
	for t in 2:
		a.capture("old")
		if t:
			await process_frame
			check(not g.ui.visible,"during shutter")
		replace()
		for k in 5: await process_frame
		check(store.next==0 and not store.posts,"no upload from previous account "+str(t))
		check(g.ui.visible and a.busy and a.caption.text=="new","UI restored "+str(t))
		remote.reset()
	await a.capture("모의 계정")
	check(store.next==1 and store.posts==2 and store.identical and not a.busy,"same image and id on one retry")
	if not errors:
		a.screen.show()
		await remote.open()
		check(a.details.get("memo")=="모의 계정" and a.slide.texture and remote.version==3,"open same photograph")
		a.memo_field.text = "old draft"
		a.save_edit()
		replace()
		for k in 5: await process_frame
		check(a.busy and a.caption.text=="new" and store.posts==2,"no stale edit")
	remote.reset()
	g.cloud = null
	g.sound.stop_all()
	for k in 16: await process_frame
	g.free()
	if not errors: print("PASS interrupted capture before and after UI hide, retry of same WebP, open, edit interrupted during framing")
	quit(int(errors>0))
