extends "res://tests/click.gd"
## Every colour on both rigs, hostile/malformed payloads and interrupted
## private preference saves. No network, account, or public wallet.
const O = preload("res://home/outfit.gd")
var remote := preload("res://net/gallery.gd").new()

class Replies:
	extends RefCounted
	signal arrived(result: Dictionary)
	var token := "temporary"
	var calls := []
	func query(method: String,params: Dictionary) -> Dictionary:
		assert(method=="album")
		calls.append(params)
		return await arrived

func check_cards():
	var cards := Image.load_from_file("res://assets/outfits/cards.webp")
	check(cards!=null and cards.get_size()==Vector2i(1920,1120),"wardrobe atlas")
	if not cards or errors: return
	var total := 0
	for row in 7:
		for col in 12:
			var item := row>=O.SET
			if not item and col<O.COUNTS[row]:
				item = O.tinted(row,col) or row==O.HAT and col==0
			var box := cards.get_region(Rect2i(col*160,row*160,160,160)).get_used_rect()
			check(box.has_area()==item,"thumbnail "+str([col,row]))
			if not item: continue
			check(box.position.x>0 and box.position.y>0 and box.end.x<160 and box.end.y<160,"padding "+str([col,row]))
			total += 1
	check(total==69,"45 items and 24 character previews")

func exercise_catalog():
	var inventory := {}
	var total := 0
	var bodies := [g.players[0].get_child_count(),g.players[1].get_child_count()]
	var masks := [g.players[0].collision_mask,g.players[1].collision_mask]
	g.book.data.owned.append(2)
	for p in 2:
		var d: Dictionary = g.dolls[p]
		var rig = d.rig
		for slot in 5:
			for item in O.COUNTS[slot]:
				check(not O.title(slot,item).is_empty(),"label")
				for ink in O.COLORS.size():
					var look := O.PLAIN.duplicate()
					look[slot] = item
					look[slot+5] = ink
					look[O.BASE] = (ink+item)%O.COLORS.size()
					g.outfits.show(g,p,look)
					total += 1
					check(d.look==look and d.cap.visible==(look[O.HAT]==0),"shared beret")
					check(d.hood[0].material_override==g.paint(O.ink(g,p,look,O.BASE)),"hood and ears")
					check(d.boots[0].visible==(look[O.BOOT]==0) and rig.toe_caps[1].visible==d.boots[0].visible,"no doubled sole")
					check(d.bag[0].visible==(look[O.BAG]==0) and d.shirt[0].visible==(look[O.COAT]==0),"restore stock")
					if item<O.FIRST[slot]: continue
					for piece in d.pieces[slot]:
						inventory[piece.mesh.resource_name] = true
						check(piece.visible and piece.mesh==O.model(slot,item),"look mesh")
						check(piece.material_override==O.fabric(O.ink(g,p,look,slot)),"look dye")
						var parent = piece.get_parent()
						check(parent in [rig.torso,d.head] or parent in rig.ankles,"attachment")
						check(piece.transform==Transform3D.IDENTITY,"origin")
		g.outfits.show(g,p,O.PLAIN)
		check(rig.skeleton.get_bone_count()==28 and rig.sleeves.size()==24,"arm mesh and work sleeve")
		check(d.pieces.size()==5 and d.pieces[O.BOOT].size()==2 and d.cap.visible,"bounded parts")
		check(g.players[p].get_child_count()==bodies[p] and g.players[p].collision_mask==masks[p],"physics unaffected")
	check(inventory.size()==41 and total==1248,"every artistic item "+str([inventory.size(),total]))
	g.outfits.show(g,0,O.SETS[1])
	g.outfits.show(g,1,O.PLAIN)
	g.decorate()
	check(not g.hats[0].visible and g.hats[1].visible,"purchase honours individual hats")
	g.book.data.owned.erase(2)
	g.decorate()
	check(not g.hats[1].visible and g.dolls[0].pieces[O.HAT][0].visible,"unowned")
	check(g.paint(g.COATS[0]).albedo_color==Color(g.COATS[0]),"unmodified material")
	print("Items ",inventory.size()," fittings ",total," fabric materials ",O.materials.size())

