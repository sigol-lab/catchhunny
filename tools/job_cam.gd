extends "res://tools/postcards.gd"
## Visual regression for the 15 paid expansion jobs. Use --job=50..64.
## These are directed, five-second shots. Stage the workers or the loose
## equipment for the take. Events, animation, hands, lighting, forces and
## payouts are entirely the game's, without any photo or network account.
const LENGTH := 300
var job_n := 0
var origin := Vector3.ZERO
var signs_to_hide := []

func camera(t: int,length: int,center: Vector3,eye: Vector3):
	# Suppress in-world objective prompts for the close-ups. Tank labels
	# stay visible so their live fill level can be read.
	if t==0 and job_n!=50:
		signs_to_hide = s.find_children("*","Label3D",true,false)
	for node in signs_to_hide:
		if is_instance_valid(node): node.hide()
	await super.camera(t,length,center,eye)

func start():
	var inputs := OS.get_cmdline_user_args()
	for arg in inputs:
		if arg.begins_with("--job="): job_n = int(arg.get_slice("=",1))
	if job_n<50 or job_n>64 or DisplayServer.get_name()=="headless" or "--tour" not in inputs:
		quit(2)
		return
	scout = "--scout" in inputs
	shot_folder = "res://.tests/road20/jobs/%d/"%job_n
	DirAccess.make_dir_recursive_absolute(shot_folder)
	await town()
	g.album.enabled = false
	g.solo.assist = false
	g.calendar.restore(100*2400.+994.)
	for p in 2:
		switch(p)
		key(KEY_N)
		g.life.journal.select(12)
		key(KEY_RIGHT)
		key(KEY_RIGHT)
		key(KEY_1)
		key(KEY_ENTER)
		await frames(4)
	switch(0)
	await frames(5)
	base_style(["%02d번지   /   %s의 의뢰"%[job_n+1,D.FOLK[D.resident(job_n)][0]],Names.TITLE[job_n]])
	g.cam.fov = 57.
	take = "job"
	if job_n in [50,57,64]:
		take = "tank" if job_n==50 else "float" if job_n==57 else "home"
		await moving_load()
	elif job_n==61:
		await post()
	elif await arrive(job_n):
		await prepare_stage()
		if not errors: await record_stage()
	check(recorded==(3 if scout else 150),"frame count "+str(recorded))
	check(g.book.memory_only and not g.cloud and not g.link.active,"practice only")
	await end("visual shift %d frames %d"%[job_n,recorded])

func arrange(count: int,gap:=.2,wait:=2):
	for j in count:
		drop_near(j,s.center(j)+Vector3.UP*gap)
		if wait: await run_for(wait)
	await run_for(94)

func prepare_stage():
	match job_n:
		51:
			for p in 2:
				here(p,s.LIFT+Vector3(2.44*p-1.22,0,1.69))
				g.players[p].rotation.y = (-1. if p else 1.)*.57
			drop_near(1,s.LIFT+Vector3.UP*.94)
			await run_for(20)
		52:
			await arrange(14)
			check(s.count_fixed()==14 and not g.finished,"wedding setup")
			for p in 2: here(p,s.FEET[p])
		53:
			await arrange(12)
			check(s.count_fixed()==12 and not g.finished,"studio setup")
			here(0,s.at(12.18,-34.4))
			g.players[0].rotation.y = .24
			here(1,s.switch_at(2,false))
		54:
			await arrange(12)
			check(s.count_fixed()==12 and not g.finished,"layers staged")
			for p in 2:
				here(p,s.booth(2)+Vector3(p*4.36-2.18,0,-.26))
				g.players[p].rotation.y = .89 if p==0 else -.89
		55:
			here(0,s.source(2)+Vector3.BACK*1.48)
			here(1,s.source(2)+Vector3.RIGHT*1.421)
			await run_for(5)
			click()
			await run_for(119)
			check(s.trust[2]==1.,"trust")
			if not await stage_hand(2): return
			origin = s.goods[2].position
		56:
			if not await stage_hand(4): return
			origin = s.goods[4].position
		58:
			here(0,s.control(1)+Vector3.BACK*1.45)
			here(1,s.control(2)+Vector3.BACK*1.55)
			await run_for(9)
			click()
			switch(1)
			click()
			switch(0)
			await run_for(307)
			check(s.winch==6,"two winches")
			origin = s.goods[1].position
		59:
			var base: Vector3 = s.base_of(1)
			here(0,base+Vector3.LEFT*1.278)
			here(1,base+Vector3(-1.674,0,1.004))
			await run_for(12)
		60:
			await arrange(15,.4,19)
			check(s.completed==15,"fair held by rope")
			here(0,s.FAN+Vector3.BACK*1.57)
			here(1,s.FAN+Vector3.FORWARD*1.59)
		62:
			await arrange(15,.325,26)
			check(s.ready_for_test(),"completed bridge")
			here(0,s.at(-.73,32.82))
			here(1,s.at(.73,32.82))
			await run_for(15)
			for i in 415:
				await step(Vector2.UP,Vector2.UP)
				if g.players[0].position.z<14.: break
			check(g.players[0].position.y>2.5,"on span")
		63:
			await arrange(15,.445,26)
			check(s.placements==15 and not g.finished,"wind hill")
			here(0,s.pad_q(2))
			here(1,s.handle(1)+Vector3.BACK*1.29)

