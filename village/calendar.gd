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
# Local sky follows the selected ticket on this screen. The date, events,
# dawn counter and other player's forecast still use the shared clock.
var localized := -1
var driver_weather := [-1,-1]
var after_hours := false

func restore(raw):
	driver_weather.fill(-1)
	localized = -1
	after_hours = false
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
		if "life" in g and g.life: g.life.diary.flush()
		flush(g)
		next_save = seconds+30

func darkness() -> float:
	if after_hours: return 1.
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
	var outside: bool = g.online and g.current(g.my).on_road(g.my)
	var key := int(at_home)+2*int(festival)+4*int(warm)+8*int(town!=null)+16*int(g.online)+32*int(outside)
	if not needs_render and rendered==key and absf(last_light-seconds)<0.18:
		return
	needs_render = false
	rendered = key
	last_light = seconds
	var t := DAY+NIGHT*.5 if after_hours else offset()
	var dark := darkness()
	var dusk := smoothstep(DAY-105,DAY-24,t)*(1.0-smoothstep(DAY-24,DAY+22,t))
	morning = maxf(smoothstep(PERIOD-57,PERIOD,t),1.-smoothstep(22.,243.,t)) if outside else 0.
	var dawn := morning*.59
	amber = dusk
	var glow := maxf(maxf(dusk,dawn),0.56 if warm else 0.0)
	if festival:
		dark = maxf(dark,0.72)
	var sun: DirectionalLight3D = g.day_sun
	var env: Environment = g.day_env
	var sky: ProceduralSkyMaterial = g.daylight
	var orbit := t/DAY if t<=DAY else 1.0-(t-DAY)/NIGHT
	var altitude := 35.+sin(orbit*PI)*23.-16.*dusk-morning*9.
	sun.rotation_degrees = Vector3(-altitude,-52.+orbit*105.,0.)
	var cloud := intensity() if outside and weather() in [RAIN,MIST,SNOW] else 0.
	# Diffuse skylight lifts the penumbra. A single shadow pass works even
	# on Compatibility, no extra shadowed point lights around the player.
	sun.shadow_opacity = clampf(.77-.26*cloud-.28*dark-.13*morning,.28,.82)
	sun.shadow_blur = lerpf(1.24,2.04,maxf(morning,cloud))
	sun.shadow_normal_bias = lerpf(1.02,1.5,dusk)
	sun.shadow_bias = .043
	sun.light_color = Color("fffaf0").lerp(Color("ffad75"),glow).lerp(Color("cad8ff"),dark)
	sun.light_energy = lerpf((.284 if town else .269)-0.052*glow,0.134,dark)
	env.ambient_light_color = Color("e1edfe" if town else "e9f1ff").lerp(Color("ffdbc7"),glow).lerp(Color("9db8f8"),dark)
	env.ambient_light_energy = lerpf(0.444 if town else 0.427,0.236 if town else 0.28,dark)
	sky.sky_curve = .246 if town else .252
	sky.sky_top_color = Color("358fc4" if town else "3998c8").lerp(Color("686eac"),glow).lerp(Color("172142"),dark)
	sky.sky_horizon_color = Color("d6eced").lerp(Color("ff9a62"),glow).lerp(Color("545781"),dark)
	if DisplayServer.get_name()!="headless":
		if not sky.sky_cover:
			sky.sky_cover = preload("res://village/night_sky.gd").texture()
		sky.sky_cover_modulate = Color(1.0,1.0,1.0,dark)
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color("9ec5bf").lerp(Color("363e61"),dark)
	env.fog_light_color = Color("b6d9dd" if town else "cde3ea").lerp(Color("f7b494"),glow).lerp(Color("495780"),dark)
	env.fog_density = (0.00160 if town else 0.003)+0.00092*dark
	if outside:
		env.fog_density += morning*.00187+dusk*.00146
		env.fog_light_color = env.fog_light_color.lerp(Color("ffe2b7"),morning*.38)
		var bounce := sin(PI*clampf(t/DAY,0.,1.))*(1.-cloud)
		env.ambient_light_color = env.ambient_light_color.lerp(Color("fff2db"),bounce*.23)
		env.ambient_light_energy += .023*bounce
		sun.light_energy -= .023*bounce
	elif at_home:
		var amber_room := maxf(dark,.65 if warm else .18)
		env.ambient_light_color = env.ambient_light_color.lerp(Color("ffdabc"),amber_room*.51)
		env.ambient_light_energy += .049*amber_room
		env.fog_density = .00041
		sun.shadow_opacity *= .74
	atmosphere(g,env,sun,sky)
	var clouds: ShaderMaterial = preload("res://village/lookouts.gd").weather_layer
	if clouds:
		clouds.set_shader_parameter("darkness",dark)
		clouds.set_shader_parameter("sunset",glow)
		clouds.set_shader_parameter("storm",intensity() if weather() in [RAIN,SNOW] else 0.)
		clouds.set_shader_parameter("seconds",fposmod(seconds,86400.))
	if at_home:
		g.home.space.mood(warm or dark>0.18)
	if town and town.avenue:
		town.avenue.daylight(maxf(dark,glow*0.84))

var last_light := -1.0
var amber := 0.
var morning := 0.

# The date/clock already travels in world packets. The forecast is a pure
# function of that same time, so reconnects need no extra seed or packet.
enum { CLEAR, RAIN, MIST, SNOW, WIND }
const SKY_NAMES := ["맑음","비","안개","눈","강풍"]
const SEASONS := ["겨울","봄","여름","가을"]
const INTERVAL := 480
var flakes: CPUParticles3D
var effect_kind := -1
var effect_season := -1

