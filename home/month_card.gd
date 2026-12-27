extends Control
## A physical-size postcard, rendered once and only on the owner's request.
## The edited photo date is a civil date, independent of the 40-minute day.
const SIZE := Vector2i(1800,1240)
const PAPER := Color("fffaf0")
const INK := Color("244540")
const WATER := Color("1d736c")
const SALMON := Color("db6856")
const SEA := Color("3f7097")
const GOLD := Color("ffc869")
const DOW := ["일","월","화","수","목","금","토"]
var font: Font
var photo: Texture2D
var when := ""
var memo := ""
var place := ""
var palette := 0

static func page(year: int,month: int) -> Vector2i:
	var unix := Time.get_unix_time_from_datetime_dict({"year":year,"month":month,"day":1})
	var count: int = [31,28,31,30,31,30,31,31,30,31,30,31][month-1]
	if month==2 and year%4==0 and (year%100!=0 or year%400==0): count += 1
	return Vector2i(Time.get_date_dict_from_unix_time(unix).weekday,count)

func panel(bounds: Rect2,tone: Color,radius: int):
	var card := StyleBoxFlat.new()
	card.bg_color = tone
	card.set_corner_radius_all(radius)
	draw_style_box(card,bounds)

func label(x: float,y: float,text: String,px: int,color: Color,width: float=-1.,center:=false):
	var font_size := px
	while width>0 and font_size>19 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>width:
		font_size -= 1
	draw_string(font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,width,font_size,color)

func flower(c: Vector2,r: float,color: Color):
	for i in 6:
		draw_circle(c+Vector2.from_angle(i*PI/3.)*r*.63,r*.434,color,true,-1,true)
	draw_circle(c,r*.37,GOLD,true,-1,true)

func _draw():
	var yr := int(when.left(4))
	var month := int(when.substr(5,2))
	var date := int(when.substr(8,2))
	var data := page(yr,month)
	var accent: Color = [WATER,SALMON,SEA][palette]
	var wash: Color = [Color("e2efe2"),Color("fbe5dd"),Color("dceaf4")][palette]
	draw_rect(Rect2(Vector2.ZERO,SIZE),PAPER)
	panel(Rect2(36,36,1728,1168),wash,52)
	panel(Rect2(74,74,1652,1092),PAPER,35)
	label(127,174,"Catch hunny",66,accent)
	flower(Vector2(575,144),28,accent)
	flower(Vector2(632,126),17,SALMON)
	label(693,170,"우리의 추억",38,INK,310,true)
	var area := Rect2(117,227,897,619)
	panel(area.grow(12),wash,17)
	var dim := photo.get_size()
	var fit := minf(area.size.x/dim.x,area.size.y/dim.y)
	var img := Rect2(area.get_center()-dim*fit*.5,dim*fit)
	draw_rect(area,Color("f2e9d9"))
	draw_texture_rect(photo,img,false)
	for x in [210.,919.]:
		draw_set_transform(Vector2(x,223),.145 if x>500 else -.12)
		draw_rect(Rect2(-71,-18,142,36),Color(GOLD,.83))
		draw_set_transform(Vector2.ZERO)
	label(128,936,memo.left(22) if not memo.is_empty() else "함께한 하루",47,INK,881)
	if memo.length()>22: label(128,993,memo.substr(22),42,INK,881)
	draw_line(Vector2(127,1040),Vector2(1009,1040),wash,5.,true)
	label(127,1114,when.left(16).replace("-","."),31,accent,337)
	label(493,1114,place,31,INK,517)
	draw_line(Vector2(1055,136),Vector2(1055,1118),wash,6,true)
	label(1125,201,"%04d"%yr,48,INK)
	label(1125,346,"%02d"%month,147,accent)
	label(1335,342,"월",51,accent)
	flower(Vector2(1616,246),55,SALMON)
	flower(Vector2(1548,317),29,accent)
	draw_line(Vector2(1114,407),Vector2(1679,407),wash,5,true)
	for k in 7:
		var color := SALMON if k==0 else (SEA if k==6 else INK)
		label(1108+k*82,482,DOW[k],32,color,82,true)
	for j in data.y:
		var i := data.x+j
		var px := 1108+i%7*82
		var py := 584+i/7*94
		var color := SALMON if i%7==0 else (SEA if i%7==6 else INK)
		if j==date-1:
			draw_circle(Vector2(px+41,py-14),36,accent,true,-1,true)
			color = Color.WHITE
		label(px,py,str(j+1),36,color,82,true)
