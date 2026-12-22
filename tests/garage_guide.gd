extends "res://tests/photo_field.gd"
## Print two monitor-sized references from the garage's live model previews.
## Run with Godot --path . --script res://tests/garage_guide.gd.
const V = preload("res://jobs/rig.gd")
const Fleet = preload("res://village/fleet.gd")
const INK := "383635"
const CREAM := "fff9eb"
const DARK := "174c48"
const HOW := [
	["Q   뒷자리 접기", "작은 차체로 좁은 골목을 통과해요."],
	["Q   적재함 뒤판 열기", "낮은 짐칸에 작은 화물을 실어요."],
	["Q   뒤쪽 리프트 움직이기", "리프트를 올린 뒤 출발해요."],
	["W/S   승강     A/D   마스트 기울기", "좌클릭   포크에 팔레트 걸기·놓기"],
	["G   수동 유압     W/S   붐     A/D   선회", "좌클릭 + W/S   팔 길이    + A/D   버킷"],
	["W/S   길이     A/D   회전", "좌클릭 + W/S   높이     G   자석·놓기"],
	["Q   데크     WASD   고리 위치", "좌클릭   연결·감기     G   풀기"],
	["Q   뒤판 열기", "둘이 타거나 작은 짐을 실어요."],
	["Q   트레일러 분리 후 제설날", "G   다시 연결     제설 현장에선 방향"],
	["A/D   기울여서 회전", "좌클릭   깃발을 꽂거나 거두기"],
	["뒤에서 좌클릭   밀기     E   올라타기", "A/D   조향     Q   발 구르기"],
	["Q   회전날 켜기", "잔디밭에서 좌클릭   풀통 비우기"],
	[],
	["A/D   회전     W/S   사다리 경사", "좌클릭 + W/S 또는 동승자 W/S   신축"],
	["W/S   작업대 승강", "A/D   발판 내밀기·접기"],
	["W/S   승강     A/D   버킷 기울기", "좌클릭   짐 싣기·내리기"],
	["W/S   적재함 기울기", "좌클릭   뒷문을 열어 짐 쏟기"],
	["WASD   배출 슈트 조절", "좌클릭   타설     G   정차 후 보충"],
	["WASD   조준     동승자 W/S   사거리", "좌클릭   물대포     G   급수"],
	["Q   회전솔 내려서 주행", "좌클릭   수거함 비우기"],
	["Q   진동 켜고 도로 다지기", "좌클릭   진동 강약 바꾸기"],
	["Q   삽날 내리기", "좌클릭   각도     G   삽날 높이"],
	["A/D   선회     W/S   승강", "G   길이 조절로 전환     좌클릭   집기"],
	["A/D   선회     W/S   승강     G   신축", "좌클릭 + S   내려서 천공"],
	["좌클릭   짐 걸기     W/S   호퍼 승강", "G   높이 든 짐 압축하기"]]
var strong := SystemFont.new()
var failed := false
var poster: SubViewport

func panel(pos: Vector2,size: Vector2,hex: String,radius:=22):
	var n := Panel.new()
	n.position = pos
	n.size = size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(hex)
	style.set_corner_radius_all(radius)
	n.add_theme_stylebox_override("panel",style)
	poster.add_child(n)

func type_at(pos: Vector2,msg: String,size: int,tint: String,bold:=false,limit:=2240) -> Label:
	var n := g.label_at(poster,msg,int(pos.x),int(pos.y),size,tint)
	if bold:
		n.add_theme_font_override("font",strong)
	if n.get_minimum_size().x>limit:
		print("FAIL overflow ",msg," ",n.get_minimum_size())
		failed = true
	return n