func season() -> int:
	var day := floori(seconds/PERIOD)%365
	return 0 if day<59 or day>=334 else 1 if day<151 else 2 if day<243 else 3

func weather(ahead:=0) -> int:
	if localized>=0 and ahead==0: return localized
	return forecast(ahead)

func forecast(ahead:=0) -> int:
	var slot := floori(seconds/INTERVAL)+ahead
	var value := posmod(slot*7+slot/5*3,11)
	if value in [2,7,9]:
		var day := floori(slot*INTERVAL/float(PERIOD))%365
		return SNOW if day<59 or day>=334 else RAIN
	return MIST if value==3 else WIND if value==5 else CLEAR

func intensity() -> float:
	if localized>=0: return 1.
	return strength()

func strength() -> float:
	var t := fposmod(seconds,INTERVAL)
	return smoothstep(0.,12.,minf(t,INTERVAL-t))

func grip(p:=-1) -> float:
	# Never use the rendered player's rain for the other driver's brakes
	# or for village traffic. Prediction and authority share this lookup.
	var active: int = driver_weather[p] if p>=0 and p<2 else -1
	var loss: float = [.0,.18,.0,.31,.05][active if active>=0 else forecast()]
	return 1.-loss*(1. if active>=0 else strength())

func atmosphere(g,env: Environment,sun: DirectionalLight3D,sky: ProceduralSkyMaterial):
	var outside: bool = g.online and g.current(g.my).on_road(g.my)
	var kind := weather() if outside else CLEAR
	var power := intensity() if kind!=CLEAR else 0.
	var moisture := power if kind==RAIN else 0.
	var frost := power if kind==SNOW else 0.
	var night_light := maxf(darkness(),.6 if outside and g.village.layout.night else 0.)
	preload("res://village/paving.gd").weather(moisture,night_light)
	preload("res://village/surfaces.gd").weather(moisture,frost,night_light)
	preload("res://village/field_art.gd").climate(moisture,frost)
	var time_of_year := season() if outside else 2
	preload("res://village/collection.gd").calendar(time_of_year)
	preload("res://village/surfaces.gd").calendar(time_of_year)
	var land: ShaderMaterial = preload("res://village/highlands.gd").landscape
	if land:
		land.set_shader_parameter(&"rain",moisture)
		land.set_shader_parameter(&"frost",frost)
	if land and land.get_shader_parameter(&"quarter")!=time_of_year:
		land.set_shader_parameter(&"quarter",time_of_year)
	preload("res://village/collection.gd").weather(night_light,moisture,frost)
	env.fog_density += (.014 if kind==MIST else .003)*power
	sun.light_energy *= 1.-power*.38
	sky.sky_top_color = sky.sky_top_color.lerp(Color("8899a1").darkened(darkness()*.73),power*.76)
	if outside:
		var tint: Color = [Color("c0dfff"),Color("ffe1e7"),Color("fff7d2"),Color("ffcb90")][season()]
		sun.light_color = sun.light_color.lerp(tint,.2)
	if DisplayServer.get_name()=="headless": return
	# Dry days get a light scatter of petals or leaves. Precipitation
	# and strong wind still take priority and use the original budget.
	var scattered := kind==CLEAR and time_of_year in [1,3]
	if scattered:
		kind = WIND
		power = .32
	var season_key := time_of_year+int(scattered)*4
	if kind!=effect_kind or season_key!=effect_season or (flakes and not is_instance_valid(flakes)):
		effect_season = season_key
		if is_instance_valid(flakes): flakes.queue_free()
		flakes = null
		effect_kind = kind
		if kind in [RAIN,SNOW,WIND]:
			var rain := kind==RAIN
			var snow := kind==SNOW
			flakes = CPUParticles3D.new()
			flakes.amount = 380 if rain else 210 if snow else 34 if scattered else 58
			flakes.lifetime = 1.1 if rain else 4.9
			flakes.local_coords = false
			flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			flakes.emission_box_extents = Vector3(13,1.6,13)
			flakes.direction = Vector3.DOWN
			flakes.spread = 5 if rain else 19
			flakes.gravity = Vector3(.8,-5.,.3) if rain else Vector3(.5,-.29,.2) if snow else Vector3(2.,-.66,.33)
			flakes.initial_velocity_min = 15 if rain else 1.9
			flakes.initial_velocity_max = 18 if rain else 2.7
			var mesh := BoxMesh.new()
			mesh.size = Vector3(.012,.29,.012) if rain else Vector3.ONE*.047 if snow else Vector3(.088,.033,.056) if time_of_year==1 else Vector3(.105,.026,.068)
			var material := StandardMaterial3D.new()
			material.albedo_color = Color("a0c6df") if rain else Color("fffeff") if snow else Color(["ded7ab","ffbecd","90bd61","d18534"][time_of_year])
			mesh.material = material
			flakes.mesh = preload("res://village/motes.gd").leaf(time_of_year) if kind==WIND else mesh
			if kind==WIND:
				flakes.angular_velocity_min = -157.
				flakes.angular_velocity_max = 178.
			flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.add_child(flakes)
	if is_instance_valid(flakes):
		var u = g.current(g.my)
		var front: Vector3 = -g.cam.global_basis.z if "cam" in g else Vector3.FORWARD
		front.y = 0
		flakes.global_position = u.players[g.my].global_position+Vector3.UP*9+front*5
		var sheltered: bool = g.get("life") and g.life.roadtrip.shelter(g.my)
		flakes.emitting = power>.05 and not sheltered
		flakes.visible = not sheltered
