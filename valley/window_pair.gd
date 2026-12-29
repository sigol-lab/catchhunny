extends RefCounted
## The custom ticket and both pictures are composited on this PC. A new
## copy enters the existing personal album only after a second confirmation.
class Souvenir:
	extends Control
	var font: Font
	var then: Texture2D
	var now: Texture2D
	var travel: String
	var station: String

	func panel(box: Rect2,ink: String,r:=14):
		var style := StyleBoxFlat.new()
		style.bg_color = Color(ink)
		style.set_corner_radius_all(r)
		draw_style_box(style,box)

	func line0(pos: Vector2,s: String,sz: int,color: String):
		draw_string(font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(color))

	func _draw():
		draw_rect(Rect2(0,0,1536,864),Color("183941"))
		panel(Rect2(23,22,1490,820),"d6ad68",29)
		panel(Rect2(28,27,1480,810),"f7e9c4",28)
		panel(Rect2(52,50,1432,91),"285a56",18)
		line0(Vector2(90,111),"별빛 완행열차",46,"fcf0c6")
		line0(Vector2(1083,108),"CATCH   HUNNY     /     01",29,"ffcf78")
		for i in 2:
			var x := 54+720*i
			panel(Rect2(x,165,706,482),"fffaf0",8)
			panel(Rect2(x+13,178,680,386),"d9b482",3)
			var photo: Texture2D = now if i else then
			if photo:
				var source := photo.get_size()
				var fit := minf(source.x/672.,source.y/378.)
				var box := Vector2(672.,378.)*fit
				draw_texture_rect_region(photo,Rect2(x+17,182,672,378),Rect2((source-box)*.5,box))
			line0(Vector2(x+28,618),"우리의 창가" if i else "토리가 간직한 사진",35,"3f5252")
			line0(Vector2(x+597,616),"02" if i else "01",31,"af7552")
		panel(Rect2(56,667,1425,144),"c9664b",18)
		for j in 9: draw_circle(Vector2(956,677+j*15.),3.7,Color("f9da9b"))
		line0(Vector2(87,713),"우리의 첫 승차권",28,"ffecad")
		line0(Vector2(84,781),station,52,"fff8dd")
		line0(Vector2(1004,727),travel,30,"fff8dd")
		line0(Vector2(1004,778),"첫 손님    시계공 토리",33,"fff8dd")
		for i in 2: draw_circle(Vector2(54+1429*i,742),17.,Color("f7e9c4"))

var button: Button
var choosing := false
var selected := ""
var deadline := 0
var doing := false
var actor := -1
var stamp := -1
var session := 0

func clear():
	actor = -1
	stamp = -1
	session += 1
	choosing = false
	selected = ""
	doing = false
	if is_instance_valid(button): button.hide()

func pose(g):
	g.life.journal.close()
	var c = g.life.carriage
	if not c.sitting(g.my) or c.driving(g.my): return
	actor = g.my if actor!=g.my or stamp!=c.tickets[g.my] else -1
	stamp = c.tickets[g.my]
	g.cam.fresh = true
	if actor>=0: g.album.announce("창가 두 자리   ·   F12 직접 촬영    Q 시점 전환")

func matching(c,p: int) -> bool:
	return actor==p and c.tickets[p]==stamp and c.sitting(p)

func camera(c,p: int,cam) -> bool:
	if not matching(c,p): return false
	var tr: Transform3D = c.deck.presented_pose()
	var focal: Vector3 = tr*Vector3(-.831,1.342,-3.806)
	var origin: Vector3 = tr*Vector3(-4.513,1.647,-3.78)
	cam.global_position = origin
	cam.look_at(focal,tr.basis.y)
	cam.focus = focal
	cam.fresh = true
	return true

func choose(g):
	g.life.journal.close()
	if g.album.busy or g.life.journey.sheet().first<0: return
	choosing = true
	selected = ""
	if not g.album.screen.visible: g.album.toggle()
	album_button(g)

func album_button(g):
	if not choosing: return
	var a = g.album
	if not a.screen.visible or g.life.journey.sheet().first<0:
		if is_instance_valid(button): button.hide()
		choosing = false
		selected = ""
		return
	if not is_instance_valid(button):
		button = g.btn(a.screen,"승차권과 조합",303,583,175,combine.bind(g))
		button.tooltip_text = "선택한 사진만 사용해 새 액자용 사진을 만들어요. 원본은 그대로 남아요."
	button.show()
	var id: String = g.life.cinema.photo_id()
	if id!=selected or Time.get_ticks_msec()>deadline: selected = ""
	button.text = "새 사진 저장" if selected else "승차권과 조합"
	button.disabled = doing or a.busy or a.loading_local or id.is_empty() or not a.slide.texture

func compose(g,src: Image,d: Dictionary) -> Image:
	if not src or src.is_empty() or not d or d.first<0 or DisplayServer.get_name()=="headless": return null
	var paper := SubViewport.new()
	paper.disable_3d = true
	paper.size = Vector2i(1536,864)
	paper.render_target_update_mode = SubViewport.UPDATE_ONCE
	g.album.add_child(paper)
	var view := Souvenir.new()
	view.size = paper.size
	view.then = g.life.film.prints.still(2)
	view.now = ImageTexture.create_from_image(src)
	view.font = g.album.font
	view.travel = g.life.journey.date_text(d.first)
	view.station = d.ticket if d.ticket.ends_with("역") else d.ticket+"역"
	paper.add_child(view)
	await RenderingServer.frame_post_draw
	if not is_instance_valid(paper): return null
	var image: Image = paper.get_texture().get_image()
	paper.queue_free()
	return image

func combine(g):
	var a = g.album
	var j = g.life.journey
	var id: String = g.life.cinema.photo_id()
	if not choosing or not id or a.busy or doing or a.loading_local or a.editing() or j.sheet().first<0: return
	if selected!=id or Time.get_ticks_msec()>deadline:
		selected = id
		deadline = Time.get_ticks_msec()+8200
		a.caption.text = "이 사진과 토리의 사진, 승차권을 새 사진 한 장으로 저장할까요?"
		album_button(g)
		return
	var original: Image = a.remote.original if a.remote else a.read_local(id.trim_suffix("_frame.png")+"_original.png")
	if not original or original.is_empty():
		a.caption.text = "원본을 불러오지 못했어요."
		return
	var mark := session
	doing = true
	var result: Image = await compose(g,original,j.sheet())
	if not is_instance_valid(g) or session!=mark: return
	doing = false
	if not result or result.is_empty() or g.life.cinema.photo_id()!=id or not a.screen.visible or not choosing: return
	selected = ""
	choosing = false
	button.hide()
	a.toggle()
	await a.capture("우리의 첫 승차권",result)
