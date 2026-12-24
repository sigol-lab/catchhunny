extends Node

const THEMES := ["morning","lane","fireflies"]
const SOUNDS := ["click","grab","buckle","order","delivery","cash","splash","snap","hop","bonk","tug","motor","horn","spray","glass","slide","drag","hearth","quench"]
var library := {}
var music: Array[AudioStreamPlayer] = []
var screen_position := PackedFloat32Array()
var roll_cooldown := 0.0
var motor: AudioStreamPlayer
var water: AudioStreamPlayer
var crackle: AudioStreamPlayer
var steam: AudioStreamPlayer
var check_heat := 0.0
var heat := Vector2.ZERO
var state := 0
var previous := {}
var last_clean := 0
var last_glass := 0
var last_latch := 0

func setup() -> void:
	for key in SOUNDS+THEMES:
		var wav := AudioStreamWAV.load_from_file("res://sounds/"+key+".wav")
		if not wav:
			continue
		if key in THEMES or key in ["motor","spray","hearth","quench"]:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length()*wav.mix_rate)
		library[key] = wav
	for theme in THEMES:
		music.append(ambient(theme,-24 if theme=="morning" else -80))
	motor = ambient("motor",-80)
	water = ambient("spray",-80)
	crackle = ambient("hearth",-80)
	steam = ambient("quench",-80)

func ambient(key: String, db: float) -> AudioStreamPlayer:
	var channel := AudioStreamPlayer.new()
	add_child(channel)
	channel.volume_db = db
	if library.has(key) and DisplayServer.get_name()!="headless":
		channel.stream = library[key]
		channel.play()
	return channel

func cue(key: String, volume := -18.0) -> void:
	if DisplayServer.get_name()=="headless" or not library.has(key) or state==2:
		return
	var p := AudioStreamPlayer.new()
	add_child(p)
	p.stream = library[key]
	p.volume_db = volume
	p.finished.connect(p.queue_free)
	p.play()

func cycle() -> String:
	state = (state+1)%3
	if state==2:
		for voice in voices: voice.stop()
	for track in music:
		track.stream_paused = state!=0
	return ["음악과 효과음 켜짐","효과음만 켜짐","모든 소리 꺼짐"][state]

var voices: Array[AudioStreamPlayer3D] = []

func spatial(key: String,volume: float,at: Vector3):
	if state==2 or not library.has(key) or DisplayServer.get_name()=="headless": return
	var speaker: AudioStreamPlayer3D
	for v in voices:
		if not v.playing:
			speaker = v
			break
	if not speaker:
		if voices.size()>=8: return
		speaker = AudioStreamPlayer3D.new()
		speaker.unit_size = 6.
		speaker.max_distance = 32.
		speaker.max_db = -9.
		speaker.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		add_child(speaker)
		voices.append(speaker)
	speaker.global_position = at
	speaker.volume_db = volume
	speaker.stream = library[key]
	speaker.play()

func rising(name: String, value: bool, sound: String, volume := -18.0,source: Node3D=null) -> void:
	if value and not previous.get(name,false):
		if source: spatial(sound,volume,source.global_position)
		else: cue(sound,volume)
	previous[name] = value

# One warm bed and one steam layer regardless of the number of simultaneous
# emitters. Use player distance, keeping cameras and neighbouring lots quiet.
func nearby_fire(g) -> Vector2:
	var ear: Vector3 = g.players[g.my].global_position
	var result := Vector2.ZERO
	for fire in get_tree().get_nodes_in_group(&"hearth_audio"):
		if not fire.is_visible_in_tree() or not g.is_ancestor_of(fire):
			continue
		var gap := ear.distance_squared_to(fire.global_position)
		if gap>324.:
			continue
		var strength := 1.-smoothstep(1.45,12.6,sqrt(gap))
		result.x = maxf(result.x,strength*fire.fuel*(1.-.57*fire.vapour))
		result.y = maxf(result.y,fire.vapour*(1.-smoothstep(2.5,18.,sqrt(gap))))
	return result

func hear_fire(g,dt: float,audible: bool):
	if DisplayServer.get_name()=="headless":
		return
	if not audible:
		check_heat = 0.
		heat = Vector2.ZERO
		crackle.volume_db = -80.
		steam.volume_db = -80.
		return
	check_heat -= dt
	if check_heat<=0.:
		check_heat = .13
		heat = nearby_fire(g)
	crackle.volume_linear = lerpf(crackle.volume_linear,maxf(.0001,heat.x*.113),1.-exp(-dt*6.))
	steam.volume_linear = lerpf(steam.volume_linear,maxf(.0001,heat.y*.154),1.-exp(-dt*10.))

