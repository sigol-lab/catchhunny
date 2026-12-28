extends "res://tests/contract_play.gd"
## Replay both sides of a narrow turn as a local fixture. Keep the other
## character at rest throughout. Use standard movement inputs only after initial placement.
class Walker:
	extends "res://tests/shift_link.gd"
	var reached := false
	func signal_other(_t,_word: String) -> bool:
		reached = true
		return true
	func problem(t,why: String) -> bool:
		t.check(false,why)
		return false
var runner := 0
var gap := .0
var sideways := 0
var before: Vector2
var away := .0
var count := 0

func person(p: int) -> Vector2:
	return s.flat(g.players[p].position)

func step(a:=Vector2.ZERO,b:=Vector2.ZERO):
	var prev := person(runner)
	var vector := b if runner else a
	if absf(vector.y)>.72: sideways += 1
	await super.step(a if not runner else Vector2.ZERO,b if runner else Vector2.ZERO)
	gap = maxf(gap,prev.distance_to(person(runner)))
	away = maxf(away,absf(person(runner).y-before.y))

func replay(p: int,mirror: int,tilt: float):
	runner = p
	var w := Walker.new()
	w.side = p
	w.target_job = active_id
	var standby := Vector3(mirror*7.630802,.015,-7.001739)
	var start0 := Vector3(mirror*6.974846,.015,-7.001739+tilt)
	var target := Vector2(9.89*mirror,-7.)
	here(p,start0)
	here(1-p,standby)
	await run_for(11)
	sideways = 0
	before = person(p)
	var stationary := person(1-p)
	gap = 0.
	away = 0.
	var then := clock_ticks
	if not await w.stride(self,target,target): return
	var distance := before.distance_to(person(p))
	var other := stationary.distance_to(person(1-p))
	print("Turn ",p," facing ",mirror," lateral ",tilt," ticks ",clock_ticks-then," sidestick ",sideways," moved ",distance," away ",away," step ",gap," other ",other," to ",person(p))
	check(w.reached and distance>2.5 and person(p).distance_to(target)<.145 and gap<.08 and other<.01,"physical pass")
	if sideways>=15: count += 1

func start():
	await town(54)
	g.solo.assist = false
	s = g.site
	active_id = 54
	for who in [1,0]:
		for sense in [1,-1]:
			for err in [.237544,0.,-.237544]:
				await replay(who,sense,err)
	check(count==4,"must encounter a partner and use a side step")
	check(g.book.data.rows.is_empty() and g.book.data.cash==100000,"no payment")
	await end("parked partner at cake corner 12 directions, sidesteps "+str(count))
