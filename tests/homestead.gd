extends "res://tests/showcase.gd"
## Actual in-memory plot edits with two users and the rendering meshes.
const Layout = preload("res://home/layout.gd")
const Art = preload("res://home/decor.gd")
const Catalog = preload("res://village/collection.gd")

func furniture(k: int):
	var key: String = "plot_"+Art.FITTINGS[k-20]
	var mesh := Catalog.shape("homestead",key)
	check(mesh!=null,"kit "+key)
	if not mesh: return
	var size := Layout.extent(k)
	var bounds := mesh.get_aabb()
	if k==39:
		check(bounds.size.x<2.84 and bounds.size.z<2.84,"crown "+key)
	else:
		check(bounds.size.x<size.x+.024 and bounds.size.z<size.z+(.193 if k==21 else .035),"footprint "+key+" "+str(bounds.size))
	check(bounds.position.y>-.02 and bounds.size.y<size.y+.046,"height "+key+" "+str(bounds))
	var uv: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	var tint := 0
	for mark in uv:
		if mark.y<-.08: tint += 1
	check(tint>0 and tint<uv.size(),"separate paint "+key)
	var initial := mesh.surface_get_material(0)
	for shade in Layout.PIGMENT.size():
		var prop := StaticBody3D.new()
		g.add_child(prop)
		Art.decorate(g,prop,k,shade)
		Art.collider(g,prop,k)
		var part: MeshInstance3D = prop.get_child(0)
		var material: Material = Catalog.dyed("#"+Layout.PIGMENT[shade]) if shade else null
		check(part.mesh==mesh and not part.transform.origin and part.material_override==material,"tint "+key+" "+str(shade))
		if k==22 or k==33:
			check(prop.get_child_count()==3,"posts "+key)
			var a: CollisionShape3D = prop.get_child(1)
			var b: CollisionShape3D = prop.get_child(2)
			var width: float = b.position.x-a.position.x-a.shape.size.x
			check(is_equal_approx(width,1.68 if k==22 else 3.68),"walk and drive "+key)
		elif Layout.layer(k)==2:
			var collider: CollisionShape3D = prop.get_child(1)
			check(prop.get_child_count()==2 and collider.shape.size==size and collider.position.is_equal_approx(Vector3.UP*size.y*.5),"collider "+key)
		else:
			check(prop.get_child_count()==1,"no raised physics "+key)
		prop.free()
	check(mesh.surface_get_material(0)==initial,"neighbour paint "+key)

func sight(home):
	var pan := Vector3(-6.,.08,3.2)
	home.sightline(pan)
	check(home.attic.visible and home.barn_roof.visible and home.rafters.visible,"street view")
	home.sightline(Vector3(-7.,.05,-4.))
	check(not home.attic.visible and home.barn_roof.visible,"cut house")
	home.sightline(Vector3(.39,.05,-2.9))
	check(not home.barn_roof.visible and home.attic.visible,"cut shed")
	home.sightline(Vector3(8.,.05,-4.))
	check(not home.rafters.visible and home.barn_roof.visible,"cut garage")
	home.sightline(pan)
	g.players[0].position = pan
	g.players[1].position = Vector3(-6.,.08,-5.)
	g.cam.position = Vector3(-6.,4.3,3.1)
	home.see_inside(g.cam,g.players)
	check(not home.attic.visible and home.barn_roof.visible and home.rafters.visible,"guest behind cottage")
	home.decorating = true
	home.sightline(pan)
	home.see_inside(g.cam,g.players)
	check(not home.attic.visible and not home.barn_roof.visible and not home.rafters.visible and not home.welcome.visible,"edit above")
	home.decorating = false
	g.players[1].position = Vector3(.98,.05,3.2)
	g.players[0].position = Vector3(-.98,.05,3.2)
	g.cam.position = Vector3(0.,3.,8.9)
	home.sightline(pan)
	home.see_inside(g.cam,g.players)
	check(home.attic.visible and home.faded.is_empty(),"restore roofs")

func store_corner(id: int):
	var row: Array = g.home.layout.rows[id-1].duplicate()
	row[Layout.OUT] = 0
	g.home.issue(0,"set,"+",".join(PackedStringArray(row)))

func changes(home):
	var funds: int = g.book.data.cash
	var minted: Array = g.book.data.rows.duplicate(true)
	check(not Layout.clean(g.home.layout).is_empty(),"original save")
	# Two structural walls meet at the rear left. Taking one is safe.
	store_corner(1)
	check(home.ceiling_supported and g.home.layout.rev==1,"one support")
	store_corner(9)
	home.sightline(Vector3(0,1.,4.))
	check(not home.ceiling_supported and not home.attic.visible and g.home.layout.rev==2,"empty corner")
	g.home.issue(0,"undo")
	home.sightline(Vector3(0,1.,4.))
	check(home.ceiling_supported and home.attic.visible and g.home.layout.rev==3,"undo wall")
	g.home.issue(0,"undo")
	check(g.home.layout.rev==4 and g.book.data.cash==funds and g.book.data.rows==minted,"no debit")
	var restored := Layout.clean(JSON.parse_string(JSON.stringify(g.home.layout)))
	check(not restored.is_empty(),"plot codec")
	home.apply(restored)
	check(home.ceiling_supported and home.pieces.size()==33,"restored")
	var album: Sprite3D = home.pictures[33]
	var image := Image.create(16,9,false,Image.FORMAT_RGB8)
	image.fill(Color("49adcf"))
	home.show_photo(image)
	check(album.visible and album.texture==home.frame_image and is_equal_approx(album.texture.get_width()*album.pixel_size,1.62),"photo width")
	home.show_photo(null)
	check(not album.visible and not album.texture,"remove photo")

func start():
	super.start()
	physics_frame.disconnect(step)
	check(g.book.memory_only and not g.cloud and not g.link.active,"sandbox")
	if not g.field_art.enabled:
		print("FAIL use --inspect-art")
		quit(1)
		return
	scene(6)
	var home = g.home.space
	await physics_frame
	for k in range(20,41): furniture(k)
	sight(home)
	changes(home)
	check(g.field_art.skipped==0,"all shapes")
	for k in ["attic","gambrel","canopy","bolster","bee"]:
		check(g.field_art.placed.has("plot_"+k),"mounted "+k)
	if not errors: print("PASS homestead 21 shapes, 147 finishes, portals, 5 exterior parts, roof occlusion, support, edit, undo and album")
	g.sound.stop_all()
	g.online = false
	g.started = false
	if DisplayServer.get_name()!="headless": await create_timer(.2).timeout
	quit(mini(1,errors))
