extends "res://tests/fleet.gd"
## Two copies of the world. Entry, operating modes, auxiliary inputs, release,
## passenger and all joint poses go through the same calls as a live session.
var start_pos := Vector3.ZERO

func board(r: Rig,pn: int):
	g.players[pn].position = r.to_global(Vector3((r.spec[0]*0.5+0.76)*(-1 if pn else 1),0.08,r.spec[5]))
	await advance(2)
	g.act(pn,"ride")
	check(g.seat[pn] and r.mounted(pn),"board "+str(r.kind))

func drive(stick: Vector2,count: int,click:=false,pn:=0):
	g.motion[pn] = stick
	g.acting[pn] = click
	await advance(count)
	g.motion[pn] = Vector2.ZERO
	g.acting[pn] = false

func start():
	view.own_world_3d = true
	root.add_child(view)
	root.add_child(g)
	view.add_child(peer)
	peer.my = 1
	peer.online = true
	for node in [g,peer]:
		node.create_game(false)
		node.setup_work()
	g.configure_work(g.Job.MACHINES,false)
	yard = g.site
	await advance(4)
	sync()
	check(yard.rigs.size()==12 and g.live_frame().size()<1080,"machine count and budget")
	for r in yard.rigs:
		var n: int = r.kind-Rig.LADDER
		start_pos = r.position
		await board(r,0)
		check_model(r)
		if r.two_seats():
			await board(r,1)
		g.act(0,"strap")
		check(r.operating or r.blade_down,"Q "+r.NAMES[r.kind])
		match r.kind:
			Rig.LADDER,Rig.SKYLIFT:
				g.act(1,"grab")
				check((yard.lamp_bits&(1<<n))==0,"no remote switch")
				await drive(Vector2.UP,77 if n==0 else 93)
				if not n:
					await drive(Vector2.UP,74,false,1)
				var basket: Vector3 = r.bucket.global_position
				check(basket.y>3.6 and absf(r.bucket.global_basis.y.y-1)<0.01,"level passenger platform")
				check(g.players[1].position.distance_to(basket)<0.6,"passenger on basket")
				g.act(1,"grab")
				check((yard.lamp_bits&(1<<n))!=0,"platform lamp "+str(basket)+" switch "+str(yard.plugs[n].position))
				await drive(Vector2.LEFT,21)
				check(r.bucket.global_position.distance_to(basket)>0.2,"swing or slide")
				g.act(1,"ride")
				check(g.seat[1],"must lower platform before leaving")
				g.act(0,"recover")
				check(r.operating and r.tool.raised(),"recovery cannot teleport passenger")
			Rig.LOADER:
				g.act(0,"grab")
				check(r.snare==0,"scoop rock "+str(r.tool.tip_position())+" "+str(yard.goods[0].position))
				await drive(Vector2.UP,118)
				check(yard.goods[0].position.y>3.3,"lift rock")
				var dump: Rig = yard.rigs[3]
				var previous := dump.transform
				var tip: Vector3 = r.tool.tip_position()
				dump.rotation.y = PI/2
				dump.position = Vector3(tip.x-1.496,0,r.position.z+3.62)
				dump.force_update_transform()
				check(not r.test_move(r.transform,Vector3.ZERO,null,0.002,true),"body clearance on transfer")
				await drive(Vector2.LEFT,54)
				check(r.snare<0 and yard.cargo_count(dump)==2,"deposit bucket in truck")
				dump.transform = previous
				await advance(2)
			Rig.TIPPER:
				await drive(Vector2.UP,80)
				check(yard.cargo_count(r)==2,"closed tailgate holds both loads")
				g.act(0,"grab")
				await advance(41)
				check(yard.cargo_count(r)==0 and yard.state[1]==yard.LOOSE,"unload")
				check(r.height>0.45 and yard.goods[1].position.z>r.position.z+3.2,"tip under gravity")
				await drive(Vector2.DOWN,90)
			Rig.MIXER,Rig.FIRE:
				await drive(Vector2.RIGHT,48)
				await drive(Vector2.ZERO,27,true)
				check((yard.pouring if n==4 else yard.water)<0.01,"missed arc "+str(n))
				await drive(Vector2.LEFT,48)
				await drive(Vector2.ZERO,188,true,1)
				check((yard.pouring if n==4 else yard.water)>0.99,"pour "+str(n))
				check(r.sway.x<0.91,"consume fluid")
				var remaining: float = r.sway.x
				g.act(0,"recover")
				check(is_equal_approx(remaining,r.sway.x),"recovery does not refill tank")
				g.act(0,"strap")
				await advance(2)
				g.act(0,"punch")
				check(r.sway.x==1,"refill")
			Rig.SWEEPER,Rig.ROLLER,Rig.DOZER:
				if n==7:
					g.act(0,"grab")
					check(r.magnetic,"intensity")
				if n==8:
					g.act(0,"grab")
					check(r.tilt>0.4,"blade angle")
					g.act(0,"grab")
					g.act(0,"grab")
				await drive(Vector2.UP,221)
				check_tracks_moved(r)
				check(r.position.distance_to(start_pos)>8.9,"mobile travel "+str(n))
				if n==6:
					check(yard.dirt==255,"all litter "+str(yard.dirt))
				if n==7:
					check(yard.rolled==255,"all strips")
				if n==8:
					check(yard.goods[2].position.z<9,"pushed box "+str(yard.goods[2].position))
			Rig.LOGGER:
				await drive(Vector2.DOWN,41)
				g.act(0,"grab")
				check(r.snare==3,"log grab "+str(r.tool.tip_position()))
				await drive(Vector2.UP,99)
				g.act(0,"punch")
				await drive(Vector2.UP,42)
				await drive(Vector2.LEFT,64)
				check(yard.goods[3].position.y>2.2 and absf(yard.goods[3].position.x-r.position.x)>2.3,"log swivel")
				g.act(0,"grab")
				check(r.snare<0 and yard.state[3]==yard.LOOSE,"drop logs")
			Rig.AUGER:
				await drive(Vector2.DOWN,102)
				check(r.height>0 and yard.holes==0,"no boring without rotation")
				await drive(Vector2.DOWN,135,true)
				check(r.height< -0.85 and yard.holes==1,"bore")
				g.act(0,"strap")
				check(r.operating,"no driving with drill underground")
				await drive(Vector2.UP,181)
			Rig.REFUSE:
				g.act(0,"grab")
				check(r.snare==4,"collect bin")
				g.act(0,"punch")
				check(not r.blade_down,"no crushing before lift")
				await drive(Vector2.UP,74)
				g.act(0,"punch")
				await advance(16)
				g.act(0,"strap")
				g.act(0,"recover")
				g.act(0,"grab")
				check(r.operating and r.blade_down and r.snare==4,"finish compaction before release")
				await advance(80)
				check(yard.goods[4].get_child(0).shape.size.y<0.55,"compressed cargo footprint")
				check(yard.amount[4]==1 and r.snare<0 and yard.state[4]==yard.LOOSE,"crush and unload")
		sync()
		if r.operating or r.blade_down:
			g.act(0,"strap")
		await advance(187 if n<2 else 55)
		await drive(Vector2.UP,62)
		await advance(74)
		check(r.position.distance_to(start_pos)>0.75,"drive "+str(n))
		if r.two_seats():
			g.act(1,"ride")
		g.act(0,"ride")
		check(not g.seat.has(true),"exit "+str(n))
		print("Checked ",r.NAMES[r.kind],"  ",r.position)
	sync()
	check(peer.site.lamp_bits==3 and peer.site.rolled==255 and peer.site.dirt==255 and peer.site.holes==1,"guest results")
	check(not g.finished and g.work_done==0,"no rewards in training")
	g.configure_work(g.Job.TEST_YARD,false)
	yard = g.site
	var digger: Rig = yard.rigs[4]
	await board(digger,0)
	g.act(0,"strap")
	g.act(0,"punch")
	var last := digger.reach
	await drive(Vector2(0.5,-0.87),42,true)
	check(digger.reach>last+0.3 and digger.tilt>0.3,"manual hydraulic reach and curl")
	await drive(Vector2(-0.5,0.76),60)
	check(digger.yaw_arm>0.16 and digger.height<1,"manual rotation/lowering")
	g.act(0,"recover")
	g.act(0,"strap")
	await drive(Vector2.ZERO,38,true)
	check(digger.snare==1,"bucket scoop on contact")
	await drive(Vector2.ZERO,34)
	check(yard.goods[1].position.y>1.8,"carry material on return")
	g.act(0,"grab")
	check(yard.state[1]==yard.LOOSE,"drop from digger")
	g.act(0,"ride")
	var fork: Rig = yard.rigs[3]
	await board(fork,0)
	await drive(Vector2.UP,75)
	await advance(49)
	g.act(0,"strap")
	g.act(0,"grab")
	check(fork.snare==0,"lift pallet "+str(fork.bucket.global_position))
	await drive(Vector2(0.23,-1),88)
	check(yard.goods[0].position.y>1.53 and fork.tilt>0.07,"tilted hydraulic pallet")
	g.act(0,"grab")
	check(fork.snare<0 and yard.state[0]==yard.LOOSE,"release pallet")
	g.act(0,"ride")
	var crane: Rig = yard.rigs[Rig.CRANE]
	await board(crane,0)
	g.act(0,"strap")
	g.act(0,"punch")
	g.act(0,"grab")
	check(crane.magnetic and crane.snare==3,"magnet connects to the block")
	g.act(0,"grab")
	await drive(Vector2.UP,53,true)
	check(crane.snare==3 and yard.goods[3].position.y>1.54,"second press lifts instead of dropping")
	await drive(Vector2.LEFT,33)
	g.act(0,"punch")
	check(crane.snare<0 and yard.state[3]==yard.LOOSE,"release with G")
	g.act(0,"ride")
	var winch: Rig = yard.rigs[Rig.TOW]
	await board(winch,0)
	g.act(0,"strap")
	await advance(2)
	g.act(0,"grab")
	check(winch.snare==2,"hook test cargo")
	g.act(0,"strap")
	check(winch.operating,"cannot drive dragging a long hook")
	g.act(0,"grab")
	await drive(Vector2.ZERO,66,true)
	g.act(0,"strap")
	await advance(6)
	check(not winch.operating and yard.state[2]==yard.CARGO,"latch winch to deck")
	g.act(0,"strap")
	g.act(0,"punch")
	await drive(Vector2.DOWN,101)
	g.act(0,"punch")
	check(winch.snare<0 and yard.state[2]==yard.LOOSE and yard.goods[2].position.z>winch.position.z+4.28,"reverse winch and release")
	sync()
	if not errors:
		print("PASS two-seat machinery, all 12 attachments, manual hydraulics and remote poses")
	quit(int(errors!=0))
