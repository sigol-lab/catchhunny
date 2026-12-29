extends RefCounted
## A tiny original set of hand-drawn negatives, shared by the photo hunt,
## the drive-in and the ticket frame. No album or network data in this file.
var prints := {}

func still(k: int,stitched:=false) -> Texture2D:
	var id := k+10*int(stitched)
	if prints.has(id): return prints[id]
	var img := Image.new()
	var svg := map_page(k) if stitched else negative(k)
	var err := img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="880" height="495" viewBox="0 0 800 450">'+svg+'</svg>')
	if err!=OK: return null
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	prints[id] = tex
	return tex

static func rect(x,y,w,h,c,r:=0) -> String:
	return '<rect x="%d" y="%d" width="%d" height="%d" rx="%d" fill="#%s"/>'%[x,y,w,h,r,c]

static func ink(d: String,c: String) -> String:
	return '<path d="%s" fill="#%s"/>'%[d,c]

static func line(d: String,c: String,w:=3) -> String:
	return '<path d="%s" stroke="#%s" stroke-width="%d" stroke-linecap="round" stroke-linejoin="round" fill="none"/>'%[d,c,w]

static func spot(x,y,r,c) -> String:
	return '<circle cx="%d" cy="%d" r="%d" fill="#%s"/>'%[x,y,r,c]

static func couple(x: int,y: int) -> String:
	var s := ""
	for i in 2:
		var a := x+114*i
		var b := y+10*i
		var c: String = ["b0774d","f6deb5"][i]
		s += rect(a-56,b+45,111,110,["344c53","bf6a40"][i],42)
		for z in [-1,1]: s += spot(a+z*35,b-35,18,c)+spot(a+z*35,b-35,11,"894b3e")
		s += spot(a,b,52,c)
		for z in [-1,1]: s += spot(a+z*19,b+2,5,"362d2b")
		s += spot(a,b+19,17,"f7d394")+spot(a,b+12,6,"513934")
		for j in 2: s += spot(a,b+79+j*20,4,"fce69e")
		s += line("M%d %d q47 19 89 -1"%[a-44,b+55],"e2a555",13)
	return s

static func negative(k: int) -> String:
	var s := rect(0,0,800,450,"f2c791")+spot(565,137,73,"fff0b0")
	s += ink("M0 198 L159 67 L357 184 L458 89 L708 198 L800 121 V450 H0Z","b77959")
	s += ink("M0 142 L100 192 L216 138 L442 255 L657 144 L800 247 V450 H0Z","785446")
	s += rect(0,266,800,184,"384d47")
	for j in 31:
		var x := (j*271)%824-12
		var y := (j*97)%68+184
		s += ink("M%d %d l-31 90 h62Z"%[x,y],"48554a")
	match k:
		0:
			for i in [198,501]: s += rect(i,151,16,190,"513d36")
			s += rect(172,99,370,182,"563a34",8)+rect(184,111,346,157,"ffe6af",5)
			s += spot(418,170,31,"eca975")+ink("M184 209 L276 162 L371 225 L502 158 L530 203 V268 H184Z","b18262")
			s += ink("M522 221 L683 148 L831 218 L801 242 L684 184 L547 242Z","b55438")
			s += rect(573,226,185,107,"7d4133")+rect(605,241,68,44,"fbd392",4)
			s += rect(57,326,224,58,"b36a43",18)+rect(92,286,132,69,"b36a43",22)+rect(105,297,107,32,"e7c796",12)
			for i in [97,231]: s += spot(i,376,23,"342f2a")+spot(i,376,10,"f8c279")
			s += couple(376,330)
		1:
			s += rect(0,283,800,167,"667d75")
			for i in 49:
				s += rect((i*117)%800,286+((i*31)%160),20+i%7*7,3,"e5c28e",1)
			for x in [307,550]: s += rect(x,125,18,271,"673f34",5)
			s += rect(271,124,330,89,"ffe5ac",11)+rect(283,136,306,65,"815849",8)
			s += line("M332 154 h113 l-24 29 h-67 Z M388 154 V112 l46 38","fce1a7",7)
			s += spot(533,168,21,"fce1a7")+spot(533,168,10,"a04b36")
			for i in 7: s += rect(0,289+i*22,255+i*10,19,"81503a",4)
			s += couple(97,240)
		_:
			s += rect(0,44,800,406,"6f3730",32)
			for x in [-204,232,666]:
				s += rect(x,68,367,264,"d09a56",43)+rect(x+13,81,341,238,"293e48",35)
				s += rect(x+42,208,286,102,"9f5146",29)
				for j in 12: s += spot(x+48+((j*67)%257),100+((j*139)%96),3,"ffdf8e")
			s += couple(356,195)+rect(209,304,404,25,"e4b268",7)
			s += rect(0,353,800,17,"f3be6c")+rect(0,382,800,7,"c9895b")
	for i in 120:
		s += spot((i*131)%800,(i*i*29)%450,1+i%2,"f7d99d")
	return s

static func map_page(k: int) -> String:
	var s := rect(0,0,800,450,"f3ddae")
	for i in 27: s += rect(i*31,0,2,450,"edd4a1")
	for i in 16: s += rect(0,i*31,800,2,"eed5a2")
	var bank := "M-12 247 Q52 185 144 161 T363 181 T567 152 T817 274"
	s += line(bank,"d5a669",53)+line(bank,"72a6ac",42)+line(bank,"d2e4c4",4)
	for j in 3:
		var x: int = [522,697,123][j]
		var y: int = [229,323,67][j]
		if j==k: s += spot(x,y,61,"db8551")+spot(x,y,55,"ffe7ac")
		s += rect(x-30,y-17,60,46,"735448",7)+rect(x-18,y-9,36,23,"f7d7a5",3)
		s += ink("M%d %d l42 -31 l42 31 Z"%[x-42,y-17],"b14b36")
		if j==2: s += spot(x,y-17,12,"fff2cd")+line("M123 41 V50 H132","704e44",3)
		if j==1: s += line("M662 345 h86 l-22 17 h-48Z","426978",9)
	for i in 48:
		var x := 82.+13.1*i
		var y := 297.+sin(i*.19)*44.
		s += line("M%d %d l8 %d"%[x,y,cos(i*.19)*5],"b5523e",4)
	for i in 8:
		var x := 172+i*33
		s += ink("M%d %d l-17 51 h34Z"%[x,52+i%3*17],"5b7e66")
	for i in 32:
		for j in [13,437]: s += line("M%d %d l13 0"%[10+i*25,j],"a56c50",3)
	return s
