extends RefCounted
## Only the pixels of the explicitly confirmed slide travel to the partner.
## Fixed-size RGB prevents metadata, file names, image decoder allocation
## and partially received photos from leaking into the next visit.
const WIDTH := 320
const HEIGHT := 180
const COUNT := 8
const CHUNK := 21600
const SIZE := CHUNK+9
var outgoing := PackedByteArray()
var incoming := PackedByteArray()
var head := 0
var stream := 0
var incoming_id := -1
var next := .0
var cooldown := .0
var total := 0

static func prepare(original: Image) -> PackedByteArray:
	if not original or original.is_empty(): return PackedByteArray()
	var image := original.duplicate() as Image
	if image.has_mipmaps(): image.clear_mipmaps()
	if image.get_format()!=Image.FORMAT_RGB8: image.convert(Image.FORMAT_RGB8)
	var scale0 := minf(WIDTH/float(image.get_width()),HEIGHT/float(image.get_height()))
	image.resize(maxi(1,roundi(scale0*image.get_width())),maxi(1,roundi(scale0*image.get_height())),Image.INTERPOLATE_BILINEAR)
	if image.get_width()==WIDTH and image.get_height()==HEIGHT: return image.get_data()
	var canvas := Image.create(WIDTH,HEIGHT,false,Image.FORMAT_RGB8)
	canvas.fill(Color("302d32"))
	canvas.blit_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),(canvas.get_size()-image.get_size())/2)
	return canvas.get_data()

static func picture(data: PackedByteArray) -> Image:
	if data.size()!=CHUNK*COUNT: return null
	return Image.create_from_data(WIDTH,HEIGHT,false,Image.FORMAT_RGB8,data)

func clean():
	incoming = PackedByteArray()
	incoming_id = -1
	outgoing = PackedByteArray()
	head = 0
	next = 0.
	cooldown = .0

func start(pixels: PackedByteArray):
	if pixels.size()!=COUNT*CHUNK: return
	outgoing = pixels
	stream = (stream+1)&0x7fffffff
	head = 0
	next = 0.

func packet(generation: int,slot: int) -> PackedByteArray:
	if outgoing.is_empty() or slot<0 or slot>=COUNT: return PackedByteArray()
	var part := PackedByteArray()
	part.resize(9)
	part.encode_u32(0,generation)
	part.encode_u32(4,stream)
	part[8] = slot
	part.append_array(outgoing.slice(slot*CHUNK,(slot+1)*CHUNK))
	return part

func advance(dt: float,link,generation: int):
	cooldown = maxf(.0,cooldown-dt)
	if outgoing.is_empty(): return
	next -= dt
	if next>0. or link.output.size()>CHUNK*2: return
	next = .09
	link.send("V",packet(generation,head))
	total += SIZE
	head += 1
	if head>=COUNT: outgoing = PackedByteArray()

func accept(part: PackedByteArray,generation: int) -> Image:
	if part.size()!=SIZE or part.decode_u32(0)!=generation: return null
	var serial := part.decode_u32(4)
	var i := int(part[8])
	if i>=COUNT or cooldown>0.: return null
	if i==0:
		if serial<=incoming_id: return null
		incoming = PackedByteArray()
		incoming_id = serial
	if serial!=incoming_id or incoming.size()!=i*CHUNK: return null
	incoming.append_array(part.slice(9))
	if i<COUNT-1: return null
	var image := picture(incoming)
	incoming = PackedByteArray()
	cooldown = .315
	return image
