extends Control
## Static ink is rasterised only when a sheet is shown. No duplicate fonts,
## interactive polygons or per-frame allocations in the driving view.
enum Sheet { LEDGER, JOURNAL, GARAGE, TAG }
const INK := Color("216b60")
const RULE := Color("d4c8aa")
const OCHRE := Color("e59c49")
var kind := 0
var model := 0

static func attach(parent: Control,mode: int,id:=0) -> Control:
	var page = new()
	page.mouse_filter = MOUSE_FILTER_IGNORE
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.kind = mode
	page.model = id
	parent.add_child(page)
	if mode!=Sheet.TAG and mode!=Sheet.JOURNAL: parent.move_child(page,0)
	return page

func ink(x: float,y: float,w: float,h: float,c: Color):
	draw_rect(Rect2(x,y,w,h),c)

func dot(x: float,y: float,r: float,c: Color):
	draw_circle(Vector2(x,y),r,c,true,-1,true)

func _draw():
	match kind:
		Sheet.LEDGER:
			ink(12,12,5,542,Color("c98b61"))
			ink(22,78,716,30,Color("f4e2be"))
			for i in 7:
				if i%2==1: ink(22,111+32*i,716,32,Color("edf3df"))
				ink(22,142+32*i,716,1,RULE)
			for x in [200,268,515,626]:
				ink(x,78,1,257,Color("af9e7240"))
			ink(28,402,700,2,OCHRE)
			for x in range(27,738,11): ink(x,537,7,1,RULE)
			for y in range(54,540,68):
				dot(12,y,5,Color("835432"))
				ink(-4,y-2,19,4,Color("b29a81"))
				ink(-5,y-2,17,1,Color("fbe8bd"))
			dot(278,40,12,OCHRE)
			dot(278,40,9,Color("ffd270"))
			ink(276,34,4,12,Color("b67830"))
		Sheet.JOURNAL:
			ink(352,61,4,601,Color("d5b98f"))
			ink(361,61,5,601,Color("bfab7855"))
			for y in range(98,648,44):
				dot(342,y,5,Color("a18b75"))
				dot(375,y,5,Color("a18b75"))
				ink(339,y-3,38,6,Color("7d7768"))
				ink(339,y-3,38,2,Color("fef0c8"))
			ink(398,158,721,1,RULE)
			ink(398,584,721,1,RULE)
			draw_colored_polygon([Vector2(786,54),Vector2(809,54),Vector2(809,90),Vector2(797,82),Vector2(786,90)],OCHRE)
		Sheet.GARAGE:
			ink(27,60,1041,2,INK)
			for i in range(20):
				var x := 614+i*13
				draw_line(Vector2(x,60),Vector2(x+6,53),OCHRE,4,true)
			for i in range(6): ink(29,179+70*i,604,1,Color("dbcdb1"))
			ink(639,83,1,494,Color("dbcdb1"))
			for y in [96,575]:
				dot(640,y,5,INK)
				ink(637,y,6,1,Color("baceb7"))
		Sheet.TAG:
			var c := Color("fff1cf") if get_parent().get_theme_color("font_color").get_luminance()>.7 else INK
			if model in [3,4,5,13,14,15,21,22,23]:
				draw_line(Vector2(8,28),Vector2(16,21),c,3,true)
				draw_line(Vector2(16,21),Vector2(21,28),c,2,true)
				ink(4,29,13,6,c)
				ink(18,28,5,4,c)
			else:
				ink(4,28,17,7,c)
				ink(13,23,6,7,c)
				if model in [1,2,6,16,17,18,19,20,24]: ink(4,24,7,3,c)
			dot(8,37,2.3,c)
			dot(17,37,2.3,c)