func record_stage():
	for t in LENGTH:
		var f := t/float(LENGTH-1)
		var motion := Vector2.ZERO
		var other := Vector2.ZERO
		if job_n==51 and t==27: key(KEY_Q)
		if job_n==53 and t==32: g.request("pose/5")
		if job_n==53 and t>83:
			if g.players[1].position.x<s.switch_at(2,true).x-.12: other = Vector2.RIGHT
		if job_n==54:
			if t in [14,56,100,144,188]: key(KEY_Q)
			if t==237: g.request("pose/4")
		if job_n==55:
			motion = Vector2.UP*.56
			other = motion
		if job_n==56:
			motion = Vector2.DOWN*.83
			other = motion
		if job_n==59 and t in [27,58,91]:
			if t==58: switch(1)
			click()
			if t==58: switch(0)
		if job_n==60 and t==18: click()
		if job_n==62:
			motion = Vector2.UP
			other = motion
		if job_n==63 and t==18:
			switch(1)
			click()
			switch(0)
		await step(motion,other)
		var target := Vector3.ZERO
		var eye := Vector3.ZERO
		match job_n:
			51:
				target = s.LIFT+Vector3(0,1.02+s.lift_y*.88,.91)
				eye = target+Vector3(1.3-f*1.81,1.24-.67*f,6.04+.71*f)
			52:
				target = s.at(0,-35.3,1.63)
				eye = target+Vector3(6.-f*10.,3.3-f*1.74,12.19-f*4.)
			53:
				target = s.at(13.64,-34.61,1.23)
				eye = target+Vector3(-2.81+f*5.91,1.49,8.17-2.28*f)
			54:
				target = s.booth(2)+Vector3.UP*1.34
				eye = target+Vector3(-2.48+f*4.41,1.56,5.91-.65*f)
			55:
				target = s.goods[2].position+Vector3.UP*.04
				eye = target+Vector3(2.32-f*4.02,1.41+.41*f,5.07)
			56:
				target = s.goods[4].position+Vector3.UP*.16
				eye = target+Vector3(2.73-6.03*f,3.41-1.15*f,7.93)
			58:
				target = s.goods[1].position+Vector3.UP*.58
				eye = target+Vector3(6.47-3.58*f,2.38+1.67*f,-5.89-f*1.47)
			59:
				target = s.base_of(1)+Vector3(1.5+f*2.54,3.87-2.24*f,0)
				eye = target+Vector3(-5.+8.*f,2.+f*1.4,13.75-3.18*f)
			60:
				target = s.at(0,-20.6,2.48)
				eye = target+Vector3(-4.21+f*8.4,-1.16+.38*f,15.64+2.81*f)
			62:
				target = (g.players[0].position+g.players[1].position)*.5+Vector3.UP*.61
				eye = target+Vector3(2.34-3.65*f,3.64-2.28*f,-8.24+f*2.8)
			63:
				target = s.at(0,31.09,5.9)
				eye = target+Vector3(13.72-9.*f,2.26+f*3.46,16.85)
		await camera(t,LENGTH,s.to_global(target),s.to_global(eye))
	match job_n:
		51: check(s.lift_y>=s.HEIGHT-.05 and s.goods[1].position.y>s.HEIGHT+.5 and g.players[0].position.y>2.95 and g.players[1].position.y>2.95,"elevator arrival")
		52: check(s.circuit==3 and s.runner.visible and s.dancers[0].visible,"wedding lights")
		53: check(s.exposed==4,"cue and effects")
		54: check(s.complete_bits==4,"cake assembled")
		55: check(s.hand.has(2) and s.goods[2].position.distance_to(origin)>2.,"rescue")
		56: check(s.hand==[4,4] and s.goods[4].position.distance_to(origin)>3.,"flood")
		58: check(s.goods[1].position.z>origin.z+3.,"reel")
		59: check(s.fallen&2!=0,"fall right")
		60: check(s.completed==18,"bouncy park")
		62: check(s.sag_max>.09 and g.players[0].position.z< -2.,"bridge contact")
		63: check(s.rpm[2]>.17 and s.rpm[1]>.17,"energy")
