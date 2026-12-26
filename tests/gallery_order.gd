extends "res://tests/click.gd"
## Lose the session while a frame or an album request is pending. No account
## or remote traffic is needed and the replacement user's state must survive.
class DeferredPhoto:
	extends "res://album.gd"
	signal presented(image: Image)
	func render_frame(_picture: Image,_data: Dictionary) -> Image:
		return await presented

class Queue:
	extends RefCounted
	var token := "test-session"
	var actions := []
	signal delivered(response: Dictionary)
	func query(method: String,params: Dictionary) -> Dictionary:
		assert(method=="album")
		actions.append(params.p_action)
		return await delivered

var api := Queue.new()
var remote = preload("res://net/gallery.gd").new()
var a
var photo := Image.create(44,32,false,Image.FORMAT_RGB8)

func set_current(id: String):
	remote.current = id
	remote.version = 7
	remote.original = photo
	remote.saved = {"date":"2026-01-21 00:00:00","memo":id,"frame":"꽃길"}
	a.file_list = PackedStringArray([id])
	a.moment_index = 0
	a.slide.texture = ImageTexture.create_from_image(photo)
	a.load_details()
	a.screen.show()
	check(a.memo_field.text==id and not a.has_draft(),"open "+id)

func replace():
	remote.reset()
	check(not a.busy and not a.screen.visible and not a.slide.texture and a.details.is_empty(),"hidden")
	check(a.memo_field.text=="" and a.date_field.text=="" and a.time_field.text=="" and not a.memo_field.editable,"previous fields cleared")
	check(a.notice.text=="" and a.caption.text=="" and remote.version==0,"clear prompts")
	set_current("new")
	a.busy = true
	a.caption.text = "새 계정"
	a.auto_button.disabled = true
	a.style_button.disabled = true

func intact(label: String):
	check(remote.jobs==0 and a.busy and a.caption.text=="새 계정" and a.memo_field.text=="new","late response "+label)
	check(remote.current=="new" and remote.version==7 and remote.display_id=="" and not g.home.online_photo,"no old photo "+label)
	check(a.auto_button.disabled and a.style_button.disabled,"no unlock "+label)
	remote.reset()

func start():
	g.album.free()
	g.album = DeferredPhoto.new()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.book.memory_only = true
	g.cloud = api
	a = g.album
	a.remote = remote
	remote.setup(g,a)
	for operation in ["display","remove","options","index","fetch","edit"]:
		for failure in [false,true]:
			set_current("old")
			a.announce("기존 계정")
			match operation:
				"display": a.set_picture()
				"remove":
					remote.remove_one()
					check(remote.until>0 and remote.jobs==0,"confirm once")
					remote.remove_one()
				"options": remote.options()
				"index": remote.open()
				"fetch": remote.show_one(0)
				"edit":
					a.memo_field.text = "before"
					a.save_edit()
					a.presented.emit(photo)
			check(remote.jobs==1 and api.actions.back()==operation,"waiting "+operation)
			if operation in ["fetch","index"]:
				check(a.memo_field.text=="" and not a.memo_field.editable,"no stale metadata")
			replace()
			api.delivered.emit({"error":"network"} if failure else {"ok":true,"version":8})
			intact(operation)
	set_current("old")
	remote.options()
	api.delivered.emit({"error":"network"})
	check(remote.jobs==1 and api.actions.back()=="index","retry")
	replace()
	api.delivered.emit({"error":"network"})
	intact("refresh")
	set_current("old")
	a.memo_field.text = "previous draft"
	var n := api.actions.size()
	a.save_edit()
	check(a.busy and remote.jobs==0,"frame pending")
	replace()
	a.presented.emit(photo)
	check(api.actions.size()==n,"no submission under replacement session")
	if remote.jobs: api.delivered.emit({"error":"session"})
	intact("frame")
	# Ordinary completion still sets the picture and allows the next edit.
	set_current("ok")
	a.set_picture()
	api.delivered.emit({"ok":true})
	check(g.home.online_photo and remote.display_id=="ok" and not a.busy,"ordinary frame")
	a.memo_field.text = "변경"
	a.save_edit()
	a.presented.emit(photo)
	api.delivered.emit({"version":8})
	check(remote.version==8 and a.details.get("memo")=="변경" and not a.busy,"ordinary edit")
	remote.reset()
	g.cloud = null
	g.free()
	if not errors: print("PASS 14 interrupted album operations, replaced account, successful edit and display")
	quit(int(errors>0))
