extends "res://tests/solo_entry.gd"
## F5 uses the real key handler, chooser button and scene reload. After
## every swap it must be impossible to spend practice coins on a real town.
func tap(code: Key):
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e,true)

func run():
	var trials := 100 if "--long" in OS.get_cmdline_user_args() else 14
	set_meta("practice_job",41)
	change_scene_to_file("res://yard.tscn")
	await wait_frames(18)
	var baseline := 0
	var first := -1
	var orphans := -1
	var peak := 0
	var ids := {}
	const Outfit = preload("res://home/outfit.gd")
	for k in trials:
		var old = current_scene
		check(old and old.solo and old.online and not old.cloud and not old.link.active,"original solo")
		if failures: break
		if k==0:
			tap(KEY_O)
			old.wardrobe.choose(6)
			tap(KEY_ENTER)
			tap(KEY_F2)
			tap(KEY_O)
			old.wardrobe.choose(7)
			tap(KEY_ENTER)
			tap(KEY_F2)
		var job = old.Job
		var dest := [41,job.MOVE,job.BIG_MOVE,job.TEST_YARD,job.MACHINES,44,
			job.TEST_YARD,job.TEST_YARD,41,job.TEST_YARD,41,41,job.TEST_YARD,41]
		var index := k%dest.size()
		if k>=6 and (k-1)%14>=6:
			tap(KEY_F)
			await wait_frames(3)
		tap(KEY_F2)
		tap(KEY_F3)
		tap(KEY_F4)
		check(old.my==1 and not old.solo.assist,"toggles "+str(k))
		old.book.data.cash = k+1
		old.book.data.rows.append([k])
		tap(KEY_F5)
		check(old.solo.chooser.visible,"chooser "+str(k))
		var options: Array = old.solo.chooser.get_children().filter(func(node): return node is Button)
		check(options.size()==dest.size()+1,"all practice shortcuts")
		if failures: break
		ids[options[index].text] = true
		press(options[index])
		await wait_frames(15)
		var g = current_scene
		check(not is_instance_valid(old) and g and g.solo and g.job==dest[index],"scene reload "+str(k))
		if failures: break
		check(g.my==0 and not g.seat.has(true) and not g.solo.chooser.visible and g.solo.assist and g.solo.follow==(index<6),"new crew "+str(k))
		check(not g.cloud and not g.link.active and not g.book.cloud and not g.album.remote and not g.album.enabled,"no external state")
		check(g.dolls[0].look==Outfit.SETS[6] and g.dolls[1].look==Outfit.SETS[7],"keep practice outfits "+str(k))
		check(g.book.memory_only and g.book.data.cash==100000 and g.book.data.rows.is_empty(),"new purse "+str(k))
		if (k+1)%14==0:
			var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			var lost := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			var used := OS.get_static_memory_usage()
			if first<0:
				first = nodes
				baseline = used
				orphans = lost
			peak = maxi(used,peak)
			print("after ",k+1," nodes ",nodes," orphans ",lost," memory ",used)
			check(lost<=orphans and nodes<=first+5 and peak<=1.1*baseline,"bounded at gate "+str(k))
		if failures: break
	check(ids.size()==14,"all menu entries")
	if current_scene: current_scene.sound.stop_all()
	await wait_frames(5)
	if not failures: print("PASS ",trials," F5 clicks, all 14 layouts, fresh crew, wallet and no connections")
	quit(int(failures>0))
