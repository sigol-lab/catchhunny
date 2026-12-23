extends SceneTree
## Opt-in real-time check. No time scale, calendar writes or abbreviated phases.
## See tools/check_day.py, which starts both clients with isolated saves.
class Observer:
	extends "res://yard.gd"
	var base := -1.0
	var stage := -1
	var milestone := 0
	var errors := 0
	var short_run := false

	func verify(ok: bool,problem: String):
		if not ok:
			print("FAIL ",problem)
			errors += 1

	func smoke(_dt: float) -> void:
		if not online or (my==1 and not calendar.synced):
			if base>=0 and not online:
				if my==0 and stage==(0 if short_run else 2):
					# A guest exiting leaves the host waiting for the same invitation.
					finish()
				else:
					print("FAIL unexpected stop in stage ",stage)
					get_tree().quit(1)
			return
		var wall := Time.get_ticks_usec()*0.000001
		var t := calendar.seconds
		if base<0.0:
			base = wall-t
			short_run = "--quick" in args
			verify(t<8.0 and calendar.date_text()=="1월 1일","fresh clock")
		var phase := calendar.phase_id()
		if phase!=stage:
			verify(phase==stage+1,"skipped phase")
			stage = phase
			verify(calendar.night()==(phase==1),"wrong phase")
			verify(calendar.date_text()==("1월 1일" if phase<2 else "1월 2일"),"wrong day")
			verify(absf(wall-base-t)<6.0,"time drift "+str(wall-base-t))
			verify(my or calendar.seconds<0.1 or book.data.get(calendar.KEY,-1)>=t-0.1,"phase checkpoint")
			print("PHASE %d t=%.3f elapsed=%.3f %s %s"%[phase,t,wall-base,calendar.date_text(),calendar.countdown()])
		if t>=milestone:
			print("Sample %d t=%.3f elapsed=%.3f mem=%.2fMB nodes=%d"%[my,t,wall-base,OS.get_static_memory_usage()*0.000001,Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
			milestone += 300
		var limit := 7 if short_run else 2402
		if t>=limit+(0 if my else 3):
			finish()

	func finish():
		test = false
		verify(stage==(0 if short_run else 2),"all phases")
		if my==0:
			verify(calendar.flush(self) and not calendar.failed,"save")
			verify(book.data.rows.is_empty(),"calendar ledger noise")
		if not errors:
			print("PASS realtime room ",my," at %.3f"%calendar.seconds)
		get_tree().quit(mini(1,errors))

func _initialize():
	var args := OS.get_cmdline_user_args()
	if not "--smoke" in args or not OS.get_environment("CH_TEST_INVITE").is_absolute_path():
		printerr("Use tools/check_day.py")
		quit(1)
		return
	root.add_child.call_deferred(Observer.new())
