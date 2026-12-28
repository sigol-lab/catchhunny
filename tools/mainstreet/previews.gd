extends "res://tests/road.gd"
## Render the actual catalogue once, away from saved rooms and players.
## godot --script res://tools/mainstreet/previews.gd -- --tour --inspect-art
const Booth = preload("res://home/fitting.gd")
const Art = preload("res://home/decor.gd")
const Layout = preload("res://home/layout.gd")
const EDGE := 112
const DEST := "res://assets/living/previews.webp"

func start():
	if DisplayServer.get_name()=="headless" or not "--tour" in OS.get_cmdline_user_args():
		quit(1)
		return
	await town(6)
	g.hide()
	g.ui.hide()
	var booth := Booth.new()
	root.add_child(booth)
	booth.setup(EDGE*3)
	booth.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	booth.lens.far = 21.
	booth.pivot.rotation.y = -.414
	var atlas := Image.create_empty(12*EDGE,10*EDGE,false,Image.FORMAT_RGBA8)
	for k in 111:
		var item := Node3D.new()
		booth.pivot.add_child(item)
		Art.decorate(g,item,k,0)
		var size := Layout.extent(k)
		var span := maxf(size.x*.93+size.z*.45,size.y*.98+size.z*.42+size.x*.21)
		var point := Vector3.UP*size.y*.5
		var used: Rect2i
		var sample: Image
		for retry in 5:
			booth.frame(point,span*(1.13+.2*retry),.913 if size.y<.08 else .352)
			for i in 2: await RenderingServer.frame_post_draw
			sample = booth.get_texture().get_image()
			sample.convert(Image.FORMAT_RGBA8)
			used = sample.get_used_rect()
			if used.has_area() and Rect2i(Vector2i.ONE*2,sample.get_size()-Vector2i.ONE*4).encloses(used):
				break
			check(retry<4,"thumbnail "+str(k)+" "+str(used))
		item.free()
		if not used.has_area(): continue
		var crop := used.grow(2).intersection(Rect2i(Vector2i.ZERO,sample.get_size()))
		sample = sample.get_region(crop)
		sample.fix_alpha_edges()
		var ratio := (EDGE-6.)/maxf(crop.size.x,crop.size.y)
		sample.resize(roundi(crop.size.x*ratio),roundi(crop.size.y*ratio),Image.INTERPOLATE_LANCZOS)
		atlas.blit_rect(sample,Rect2i(Vector2i.ZERO,sample.get_size()),Vector2i(k%12,k/12)*EDGE+(Vector2i.ONE*EDGE-sample.get_size())/2)
	booth.shut()
	booth.free()
	atlas.fix_alpha_edges()
	if not errors:
		check(atlas.save_webp(DEST,false)==OK,"save atlas")
	await end("111 furnished previews inset RGBA "+str(atlas.get_size()))
