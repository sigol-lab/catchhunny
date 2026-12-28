extends "res://tools/view_sample.gd"
## Fixed close views using the same timing harness, game scripts and
## full village as tools/view_sample.gd. No screenshot readbacks while timing.
const Survey = preload("res://tools/mainstreet/survey.gd")
const PLACES := ["doto","trees","glassside","road","forecourt","home","gatehouse","stormgate"]
const WEATHER := {"home":"night","road":"rain","stormgate":"snow"}
var lens: Array

func spots() -> Dictionary:
	var result := {}
	for place in PLACES:
		var eye: Vector3 = Survey.VIEWS[place][0]
		result[place] = Vector3(eye.x,.05,eye.z+3.6)
	return result

func sample(label0: String,mode: int):
	lens = Survey.VIEWS[label0]
	Survey.time_for(g.calendar,WEATHER.get(label0,"summer"))
	await super.sample(label0,mode)

func before_draw():
	if lens.is_empty(): return
	g.ui.hide()
	for tag in g.tags: tag.hide()
	g.cam.fov = lens[2]
	g.cam.global_position = lens[0]
	g.cam.look_at(lens[1])
	g.cam.reset_physics_interpolation()