func wire():
	var wardrobe = g.outfits
	for bad in [null,true,[],{},["a"],Vector2.ZERO]:
		check(O.read(bad).is_empty(),"bad type")
	for i in 11:
		for v in [null,false,{},[],NAN,INF,-1,1.5,"2",O.COUNTS[i] if i<5 else 13]:
			var test := O.PLAIN.duplicate()
			test[i] = v
			check(O.read(test).is_empty(),"slot "+str(i))
	for p in 2:
		g.my = p
		wardrobe.mine = O.SETS[4].duplicate()
		wardrobe.start(g)
		var valid := PackedByteArray(wardrobe.PREFIX+O.SETS[1])
		var unknown := valid.duplicate()
		unknown[1] += 1
		var wrong_slot := valid.duplicate()
		wrong_slot[2] = 255
		for packet in [valid.slice(1),valid+valid,unknown,wrong_slot]:
			g.on_packet("U",packet)
		wardrobe.flush(g)
		check(wardrobe.worn[1-p]==O.PLAIN and wardrobe.mine==O.SETS[4],"bad packet")
		g.on_packet("U",valid)
		g.on_packet("U",PackedByteArray(wardrobe.PREFIX+O.SETS[7]))
		g.on_packet("U",unknown)
		wardrobe.flush(g)
		check(wardrobe.worn[p]==O.SETS[4] and wardrobe.worn[1-p]==O.SETS[7],"only newest valid peer look")
		g.on_packet("U",valid)
		wardrobe.start(g)
		wardrobe.flush(g)
		check(wardrobe.worn[p]==O.SETS[4] and wardrobe.worn[1-p]==O.PLAIN,"clean reconnect")
	g.my = 0

func account():
	var api := Replies.new()
	g.cloud = api
	g.album.remote = remote
	remote.setup(g,g.album)
	var looks = g.outfits
	remote.reset()
	remote.refresh()
	api.arrived.emit({"ids":[],"controls":{},"theme":0,"automatic":false,"used":0,"picture":null,"outfit":O.SETS[0],"outfit_revision":3.})
	check(looks.worn[0]==O.SETS[0] and looks.version==3,"private index")
	var w = g.wardrobe
	w.open()
	w.choose(2)
	w.apply()
	w.apply()
	w.choose(4)
	check(w.busy and w.draft==O.SETS[2] and looks.saving and looks.worn[0]==O.SETS[0],"no double-confirm or preview leak")
	check(api.calls.size()==2 and api.calls.back().p_info==O.SETS[2] and api.calls.back().p_version==3,"private RPC")
	api.arrived.emit({"error":"network"})
	check(w.visible() and not w.busy and looks.mine==O.SETS[0],"fail keeps old")
	w.apply()
	api.arrived.emit({"error":"conflict","outfit":O.SETS[8],"outfit_revision":4.})
	check(w.visible() and w.draft==O.SETS[2] and looks.mine==O.SETS[8] and looks.version==4,"concurrent edit")
	w.apply()
	api.arrived.emit({"ok":true,"outfit":O.SETS[2],"outfit_revision":5.})
	check(not w.visible() and looks.worn[0]==O.SETS[2],"ack")
	g.my = 1
	looks.start(g)
	check(looks.worn==[O.PLAIN,O.SETS[2]],"account follows role swap")
	w.open()
	w.choose(5)
	w.apply()
	w.dismiss()
	remote.reset()
	looks.load_index(g,{"outfit":O.SETS[9],"outfit_revision":0})
	api.arrived.emit({"ok":true,"outfit":O.SETS[5],"outfit_revision":6})
	check(looks.worn==[O.PLAIN,O.SETS[9]] and remote.jobs==0 and not looks.saving,"late response ignored after logout")
	remote.reset()
	looks.load_index(g,{"outfit":[4,5],"outfit_revision":0})
	var result: String = await looks.equip(g,1,O.SETS[2])
	check(result=="unavailable" and looks.mine==O.PLAIN,"bad data preserved")
	remote.reset()
	looks.load_index(g,{"theme":0})
	result = await looks.equip(g,1,O.SETS[3])
	check(result=="session" and looks.worn[1]==O.SETS[3],"1.1 server without preference fields")
	check(await looks.equip(g,0,O.SETS[0])=="invalid","cannot equip other account")
	remote.reset()
	remote.refresh()
	api.arrived.emit({"error":"network"})
	var index := api.calls.size()
	w.open()
	w.choose(6)
	w.apply()
	check(api.calls.size()==index+1 and api.calls.back().p_action=="index","retry once on open")
	api.arrived.emit({"error":"network"})
	w.apply()
	check(api.calls.size()==index+2 and api.calls.back().p_action=="index","explicit retry")
	api.arrived.emit({"ids":[],"theme":0,"automatic":false,"picture":null,"used":0,"outfit":O.SETS[0],"outfit_revision":2})
	w.apply()
	check(w.visible() and not looks.saving and w.draft==O.SETS[6] and looks.mine==O.SETS[0],"retry kept draft without overwriting")
	w.apply()
	check(api.calls.back().p_version==2 and looks.saving,"confirm after retry")
	api.arrived.emit({"ok":true,"outfit":O.SETS[6],"outfit_revision":3})
	check(not w.visible() and looks.worn[1]==O.SETS[6],"saved after retry")
	g.album.remote = null
	g.cloud = null

func start():
	g.book.memory_only = true
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.online = true
	g.started = true
	g.enter()
	check_cards()
	exercise_catalog()
	wire()
	await account()
	g.sound.stop_all()
	if not errors: print("PASS every wearable, isolated stock, packets, role swap, acknowledgement, old server and logout")
	quit(int(errors>0))
