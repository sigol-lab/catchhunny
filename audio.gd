extends Node

const SOUNDS := ["morning","click","grab","buckle","order","delivery","cash","splash","snap","hop","bonk","tug","motor","horn","spray","glass"]
var library := {}
var music: AudioStreamPlayer
var motor: AudioStreamPlayer
var water: AudioStreamPlayer
var state := 0
var previous := {}
var last_clean := 0
var last_glass := 0
var last_latch := 0

func setup() -> void:
	for key in SOUNDS:
		var wav := AudioStreamWAV.load_from_file("res://sounds/"+key+".wav")
		if not wav:
			continue
		if key in ["morning","motor","spray"]:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length()*wav.mix_rate)
		library[key] = wav
	music = ambient("morning",-24)
	motor = ambient("motor",-80)
	water = ambient("spray",-80)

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
	music.stream_paused = state!=0
	return ["음악과 효과음 켜짐","효과음만 켜짐","모든 소리 꺼짐"][state]

func rising(name: String, value: bool, sound: String, volume := -18.0) -> void:
	if value and not previous.get(name,false):
		cue(sound,volume)
	previous[name] = value

func hear(g) -> void:
	var audible: bool = g.online and state!=2
	motor.volume_db = -30 if audible and g.driver>=0 else -80
	motor.pitch_scale = 0.81+minf(absf(g.speed),9)*0.11
	water.volume_db = -26 if audible and g.job in [1,4] and g.acting.has(true) else -80
	if audible and g.site:
		if g.site.spray[0]>=0 or g.site.spray[1]>=0:
			water.volume_db = -28
		if g.site.last_latch!=last_latch:
			cue("buckle",-19)
		last_latch = g.site.last_latch
		rising("grip_part",g.site.hand.max()>=0,"grab")
		rising("press",g.site.machine>0,"bonk")
	if not audible:
		previous.clear()
		return
	rising("belt",g.belted,"buckle")
	rising("pay",g.finished,"delivery",-14)
	rising("horn",g.horn>0.02,"horn",-21)
	for i in 4:
		rising("pane"+str(i),bool(g.cab_damage&(1<<i)),"glass",-17)
	rising("park",g.parked,"order")
	rising("grab",g.carried.has(1) or g.carried.has(-1) or g.held[0]>=0 or g.held[1]>=0 or g.grabbing[0]>=0 or g.grabbing[1]>=0,"grab")
	rising("grab_peer",g.pulling.has(true),"tug")
	for i in 2:
		rising("bump"+str(i),g.hit[i]>0.24,"bonk")
		rising("jump"+str(i),g.players[i].position.y>0.2 and not g.seat[i] and g.hit[i]<=0,"hop",-23)
	if g.route and last_glass!=g.route.shattered:
		if g.route.shattered>last_glass:
			cue("glass",-14)
		last_glass = g.route.shattered
	if g.work_done>last_clean:
		cue("splash" if g.job in [1,4] else "grab",-23)
	last_clean = g.work_done

func stop_all() -> void:
	state = 2
	for channel in get_children():
		if channel is AudioStreamPlayer:
			channel.stop()
			channel.stream = null
	library.clear()
