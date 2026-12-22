extends SceneTree
# Bed-level fixtures complement the end-to-end player-only replays.
const Game = preload("res://net/session.gd")
var g := Game.new()
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok: bool, details: String):
	if not ok:
		failures += 1
		print("FAIL ",details)

func steps(count: int):
	for n in count:
		await physics_frame
		g.tick(1.0/60.0)

func fixture(i: int, at: Vector3, motion := Vector3.ZERO):
	g.configure_work(3,false)
	var b := g.loads[i]
	b.position = g.truck.to_global(at+Vector3.UP*(g.Catalog.DATA[i][2].y*0.5))
	b.force_update_transform()
	b.sleeping = false
	b.linear_velocity = motion
	b.angular_velocity = Vector3.ZERO
	g.players[0].position = g.truck.to_global(Vector3(-2.16,0.05,1.44))

func run():
	root.add_child(g)
	g.create_game(true)
	g.setup_work()
	g.book.path = "res://.tests/drop_%d.json"%OS.get_process_id()
	fixture(4,Vector3(-0.68,2.25,1.71))
	var desk := g.loads[4]
	var height := desk.position.y
	await steps(13)
	g.act(0,"strap")
	check(desk.position.y<height-0.1 and desk.linear_velocity.y< -1.2 and g.packed_count()==0 and not g.straps_on,"fall freely before contact")
	var time := 13
	while g.bay[4]<0 and time<108:
		await steps(1)
		time += 1
	check(time>25 and time<108 and g.bay[4]==2 and desk.freeze,"bed landing")
	g.act(0,"strap")
	check(g.straps_on and g.packed_count()==1,"belt after landing")
	fixture(4,Vector3(-0.817,1.38,1.71))
	await steps(106)
	check(g.bay[4]<0 and not desk.freeze,"caught on rail")
	check(absf(desk.basis.y.y)<0.99 or g.truck.to_local(desk.position).y>1.393,"rail actually tilts table")
	fixture(0,Vector3(0,0.984,1.71))
	check(g.available_slot(0)>=0 and not g.catch_in_bed(0),"hover is not contact")
	await steps(35)
	check(g.packed_count()==2,"large load occupies two spaces")
	fixture(7,Vector3(0.65,1.94,2.1),Vector3(0,0,4.1))
	await steps(115)
	var drawer := g.loads[7]
	check(g.bay[7]==g.FREE and not drawer.freeze and g.truck.to_local(drawer.position).z>3.06,"retained momentum carries drawers past tail")
	if not failures:
		print("PASS actual bed contact after ",time," frames, belt, rail, hover, two slots, missed throw")
	quit(mini(1,failures))
