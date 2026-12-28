extends RefCounted
## The title is a single vector mark, rasterised once with a transparent
## edge at 2x. Independent of installed typefaces and of the 3D MSAA level.
const FIRST := "M69 41 C58 19 17 27 15 66 C12 107 52 113 70 86
M117 64 C114 45 82 48 82 78 C82 111 116 100 117 77 M119 54 L119 97
M145 35 L145 80 Q145 101 163 94 M133 58 L162 56
M209 60 C195 43 173 57 173 76 C173 101 196 104 210 90
M229 29 L229 96 M229 76 C233 47 265 44 265 71 L265 96"
const LAST := "M303 25 L303 95 M303 75 C306 45 339 45 339 70 L339 96
M359 54 L359 79 C359 111 395 98 396 72 M396 53 L396 96
M417 55 L417 97 M417 76 C419 45 453 46 453 72 L453 95
M473 54 L473 95 M473 73 C478 45 510 48 510 72 L510 94
M530 54 L530 77 C530 104 566 97 568 75 M569 53 L569 96 C569 134 539 137 522 121"
static var mark: ImageTexture
static var stamps := {}

static func shape(d: String,color: String,w: float,fall:=0.) -> String:
	return '<path d="%s" transform="translate(0 %s)" fill="none" stroke="%s" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round"/>'%[d,fall,color,w]

static func bake(svg: String,w: int,h: int) -> ImageTexture:
	var data := Image.new()
	var source := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">'%[w,h,w,h]+svg+'</svg>'
	if data.load_svg_from_string(source,2.)!=OK: return null
	data.fix_alpha_edges()
	data.generate_mipmaps()
	return ImageTexture.create_from_image(data)

static func title() -> ImageTexture:
	if mark: return mark
	var ink := """<defs>
	<linearGradient id="honey" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffec88"/><stop offset=".74" stop-color="#ffb636"/><stop offset="1" stop-color="#f0872d"/></linearGradient>
	<linearGradient id="milk" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff"/><stop offset="1" stop-color="#ffe6a9"/></linearGradient>
	</defs><g transform="translate(37 13) skewX(-7)">"""
	var path := FIRST+" "+LAST
	for layer in [["#433034",38.,8.],["#fff6d7",37.,3.],["#4d332d",29.,5.],["#4d332d",27.,0.]]:
		ink += shape(path,layer[0],layer[1],layer[2])
	ink += shape(FIRST,"#c8824e",18.,2.)+shape(LAST,"#cf632c",18.,2.)
	ink += shape(FIRST,"url(#milk)",17.,-.65)+shape(LAST,"url(#honey)",17.,-.65)
	ink += shape("M24 48 Q32 31 48 30 M90 61 Q96 54 105 55 M175 67 Q179 54 192 54 M229 32 l0 7 M308 61 q7 -10 16 -9 M362 51 v8 M424 61 q6 -10 15 -9 M480 61 q6 -10 15 -9 M533 50 v8","#ffffff",3.,-1.)
	ink += """</g>
	<g transform="translate(555 32) rotate(-18)">
	<path d="M-6 0 C-32 -21 -8 -30 0 -10 C15 -33 32 -14 9 -1" fill="#fff4df" stroke="#57372d" stroke-width="4"/>
	<ellipse cx="1" cy="6" rx="20" ry="13" stroke="#57372d" stroke-width="5" fill="#ffbe39"/>
	<path d="M-6 -6 Q-13 5 -7 18 M3 -6 Q-4 5 3 17" fill="none" stroke="#57372d" stroke-width="4"/>
	<circle cx="12" cy="4" r="2.6" fill="#57372d"/>
	</g>
	<path d="M517 36 Q489 29 492 17 T513 21 C511 39 467 24 450 42" fill="none" stroke="#603c33" stroke-width="3.6" stroke-dasharray="5,5"/>
	<path d="M408 23 C400 0 372 16 405 39 C440 20 421 2 408 23" fill="#ef7254" stroke="#fff8df" stroke-width="3"/>
	<path d="M207 13 Q209 26 222 29 Q209 31 207 46 Q204 32 192 29 Q205 26 207 13" fill="#ffda55" stroke="#fffbde" stroke-width="3"/>
	"""
	mark = bake(ink,635,169)
	return mark

static func emblem(k: int) -> ImageTexture:
	if stamps.has(k): return stamps[k]
	var drawings := [
		"""<rect x="3" y="9" width="34" height="23" rx="5" fill="#f8cb69"/><path d="M4 11 L18 23 Q20 25 22 23 L36 11 M5 30 L15 20 M35 30 L25 20"/><path d="M20 18 C15 11 6 21 20 29 C34 21 25 11 20 18" fill="#dc6244"/>""",
		"""<path d="M4 17 L20 5 L36 17 L34 17 L34 34 L7 34 L7 17Z" fill="#ffe3a0"/><rect x="16" y="20" width="9" height="14" rx="1" fill="#de7652"/><path d="M2 17 L20 4 L38 17" stroke-width="4" stroke="#246f64"/>""",
		"""<path d="M5 22 v-9 h21 v14 H6 Q4 27 4 25Z" fill="#ffcd64"/><path d="M26 16 h6 l5 6 v5 H26Z" fill="#da6b47"/><circle cx="11" cy="28" r="4" fill="#fff7dd"/><circle cx="31" cy="28" r="4" fill="#fff7dd"/><path d="M1 17 h10 M2 22 h5"/>""",
		"""<circle cx="14" cy="21" r="8" fill="#edb955"/><path d="M22 21 H36 V25 M30 21 V26"/><circle cx="11" cy="21" r="1.6" fill="#614334"/>""",
		"""<path d="M17 6 L17 22 M23 6 L23 22 M6 19 H34 V23 Q34 30 26 31 L24 31 V36 H16 V31 Q6 31 6 23Z" fill="#f6bf57"/>"""
	]
	var picture := bake('<g stroke="#694733" stroke-width="2.35" stroke-linecap="round" stroke-linejoin="round" fill="none">'+drawings[k]+'</g>',40,40)
	stamps[k] = picture
	return picture