func hear(g) -> void:
	var dt: float = get_process_delta_time()
	var theme := 0
	if g.online:
		theme = 2 if g.job==g.Job.HOME and g.home.layout.night else 1
	var loudness := -24.0
	var car = g.cockpit(g.my) if g.online and g.seat[g.my] else null
	if car and car.channel>0:
		theme = car.channel-1
		loudness = [-80.0,-33.0,-24.0,-17.0][car.level]
	for i in music.size():
		var channel := music[i]
		var volume := db_to_linear(loudness if i==theme else -80.0)
		channel.volume_linear = lerpf(channel.volume_linear,volume,1-exp(-dt*2.8))
	var audible: bool = g.online and state!=2
	hear_fire(g,dt,audible)
	var me: int = g.my
	var close: bool = g.players[me].position.distance_squared_to(g.players[1-me].position)<24*24
	var street: bool = g.parked_town!=null and g.on_road(me)
	var nearby_work: bool = not street or close
	motor.volume_db = -30 if audible and (car.running() if car else g.driver>=0 and close) else -80
	motor.pitch_scale = 0.81+minf(absf(car.speed_now(g) if car else g.speed),9)*0.11
	water.volume_db = -26 if audible and not street and g.job in [1,4] and (g.acting[me] or (close and g.acting[1-me])) else -80
	var scene = g.parked_town if street else g.site
	if audible and scene:
		if scene.spray[me]>=0 or (close and scene.spray[1-me]>=0):
			water.volume_db = -28
		if scene.last_latch!=last_latch:
			cue("buckle",-19)
		last_latch = scene.last_latch
		rising("grip_part",scene.hand[me]>=0 or (close and scene.hand[1-me]>=0),"grab")
		rising("press",scene.machine>0,"bonk")
	if not audible:
		previous.clear()
		return
	roll_cooldown = maxf(0.0,roll_cooldown-dt)
	if g.job==g.Job.IVY_MOVE:
		var now := PackedFloat32Array()
		g.route.screens.pack(now)
		if now.size()==screen_position.size() and roll_cooldown==0:
			for i in now.size():
				if absf(now[i]-screen_position[i])>maxf(0.003,dt*0.57) and g.players[g.my].position.distance_to(g.route.screens.leaves[i].position)<9:
					cue("slide",-22)
					roll_cooldown = 0.89
					break
		screen_position = now
	elif not screen_position.is_empty():
		screen_position.clear()
	var grip: int = g.grabbing[g.my]
	rising("shoulder",g.moving_job() and g.raised[g.my],"tug",-22)
	rising("floor",g.moving_job() and grip>=0 and g.Catalog.heavy(grip) and g.grabbing[1-g.my]!=grip and g.motion[g.my].length()>0.42,"drag",-26)
	rising("belt",nearby_work and g.belted,"buckle")
	rising("pay",g.finished,"delivery",-14)
	rising("horn",(car!=null or close) and g.horn>0.02,"horn",-21)
	for i in 4:
		rising("pane"+str(i),nearby_work and bool(g.cab_damage&(1<<i)),"glass",-17)
	rising("park",nearby_work and g.parked,"order")
	rising("grab",nearby_work and (g.carried.has(1) or g.carried.has(-1) or g.held[0]>=0 or g.held[1]>=0 or g.grabbing[0]>=0 or g.grabbing[1]>=0),"grab")
	rising("grab_peer",g.pulling.has(true),"tug")
	for i in 2:
		rising("bump"+str(i),(i==me or close) and g.hit[i]>0.24,"bonk",-18,g.players[i])
		rising("jump"+str(i),(i==me or close) and g.players[i].position.y>0.2 and not g.seat[i] and g.hit[i]<=0,"hop",-23,g.players[i])
	if g.route and last_glass!=g.route.shattered:
		if g.route.shattered>last_glass:
			cue("glass",-14)
		last_glass = g.route.shattered
	if nearby_work and g.work_done>last_clean:
		cue("splash" if g.job in [1,4] else "grab",-23)
	last_clean = g.work_done

func stop_all() -> void:
	state = 2
	for channel in get_children():
		if channel is AudioStreamPlayer or channel is AudioStreamPlayer3D:
			channel.stop()
			channel.stream = null
	library.clear()
