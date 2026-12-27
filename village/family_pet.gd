extends RefCounted
const Chapter = preload("res://village/chapter.gd")
const Critters = preload("res://village/critters.gd")
const OUTFITS := ["자연 그대로","산딸기 스카프","하늘색 조끼","소풍 배낭","꿀벌","물놀이 튜브","별밤 망토","새싹 모자"]
const NESTS := ["솜사탕 방석","다락 지붕 집","포근한 천막","피크닉 바구니"]
const COLOUR := ["eb7865","368c9b","7e809f","dca34d","4c967e"]
const CALLS := ["보리","호두","구름","토리","동동"]
const NONE := [[],[],[],[],[]]

static func proper(txt) -> bool:
	if not txt is String or txt.is_empty() or txt.length()>10 or txt!=txt.strip_edges(): return false
	for i in txt.length():
		var x: int = txt.unicode_at(i)
		if not (x==32 or x>=48 and x<=57 or x>=65 and x<=90 or x>=97 and x<=122 or x>=44032 and x<=55203): return false
	return true

static func name_from_hex(hex: String) -> String:
	if hex.is_empty() or hex.length()>60 or hex.length()%2: return ""
	for c in hex:
		if not c in "0123456789abcdefABCDEF": return ""
	var raw := hex.hex_decode()
	var i := 0
	var txt := ""
	# Names allow only ASCII and precomposed Korean syllables. Reject
	# partial UTF-8 input before it reaches the text renderer or the save.
	while i<raw.size():
		var a := raw[i]
		if a<128:
			if a<32: return ""
			txt += String.chr(a)
			i += 1
		else:
			if a<234 or a>237 or i+2>=raw.size() or raw[i+1]>>6!=2 or raw[i+2]>>6!=2: return ""
			var cp := ((a&15)<<12)|((raw[i+1]&63)<<6)|(raw[i+2]&63)
			if cp<44032 or cp>55203: return ""
			txt += String.chr(cp)
			i += 3
	return txt if proper(txt) else ""

static func clean(data) -> bool:
	if not data is Dictionary or data.size()!=2 or not Chapter.number(data.get("v"),1,9999999): return false
	if not data.get("r") is Array or data.r.size()!=5: return false
	for k in 5:
		var a = data.r[k]
		if not a is Array: return false
		if a.is_empty(): continue
		if a.size()!=4 or not Chapter.number(a[0],0,16) or Critters.species(int(a[0]))!=k: return false
		if not proper(a[1]) or not Chapter.number(a[2],0,7) or not Chapter.number(a[3],0,3): return false
	return true

static func wear(g,pet,style: int):
	if pet.get_meta("suit",0)==style: return
	pet.set_meta("suit",style)
	for parent in [pet.body,pet.head]:
		var old = parent.get_node_or_null("Suit")
		if old:
			parent.remove_child(old)
			old.queue_free()
	if style==0: return
	var root: Node3D = g.group(pet.head if style==7 else pet.body)
	root.name = "Suit"
	var milk := "fff3d3"
	match style:
		1:
			g.ball(root,Vector3(0,.094,.331),Vector3(.58,.213,.578),"ca4349",16)
			for d in [-1,1]:
				g.ball(root,Vector3(d*.121,.087,.594),Vector3(.288,.169,.092),"f25458",16).rotation.z = d*.29
			g.ball(root,Vector3(0,.082,.651),Vector3(.135,.128,.051),milk,16)
		2,4,6:
			var dye: String = ["4da7d6","ffc33b","544e96"][style/2-1]
			g.ball(root,Vector3(0,.043,-.074),Vector3(.588,.491,.704),dye,20)
			for d in [-1.,1.]:
				if style==2:
					g.ball(root,Vector3(.278*d,.012,.099),Vector3(.088,.212,.245),"3d84c2",14)
					g.ball(root,Vector3(.312*d,.058,.098),Vector3(.032,.054,.052),milk,12)
				elif style==4:
					g.ball(root,Vector3(0,.043,.106*d-.066),Vector3(.58,.488,.101),"493834",16)
					g.ball(root,Vector3(.184*d,.307,-.073),Vector3(.28,.126,.278),"f0ffff",16).rotation.z = d*.59
				else:
					g.ball(root,Vector3(0,.031,-.248),Vector3(.632,.47,.456),dye,16)
					for z in [-.223,.007]: g.box(root,Vector3(d*.27,.176,z),Vector3(.056,.081,.081),"ffe9a2",.019).rotation.x = .785
		3:
			for d in [-1.,1.]: g.ball(root,Vector3(.168*d,.113,.012),Vector3(.237,.303,.068),"955134",14)
			g.box(root,Vector3(0,.274,-.136),Vector3(.485,.277,.373),"b86744",.116)
			g.box(root,Vector3(0,.285,-.322),Vector3(.372,.123,.061),"ecab5c",.046)
			g.box(root,Vector3(0,.26,-.358),Vector3(.069,.061,.024),milk,.014)
		5:
			for i in 16:
				var a := TAU*i/16.
				g.ball(root,Vector3(.328*cos(a),-.008,.429*sin(a)),Vector3(.211,.151,.218),milk if i%4<2 else "ee7350",12)
		7:
			g.ball(root,Vector3(0,.271,.123),Vector3(.38,.19,.364),"8dbd4f",16)
			for d in [-1,1]: g.ball(root,Vector3(.078*d,.413,.118),Vector3(.26,.102,.125),"3a9752",16).rotation.z = d*.65
	g.batch_props(root)

static func den(g,where: Node3D,k: int,design: int) -> Node3D:
	var n: Node3D = g.group(where,Vector3(-11.66+k*2.58,.038,11.86))
	var dye: String = COLOUR[k]
	var wood := "cc8d5e"
	g.box(n,Vector3(0,.089,0),Vector3(1.76,.195,1.58),dye,.088)
	g.box(n,Vector3(0,.211,.012),Vector3(1.617,.177,1.414),"fff0d4",.083)
	if design==0:
		for d in [-1,1]: g.ball(n,Vector3(.764*d,.299,0),Vector3(.294,.419,1.426),dye,16)
	if design==1:
		for d in [-1,1]:
			g.box(n,Vector3(.842*d,.618,0),Vector3(.121,1.252,1.644),wood)
			g.box(n,Vector3(.489*d,1.482,0),Vector3(1.241,.137,1.951),dye,.049).rotation.z = -.458*d
		g.box(n,Vector3(0,.684,-.814),Vector3(1.679,1.34,.091),wood)
	if design==2:
		for d in [-1,1]:
			g.box(n,Vector3(.517*d,.884,0),Vector3(.082,2.091,1.858),dye,.031).rotation.z = .545*d
			g.cylinder(n,Vector3(.459*d,.965,.933),.051,2.415,wood).rotation.z = .545*d
	if design==3:
		for level in 3:
			for d in [-1,1]:
				g.box(n,Vector3(.82*d,.178+level*.115,0),Vector3(.126,.105,1.563),wood,.04)
				g.box(n,Vector3(0,.178+level*.115,.76*d),Vector3(1.761,.105,.119),wood,.04)
	g.batch_props(n)
	return n
