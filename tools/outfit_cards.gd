extends SceneTree
## Rebuild the transparent wardrobe atlas with the same lighting, cloth shader
## and mascot parts used in the interactive mirror. Run Godot with -- --tour.
const Outfit = preload("res://home/outfit.gd")
const Fitting = preload("res://home/fitting.gd")
const EDGE := 160
const DEST := "res://assets/outfits/cards.webp"
var booth := Fitting.new()
var g := preload("res://yard.gd").new()
var atlas := Image.create_empty(12*EDGE,7*EDGE,false,Image.FORMAT_RGBA8)
var failures := 0

func _initialize():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or not "--tour" in OS.get_cmdline_user_args():
		quit(1)
		return
	g.book.memory_only = true
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.hide()
	g.ui.hide()
	root.add_child(booth)
	booth.setup(EDGE*3)
	for p in 2:
		booth.use_doll(g,p)
		for i in Outfit.SETS.size():
			Outfit.fit(g,booth.mannequin,p,Outfit.SETS[i])
			booth.pivot.rotation.y = -.267
			booth.frame(Vector3.UP*1.015,2.17)
			await take(i,5+p)
	Outfit.fit(g,booth.mannequin,1,Outfit.PLAIN)
	await physics_frame
	var d := booth.mannequin
	var groups := [d.shirt,[d.boots[1],d.rig.toe_caps[1],d.rig.heels[1]],d.cap.get_children(),[],d.bag+d.flap]
	booth.mannequin.root.hide()
	booth.pivot.rotation.y = 0.
	for slot in 5:
		for i in Outfit.COUNTS[slot]:
			if not Outfit.tinted(slot,i) and not (slot==Outfit.HAT and i==0): continue
			var rack := Node3D.new()
			booth.add_child(rack)
			if i==0:
				for m in groups[slot]:
					var copy := MeshInstance3D.new()
					copy.mesh = m.mesh
					copy.material_override = m.material_override
					copy.transform = m.global_transform
					rack.add_child(copy)
			else:
				var piece := MeshInstance3D.new()
				piece.mesh = Outfit.model(slot,i)
				piece.material_override = Outfit.fabric(Outfit.info(slot,i).ink)
				rack.add_child(piece)
			rack.rotation.y = [-.34,.77,-.315,-.2,PI+.411][slot]
			var tilt: float = [.146,.327,.255,.155,.23][slot]
			var lo := Vector3.INF
			var hi := -Vector3.INF
			for m in rack.get_children():
				var view: Transform3D = Transform3D(Basis(Vector3.RIGHT,tilt),Vector3.ZERO)*m.global_transform
				for v in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					lo = lo.min(view*v)
					hi = hi.max(view*v)
			var center := Basis(Vector3.RIGHT,-tilt)*((lo+hi)*.5)
			booth.frame(center,maxf(hi.x-lo.x,hi.y-lo.y)*1.08,tilt)
			await take(i,slot)
			rack.free()
	if failures==0 and atlas.save_webp(DEST,false)!=OK: failures += 1
	print("PASS " if not failures else "FAIL ","wardrobe cards ",atlas.get_size()," ",failures)
	booth.shut()
	g.sound.stop_all()
	OS.delay_msec(160)
	quit(1 if failures else 0)

func take(i: int,slot: int):
	for j in 2: await RenderingServer.frame_post_draw
	var sample := booth.get_texture().get_image()
	sample.convert(Image.FORMAT_RGBA8)
	var used := sample.get_used_rect()
	if used.size.x<64 or used.position.x<=0 or used.position.y<=0 or used.end.x>=sample.get_width() or used.end.y>=sample.get_height():
		print("FAIL bounds ",slot,"/",i," ",used)
		failures += 1
	var rect := used.grow(3).intersection(Rect2i(Vector2i.ZERO,sample.get_size()))
	if not rect.has_area(): return
	sample = sample.get_region(rect)
	sample.fix_alpha_edges()
	var factor := (EDGE-10.)/maxf(rect.size.x,rect.size.y)
	sample.resize(roundi(factor*rect.size.x),roundi(factor*rect.size.y),Image.INTERPOLATE_LANCZOS)
	atlas.blit_rect(sample,Rect2i(Vector2i.ZERO,sample.get_size()),Vector2i(i,slot)*EDGE+(Vector2i.ONE*EDGE-sample.get_size())/2)
