extends RefCounted
## Instrument strip, intentionally independent of the old training prompts.
const V = preload("res://jobs/vehicle_art.gd")
const Fuel = preload("res://village/fuel.gd")
const CONTROLS := {
	V.MINI:"Q  뒷자리 접기", V.PICKUP:"Q  적재함 문", V.CART:"Q  적재함 문",
	V.VAN:"Q  후방 리프트", V.FORK:"Q  포크 조작", V.DIGGER:"Q  버킷 조작",
	V.CRANE:"Q  받침대와 붐", V.TOW:"Q  윈치와 데크", V.TRACTOR:"Q  트레일러",
	V.SKATE:"좌클릭  깃발", V.TROLLEY:"Q  발 구르기", V.MOWER:"Q  회전날",
	V.LADDER:"Q  사다리 펼치기", V.SKYLIFT:"Q  리프트 조작", V.LOADER:"Q  버킷 조작",
	V.TIPPER:"Q  적재함 조작", V.MIXER:"Q  슈트 조작", V.FIRE:"Q  방수포 조작",
	V.LOGGER:"Q  집게 조작", V.AUGER:"Q  천공기 조작", V.REFUSE:"Q  호퍼 조작"
}

static func hydraulic(r,pn: int) -> String:
	if r.dynamics.mode in [r.dynamics.AIR,r.dynamics.FLIGHT]: return ""
	if r.dynamics.mode==r.dynamics.OVERTURNED or r.pinned: return "" # Shown with the bound key on the gauge.
	if r.dynamics.supported(): return "" if r.site.denial(pn) else "착지 후 하차    정차 시 R  비상 하차"
	if r.kind==V.TOW and r.attached:
		if not r.controls_cab.running(): return "정차 후 R  비상 하역    E 꾹  차량 관리"
		if not r.operating: return "정차 후 Q  경사판 펼치기"
		if r.magnetic: return "G  멈춤    W  다시 감기"
		if r.reach<=.02: return "Q  데크 고정·주행    S  천천히 내리기    G  자유 하역"
		return "W  감기    S  내리기    G  자유 하역"
	if r.dynamics.tow_id>=0:
		return "좌클릭 꾹  감기    S  늘리기    Q  주행    G  해제" if r.operating else "Q  윈치    G  연결 해제"
	if r.dynamics.tow_owner>=0: return "견인 중    E 꾹  기어    R  연결 해제"
	if r.dynamics.load_id>=0:
		if r.kind==V.CRANE: return "차량 인양    좌클릭+W·S  높이    A·D  회전    G  놓기"
		if r.kind==V.FORK: return "차량 운반    Q  조작 전환    좌클릭  놓기"
	if r.kind==V.FORK and r.operating: return "W·S  승강    A·D  기울기    차 밑에서 올리기    좌클릭  팔레트"
	if r.tool and r.tool.platform and r.rider==pn and r.operating:
		return ("W·S  신축" if r.kind==V.LADDER else "A·D  돌출")+"    좌클릭  작업    Q  접기"
	if r.rider==pn and r.kind==V.TROLLEY:
		return CONTROLS[V.TROLLEY]
	if r.rider==pn and r.kind==V.BOAT:
		return "A·D  선체 균형"
	if r.pilot!=pn and r.pusher!=pn:
		return ""
	if r.tool and r.tool.raised() and not r.operating:
		return "장치를 접고 있어요"
	match r.kind:
		V.BOAT: return "Space  감속    좌클릭  계류    R  견인"
		V.CRANE:
			if r.operating:
				if r.site.code=="salvage":
					return "A·D  회전    W·S  길이    좌클릭+W·S  높이    G  자석·풀기    Q  접기"
				return "A·D  회전    W·S  길이    좌클릭+W·S  높이    "+("좌클릭  걸기    G  자석" if r.snare<0 else "G  놓기")+"    Q  접기"
		V.TOW:
			if r.site.code=="tow":
				return "Q  데크    좌클릭  감기·하역    G  풀기"
			if r.operating:
				if r.snare<0:
					return "W·S  길이    A·D  방향    좌클릭  고리    G  풀기    Q  접기"
				if r.site.state[r.snare]==r.site.CARGO:
					return "G  데크 풀기    Q  접기"
				return "좌클릭 꾹  감기    S  늘리기    G  해제    Q  데크 고정"
		V.TRACTOR:
			if r.site.code=="snow":
				return "Q  제설날    G  방향    좌클릭  눈 날리기"
			if r.site.code=="ranch":
				return "Q  연결    좌클릭  건초 끈"
		V.MOWER:
			if r.site.code=="garden":
				return "Q  회전날    좌클릭  풀통 비우기"
	if r.tool and (r.operating or r.kind in r.tool.MOBILE):
		if r.kind==V.DIGGER and r.magnetic:
			return "W·S  붐    A·D  선회    좌클릭+W·S  암    좌클릭+A·D  버킷    G  자동    Q  접기"
		return r.tool.keys().replace("Q 주행","Q 접기").replace("WASD 슈트","W·S 높이   A·D 슈트").replace("WASD 방수포","W·S 높이   A·D 방수포")
	if r.kind==V.TRACTOR and not r.attached and r.site.code in ["yard","village"]:
		return "Q  제설날    G  트레일러"
	return CONTROLS.get(r.kind,"")

