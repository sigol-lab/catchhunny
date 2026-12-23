extends RefCounted
## A single equirectangular star field. The shared sky fades it at twilight.
const W := 2048
const H := 1024
static var stars: ImageTexture

static func texture() -> ImageTexture:
	if stars:
		return stars
	var img := Image.create(W,H,false,Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90341
	for i in 640:
		var x := rng.randi_range(4,W-5)
		var y := int(H*0.5-asin(rng.randf_range(0.073,0.99))*H/PI)
		var ink := Color("ffedbb") if i%3==0 else Color("ddf4ff")
		var bright := rng.randf_range(0.52,0.98)
		var size := rng.randf_range(0.67,1.39) if i%18 else 2.17
		for dx in range(-3,4):
			for dy in range(-3,4):
				var distance := Vector2(dx*cos((0.5-float(y)/H)*PI),dy).length()
				ink.a = bright*(1.0-smoothstep(0.09,size,distance))
				if ink.a>0:
					img.set_pixel(x+dx,y+dy,ink)
	# A small tilted crescent, high enough to clear the hills across the bay.
	var cx := 309
	var cy := 437
	for dx in range(-73,74):
		for dy in range(-73,74):
			var p := Vector2(dx*0.971,dy)
			var outside := p.length()
			var glow := Color("fff1ce")
			glow.a = 0.32*(1.0-smoothstep(10.5,73.0,outside))
			var cut := smoothstep(15.6,16.3,p.distance_to(Vector2(7,-6)))
			glow.a = maxf(glow.a,cut*(1.0-smoothstep(15.0,15.9,outside)))
			if glow.a>0.0:
				img.set_pixel(cx+dx,cy+dy,glow)
	img.fix_alpha_edges()
	img.generate_mipmaps()
	stars = ImageTexture.create_from_image(img)
	return stars
