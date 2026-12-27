extends RefCounted
## One motor and two cross-fading surface voices per active driver. The
## camera hears the trucks in world space even when the local player walks.
const V = preload("res://jobs/vehicle_art.gd")
const SURFACES := ["drive_paved","drive_gravel","drive_grass","drive_wet","drive_snow","drive_wake"]
const LOOPS := ["drive_paved","drive_gravel","drive_grass","drive_wet","drive_snow","drive_wake","drive_diesel"]
const DIESEL := [V.VAN,V.FORK,V.DIGGER,V.CRANE,V.TOW,V.TRACTOR,V.LADDER,V.SKYLIFT,V.LOADER,V.TIPPER,V.MIXER,V.FIRE,V.SWEEPER,V.ROLLER,V.DOZER,V.LOGGER,V.AUGER,V.REFUSE]
const SPEED_BANDS := [0.,4.55,8.52,14.16,22.7,36.]
var channels := []
var clocks := [0.,0.]
var road := [-1,-1]
var id := [0,0]
var active := [0,0]
var rpm := [0.,0.]
var gear := [0,0]
var change := [0.,0.]
var checks := 0
var count := 0
var ear := Vector3.ZERO
var muted := true

func clear():
	for ch in channels:
		if ch.playing: ch.stop()
		ch.stream = null
		ch.volume_db = -80
	clocks.fill(0.)
	id.fill(0)
	road.fill(-1)
	rpm.fill(0.)
	gear.fill(0)
	change.fill(0.)
	muted = true
	count = 0

func prepare(host):
	if channels.size()==6: return
	for i in 6:
		var ch := AudioStreamPlayer3D.new()
		host.add_child(ch)
		ch.unit_size = 9.
		ch.max_distance = 51.
		ch.max_db = -11.
		ch.attenuation_filter_cutoff_hz = 4600.
		ch.panning_strength = .83
		ch.volume_db = -80.
		channels.append(ch)

func surface(g,cab) -> int:
	var r = cab.rig
	if r and r.kind==V.BOAT: return 5
	var world = g.hub if g.hub else g
	var sky = world.calendar
	if (r and r.site.winter_site) or (sky.weather()==sky.SNOW and sky.intensity()>.28): return 4
	if sky.weather()==sky.RAIN and sky.intensity()>.21: return 3
	if r and r.site.code=="village": return r.site.road_surface(r.position)
	if r and r.site.sea_site: return 2
	if r and r.site.code in ["clifftow","ranch","garden","lumber","balloon","island"]: return 1
	return 0

func feed(host,n: int,track: String,where: Vector3,level: float,pitch: float,dt: float):
	var ch: AudioStreamPlayer3D = channels[n]
	if track!="" and ch.stream!=host.library.get(track):
		ch.stream = host.library.get(track)
		ch.volume_db = -80.
		ch.pitch_scale = pitch
	if where.is_finite(): ch.global_position = where
	var weight := 1.-exp(-dt*11.)
	ch.pitch_scale = lerpf(ch.pitch_scale,clampf(pitch,.57,2.321),weight)
	var v := lerpf(ch.volume_linear,level,weight)
	if v<.00036 and level<=0.:
		if ch.playing: ch.stop()
		ch.volume_db = -80.
		return
	ch.volume_linear = maxf(.0001,v)
	if not ch.playing and ch.stream and DisplayServer.get_name()!="headless": ch.play()

func quiet(host,p: int,dt: float):
	if not id[p]: return
	var silent := true
	for j in 3:
		var n := 3*p+j
		feed(host,n,"",Vector3.INF,0.,channels[n].pitch_scale,dt)
		if channels[n].volume_db> -79.: silent = false
	if silent:
		id[p] = 0
		road[p] = -1

func step(host,g,dt: float,audible: bool):
	if not audible:
		if not muted: clear()
		return
	count = 0
	ear = g.players[g.my].global_position
	for p in 2:
		# One voice per driver even in a shared cabin. Never ask a site
		# belonging to another viewport for a local-space seat.
		var cab = g.cockpit(p) if g.seat[p] and g.mounted_driver(p) else null
		if not cab or not cab.motorized or not is_instance_valid(cab.vehicle) or not cab.vehicle.is_inside_tree() or ear.distance_squared_to(cab.vehicle.global_position)>51.*51.:
			quiet(host,p,dt)
			continue
		if channels.is_empty(): prepare(host)
		muted = false
		count += 1
		mix_car(host,g,cab,p,dt)

func mix_car(host,g,cab,p: int,dt: float):
	var r = cab.rig
	var body: Node3D = cab.vehicle
	var where := body.global_position+Vector3.UP*.64
	if id[p]!=body.get_instance_id():
		id[p] = body.get_instance_id()
		rpm[p] = 0.
		gear[p] = 0
		change[p] = 0.
		clocks[p] = 0.
	var speed := absf(cab.speed_now(g))
	var heavy: bool = not r or r.kind in DIESEL
	var stress := 0.
	var throttle: float = clampf(absf(g.motion[p].y),0.,1.)
	if r:
		stress = clampf(r.dynamics.spring_load(r)+r.tuning.equipment*.002+absf(r.surge)*.033,0.,1.)
		if r.operating: stress = maxf(stress,.64)
	var moving := smoothstep(.04,10.,speed)
	var band: int = gear[p]
	if band<4 and speed>SPEED_BANDS[band+1]+.31: band += 1
	elif band>0 and speed<SPEED_BANDS[band]-.57: band -= 1
	if gear[p]!=band:
		change[p] = .19
		gear[p] = band
	change[p] = maxf(0.,change[p]-dt)
	var ratio := clampf(inverse_lerp(SPEED_BANDS[band],SPEED_BANDS[band+1],speed),0.,1.)
	var revs: float = .79+.49*ratio+.087*band+.183*stress+.25*throttle-change[p]*.81
	if r and r.tuning.spec[4]==2: revs *= 1.065
	if r and r.kind==V.BOAT: revs = .71+.87*moving
	rpm[p] = lerpf(rpm[p],revs,1.-exp(-dt*7.8))
	var level := .091+.039*stress+.073*moving+.064*throttle
	feed(host,p*3,"drive_diesel" if heavy else "motor",where,level if cab.running() else 0.,rpm[p],dt)
	clocks[p] -= dt
	if clocks[p]<=0. and (speed>.035 or road[p]<0):
		checks += 1
		clocks[p] = .103
		var now := surface(g,cab)
		if now!=road[p]:
			road[p] = now
			active[p] = 1-active[p]
	var slip := minf(1.,absf(r.lateral)*.21) if r else 0.
	var contact := minf(.31, .21*smoothstep(.18,9.81,speed)+slip*.091)
	if r and r.tuning.spec[1]==1 and road[p]==0: contact *= 1.19
	for j in 2:
		var on: bool = active[p]==j
		feed(host,p*3+j+1,SURFACES[road[p]] if on else "",where,contact if on else 0.,.66+moving*.55+minf(.62,speed*.029),dt)
