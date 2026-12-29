extends "res://tests/contract_play.gd"
## Walk from the edge of the venue using the two movement axes. The optional
## old-counter case restores its layout before walking back to the stove.
var town_map
var meters := [.0,.0]
var initial_money: int
var initial_count: int
var initial_photos: int

func walk(p: int,to: Vector2):
	if errors: return
	switch(p)
	for k in 690:
		var here: Vector2=town_map.here(p)
		var delta:=to-here
		if delta.length()<.134: break
		var move: Vector2=(delta*3.12).limit_length()
		if not p: await step(move)
		else: await step(Vector2.ZERO,move)
		meters[p]+=here.distance_to(town_map.here(p))
	await run_for(8)
	var gap: float=to.distance_to(town_map.here(p))
	print("Walk ",p," to ",to," gap ",snappedf(gap,.001))
	check(gap<.34,"footpath "+str([p,town_map.here(p),to]))

func arrive_on_foot(p: int,at: Vector2):
	place(p,at,town_map.world(at).y+.097)

func look_around():
	await town()
	g.solo.assist=false
	g.solo.follow=false
	town_map=g.life.film
	initial_money=g.book.data.cash
	initial_count=g.book.data.rows.size()
	initial_photos=g.album.file_list.size()

func measured():
	check(initial_photos==g.album.file_list.size() and not g.album.busy,"no silent photos")
	print("Visited ",meters," ticks ",clock_ticks," cash ",g.book.data.cash-initial_money," rows ",g.book.data.rows.size()-initial_count)
