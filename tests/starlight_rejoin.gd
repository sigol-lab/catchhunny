extends "res://tests/road.gd"
## A returning guest reads the entire W book as JSON floats. The first
## departure is the only run for which every trip counter is zero.
const Sync = preload("res://valley/town_sync.gd")
const Journey = preload("res://valley/journey.gd")

func receive(page: Dictionary,seq: int):
	var msg := {"type":"life","k":"state","n":seq,"data":page}
	var bytes: PackedByteArray = JSON.stringify(msg).to_utf8_buffer()
	var packed: PackedByteArray = g.life.pack_state(bytes)
	if bytes!=packed: packed = g.life.expand_state(packed)
	check(packed==bytes,"town envelope")
	g.life.receive(JSON.parse_string(packed.get_string_from_utf8()))

func start():
	await town()
	switch(1)
	var l = g.life
	var flight := Journey.BLANK.duplicate(true)
	flight.v = 1
	flight.live = 1
	var book: Dictionary = l.snapshot().duplicate(true)
	var doc: Dictionary = book.life
	doc.rev = 32
	doc.rail = {"v":6,"switch0":2,"bar":3,"jack":3}
	doc.carriage = {"v":3,"kind":1,"name":"바람 한 칸","rows":[[2,120,180,1,1]],"at":0,"bag":2}
	doc.journey = flight
	doc.film = {"v":2,"bits":17,"last":4}
	doc.cinema = {"v":4,"cloth":2,"focus":2}
	doc.barge = {"v":3,"job":-1,"won":1,"runs":1,"lit":0,"port":1}
	doc.works = {"v":1,"plans":[[],[],[]],"live":-1,"rail":1,"lock":0,"wing":0}
	doc.snacks = {"v":1,"partner":-1,"left":0,"where":-1,"made":0,"served":3,"runs":1,"fans":7,"pose":[]}
	doc.heirloom = {"v":2,"task":-1,"won":1,"runs":1,"pose":[],"age":0,"fault":0,"water":100,"variant":0,"flap":0,"actor":0}
	for key in ["journey","carriage","film","cinema","barge","works","snacks","heirloom","rail"]:
		check(l.registry[key].valid(JSON.parse_string(JSON.stringify(doc[key]))),"JSON "+key)
	check(l.valid(doc) and l.valid(JSON.parse_string(JSON.stringify(doc))),"full book before normalization")
	var host := Sync.new()
	var full := host.outgoing(book)
	receive(full,19)
	host.sent(19,doc,full)
	check(l.accepted==19 and l.wire.base==19 and l.state()==doc,"full first departure")
	if errors: return await end("")
	for wrong in [[0,0,.25,0],[0,0,0],[1,0,0,0],[0,2,0,0],[0,0,0,-1],[0,0,0,1],[0,0,null,0],[0,false,0,0]]:
		var broken := book.duplicate(true)
		broken.life.journey.trips = wrong
		receive(broken,20)
		check(l.accepted==19 and l.state()==doc,"reject bad first counters "+str(wrong))
	var arriving := book.duplicate(true)
	arriving.life.rev += 1
	arriving.life.journey.merge({"v":2,"first":0,"ticket":"바람골","live":0,"mode":1,"trips":[1,0,0,0]},true)
	arriving.life.carriage.at = 1
	arriving.life.carriage.v = 4
	var delta := host.outgoing(arriving)
	check(delta.has("keep") and delta.keep.size()>=7 and delta.base==19,"subsequent delta")
	receive(delta,21)
	receive(full,19)
	receive(delta,21)
	check(l.accepted==21 and l.wire.base==21 and l.state()==arriving.life,"no rollback")
	l.wire.reset()
	host.reset()
	receive(host.outgoing(arriving),22)
	check(l.accepted==22 and l.state()==arriving.life,"second full resync after arrival")
	await end("5.0 guest cold JSON, nine pages, eight invalid counters, first arrival delta, delayed replay, fresh snapshot")
