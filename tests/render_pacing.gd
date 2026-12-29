extends Node
## Optional real-time frame probe. Register immediately after the game and
## split gaps into engine tick wait, physics callbacks, idle work and draw.
## Do not sample the GPU synchronously or read the back buffer during play.
var last_usec := 0
var phase := "enter"
var bucket := {}
var maxima := {}
var hits := 0
var edges := 0
var connected := false
var start_usec := 0

func _ready():
	process_priority = 999999
	process_physics_priority = 999999
	start_usec = Time.get_ticks_usec()
	get_tree().physics_frame.connect(before_physics)
	get_tree().process_frame.connect(before_process)
	RenderingServer.frame_pre_draw.connect(before_draw)
	RenderingServer.frame_post_draw.connect(after_draw)
	connected = true
	checkpoint("after registration")

func checkpoint(next: String):
	var t := Time.get_ticks_usec()
	if last_usec:
		var elapsed := t-last_usec
		edges += 1
		if elapsed>45000:
			hits += 1
			var label := phase+" -> "+next
			bucket[label] = bucket.get(label,0)+1
			maxima[label] = maxi(maxima.get(label,0),elapsed)
			print("PACING GAP ",label," us ",elapsed," tick ",Engine.get_physics_frames()," drawn ",Engine.get_frames_drawn()," engine_ms ",(t-start_usec)/1000," wall ",Time.get_unix_time_from_system()," main_window ",get_window().mode," focused ",get_window().has_focus()," nodes ",get_tree().get_node_count())
	last_usec = t
	phase = next

func before_physics():
	checkpoint("physics start")

func _physics_process(_delta: float):
	checkpoint("physics end")

func before_process():
	checkpoint("process start")

func _process(_delta: float):
	checkpoint("process end")

func before_draw():
	checkpoint("draw start")

func after_draw():
	checkpoint("draw end")

func report():
	if not connected: return
	print("PACING SUMMARY boundaries ",edges," gaps>45ms ",hits," counts ",bucket," maxima_us ",maxima)
	connected = false
	set_process(false)
	set_physics_process(false)
	get_tree().physics_frame.disconnect(before_physics)
	get_tree().process_frame.disconnect(before_process)
	RenderingServer.frame_pre_draw.disconnect(before_draw)
	RenderingServer.frame_post_draw.disconnect(after_draw)
