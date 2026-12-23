extends RefCounted
## One farm clock, shared by both scenes. A new date begins at sunrise.
## Real time spent outside the room is never added to the save.
const DAY := 1800
const NIGHT := 600
const PERIOD := DAY+NIGHT
const MONTHS := [31,28,31,30,31,30,31,31,30,31,30,31]
const KEY := "village_seconds"
const LIMIT := 365*PERIOD*10000
var seconds := 0.0
var next_sync := 0.0
var next_save := 0.0
var phase := -1
var failed := false
var needs_render := true
var rendered := -1.0
var synced := false

func restore(raw):
	seconds = float(raw) if (raw is int or raw is float) and is_finite(raw) and raw>=0 and raw<LIMIT else 0.0
	next_save = seconds+30
	next_sync = seconds
	phase = phase_id()
	failed = false
	needs_render = true
	synced = false

func offset() -> float:
	return fposmod(seconds,PERIOD)

func night() -> bool:
	return offset()>=DAY

func phase_id() -> int:
	return floori(seconds/PERIOD)*2+int(night())

func date_text() -> String:
	var days := floori(seconds/PERIOD)
	var year := days/365+1
	var d := days%365
	var month := 0
	while d>=MONTHS[month]:
		d -= MONTHS[month]
		month += 1
	return (("%d년차  "%year) if year>1 else "")+"%d월 %d일"%[month+1,d+1]

func countdown() -> String:
	var remain := (PERIOD if night() else DAY)-floori(offset())
	return "%02d:%02d"%[remain/60,remain%60]

func advance(dt: float):
	if dt<=0 or not is_finite(dt):
		return
	seconds += dt
	# A run of 60 Hz steps should cross a second on the exact frame.
	if absf(seconds-roundf(seconds))<0.000001:
		seconds = roundf(seconds)

func packet() -> PackedByteArray:
	return JSON.stringify({"type":"calendar","seconds":seconds}).to_utf8_buffer()

func receive(payload: Dictionary):
	var t = payload.get("seconds")
	if (t is float or t is int) and is_finite(t) and t>=0 and t<LIMIT:
		seconds = float(t)
		synced = true
		needs_render = true

func transmit(g):
	g.link.send("W",packet())
	next_sync = seconds+4

func flush(g) -> bool:
	if not g.started or g.my!=0 or g.hub or g.book.data.get(KEY,0.0)==seconds:
		return true
	var next: Dictionary = g.book.data.duplicate(true)
	next[KEY] = seconds
	failed = not g.book.save(next)
	return not failed

func run(g,dt: float):
	if not g.started or not g.online or g.hub:
		return
	if g.my==1:
		if synced:
			advance(dt)
		return
	advance(dt)
	var changed := phase!=phase_id()
	phase = phase_id()
	if changed or seconds>=next_sync:
		transmit(g)
	if changed or seconds>=next_save:
		flush(g)
		next_save = seconds+30

func darkness() -> float:
	var t := offset()
	# Golden hour in the last minute; blue twilight straddles the boundary.
	return smoothstep(DAY-25,DAY+25,t)*(1.0-smoothstep(PERIOD-40,PERIOD,t))

func light(g):
	if not g.day_env or g.hub:
		return
	var town = g.street()
	var at_home: bool = g.job==g.Job.HOME and g.home.space!=null
	var festival: bool = g.current(g.my).job==g.Job.LIGHTS and not g.current(g.my).on_road(g.my)
	var warm: bool = (at_home and g.home.layout.night) or (town!=null and g.village.layout.night)
	var key := int(at_home)+2*int(festival)+4*int(warm)+8*int(town!=null)+16*int(g.online)
	if not needs_render and rendered==key and absf(last_light-seconds)<0.18:
		return
	needs_render = false
	rendered = key
	last_light = seconds
	var t := offset()
	var dark := darkness()
	var dusk := smoothstep(DAY-105,DAY-24,t)*(1.0-smoothstep(DAY-24,DAY+22,t))
	var dawn := smoothstep(PERIOD-52,PERIOD-9,t)*(1.0-smoothstep(PERIOD-9,PERIOD,t))
	var glow := maxf(maxf(dusk,dawn),0.56 if warm else 0.0)
	if festival:
		dark = maxf(dark,0.72)
	var sun: DirectionalLight3D = g.day_sun
	var env: Environment = g.day_env
	var sky: ProceduralSkyMaterial = g.daylight
	var orbit := t/DAY if t<=DAY else 1.0-(t-DAY)/NIGHT
	sun.rotation_degrees = Vector3(-35.0-sin(orbit*PI)*23.0,-52.0+orbit*105.0,0)
	sun.light_color = Color("fffaf0").lerp(Color("ffad75"),glow).lerp(Color("cad8ff"),dark)
	sun.light_energy = lerpf(0.30-0.052*glow,0.134,dark)
	env.ambient_light_color = Color("fffbff").lerp(Color("ffdbc7"),glow).lerp(Color("9db8f8"),dark)
	env.ambient_light_energy = lerpf(0.395 if town else 0.46,0.236 if town else 0.28,dark)
	sky.sky_top_color = Color("579ece").lerp(Color("686eac"),glow).lerp(Color("172142"),dark)
	sky.sky_horizon_color = Color("ffefce").lerp(Color("ff9a62"),glow).lerp(Color("545781"),dark)
	if DisplayServer.get_name()!="headless":
		if not sky.sky_cover:
			sky.sky_cover = preload("res://village/night_sky.gd").texture()
		sky.sky_cover_modulate = Color(1.0,1.0,1.0,dark)
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color("9ec5bf").lerp(Color("363e61"),dark)
	env.fog_light_color = Color("c8e1df" if town else "ffefdf").lerp(Color("f7b494"),glow).lerp(Color("495780"),dark)
	env.fog_density = (0.00160 if town else 0.003)+0.00092*dark
	if at_home:
		g.home.space.mood(warm or dark>0.18)
	if town and town.avenue:
		town.avenue.daylight(maxf(dark,glow*0.84))

var last_light := -1.0