func photo(id: int) -> ImageTexture:
	var desk = g.motor_desk
	desk.pick = id
	desk.display()
	desk.pose_time = 1.54
	desk.show_angle()
	# Frame the entire raised arm, fork or chute, then render to the card.
	var camera: Camera3D = desk.camera
	var subject := camera.position-camera.basis.z*Vector2(12,5.33).length()
	camera.position = subject+Vector3(10.34,5.72,-6.31)
	camera.look_at(subject)
	camera.size *= 2.0
	for i in 3:
		await RenderingServer.frame_post_draw
	var bounds: Rect2i = desk.view.get_texture().get_image().get_used_rect()
	var delta := Vector2(bounds.get_center())-Vector2(desk.view.size)*0.5
	camera.position += (camera.basis.x*delta.x-camera.basis.y*delta.y)*camera.size/desk.view.size.y
	camera.size *= maxf(bounds.size.x/742.0,bounds.size.y/442.0)
	for i in 3:
		await RenderingServer.frame_post_draw
	var pixels: Image = desk.view.get_texture().get_image()
	var crop := pixels.get_used_rect()
	if crop.get_area()<3000 or not Rect2i(7,7,806,522).encloses(crop):
		print("FAIL clipped model ",id," ",crop)
		failed = true
	return ImageTexture.create_from_image(pixels)

func row_card(slot: int,k: int):
	var origin := Vector2(48+(slot%4)*558,174+(slot/4)*428)
	var family := 0 if k<13 else 1
	panel(origin,Vector2(534,404),"fffdf6")
	panel(origin+Vector2(9,9),Vector2(516,271),["e1efe5","f9e9cc","ddebf0","f7e4d9"][(slot/4+slot+family)%4],17)
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = Vector2(342,224)
	picture.position = origin+Vector2(96,52)
	picture.texture = await photo(k)
	poster.add_child(picture)
	type_at(origin+Vector2(26,19),V.NAMES[k],31,INK,true,328)
	var cost: int = Fleet.PRICES[k]
	var price := "%d 코인"%cost if cost else "기본 제공"
	var label := type_at(origin+Vector2(0,25),price,23,DARK,true)
	label.position.x = origin.x+504-label.get_minimum_size().x
	type_at(origin+Vector2(25,296),HOW[k][0],24,DARK,true,488)
	type_at(origin+Vector2(25,343),HOW[k][1],24,INK,false,488)

func page(n: int):
	poster = SubViewport.new()
	poster.disable_3d = true
	poster.size = Vector2i(2304,1552)
	poster.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(poster)
	panel(Vector2.ZERO,poster.size,"efe9d8",0)
	panel(Vector2.ZERO,Vector2(2304,148),DARK,0)
	type_at(Vector2(52,21),"C A T C H    H U N N Y     /     0.11",22,"ffd278",true)
	type_at(Vector2(49,54),"특장차 실습장" if not n else "차고 놀이터",52,CREAM,true)
	type_at(Vector2(515,28),"N   마을 지도      →      21번 바퀴에게 좌클릭      →      무료 시승",28,CREAM,true)
	type_at(Vector2(515,81),"E   승하차        E 길게   차량 조작판        Q   작업 전환        WASD   주행·장비 조작",26,"c5e7d4")
	panel(Vector2(2047,40),Vector2(202,68),"ffd278",32)
	type_at(Vector2(2104,51),"0%d   /   02"%(n+1),27,DARK,true)
	var ids := range(13,25) if not n else [3,4,5,6,0,1,2,7,8,9,10,11]
	for slot in 12:
		await row_card(slot,ids[slot])
	type_at(Vector2(52,1480),"공동 차고",24,DARK,true)
	type_at(Vector2(219,1480),"가격은 마을에서 처음 구입할 때만 적용돼요. 의뢰에 필요한 장비는 현장에서 바로 탈 수 있어요.",24,INK)
	type_at(Vector2(1740,1480),"작업대는 완전히 접은 뒤에 내려요.",23,DARK,true)
	for i in 3:
		await RenderingServer.frame_post_draw
	var image := poster.get_texture().get_image()
	if image.save_png("res://.tests/vehicles-%d.png"%(n+1))!=OK:
		failed = true
	poster.queue_free()
	await process_frame

func start():
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	strong.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR"])
	strong.font_weight = 700
	for i in 2:
		await page(i)
	g.motor_desk.close()
	await process_frame
	if not failed:
		print("PASS 24 garage models, names, prices and shortcut labels over two pages")
	quit(int(failed))