static func controls(unit,pn: int) -> String:
	var street = unit.street()
	if unit.seat[pn]:
		var machine = street.vehicle(pn) if street else null
		if not machine and unit.field_job() and unit.site:
			machine = unit.site.vehicle(pn)
		if machine and (machine.dynamics.engaged() or machine.pinned):
			return hydraulic(machine,pn)
		var car = machine.controls_cab if machine else unit.controls_cab
		if car.motorized:
			if car.fuel<=0.0:
				return "연료 소진    하차 후 E 꾹  주유"
			if not car.ignition:
				return "시동 꺼짐    E 꾹  시동"
			if car.flat or car.service or car.raised or car.brake or car.gear==car.PARK:
				# Gear letters are not keyboard shortcuts.
				var status: String = car.label()
				if status==car.GEARS[car.PARK]:
					status = "주차 기어"
				return status+"    E 꾹  차량 관리"
			if car.fuel<8.0:
				return "연료 %.1f%%    E 꾹  가까운 주유소"%car.fuel
		if machine:
			return hydraulic(machine,pn)
		if unit.moving_job() or unit.job==unit.Job.MOVE:
			return "Q  화물 고정"
		return ""
	if street:
		var car = unit.cockpit(pn)
		if car and car.pilot(unit)<0:
			if car.fuel<=0.5 or car.flat:
				return "E 꾹  주유·정비"
			if car.fuel<99.95:
				var pos: Vector2 = street.map_point(car.vehicle.position)
				for pump in Fuel.list(unit):
					if Fuel.contains(pump,pos):
						return "E 꾹  주유"
		if unit.on_road(pn):
			return ""
	if unit.field_job() and unit.site and unit.site.code=="park" and unit.site.driver==pn:
		return "A·D  회전    Q  잠금    좌클릭  놓기    G  시험"
	match unit.job:
		unit.Job.REMODEL: return "Q  롤러    G  철거·수리"
		unit.Job.BIG_WASH: return "Q  도구 전환    좌클릭 꾹  분사"
		unit.Job.WASH: return "E  거품·물 전환    좌클릭 꾹  분사"
		unit.Job.RESTORE: return "Q  분사기    G  정비"
		unit.Job.SCRAP: return "Q  압축기    G  정비"
		unit.Job.BIG_CLEAN: return "좌클릭 꾹  걸레질"
	if unit.moving_job() and unit.grabbing[pn]>=0:
		return "E  들기 높이    Q  벨트"
	return ""
