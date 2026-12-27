extends "res://village/chapter.gd"
## These are local display budgets. They never change the host's time step,
## the set of physical contacts, or whether an objective accepts a load.
const GRADES := ["가볍게","균형","세밀하게"]
const CARS := [128.,220.,302.]
const PEOPLE := [57.,80.,112.]
const PETS := [39.,52.,76.]
const RATES := [0,60,90,120,144]
const STOCK := [1,1,1,1,0]
const FILE := "user://display.cfg"
var distance := 1
var detail := 1
var shadow := 1
var aa := 1
var cap := 0
var storage := ""
var saved := true

func setup(g,id: String,name0: String):
	super.setup(g,id,name0)
	if DisplayServer.get_name()!="headless" and not g.test and not "--tour" in g.args and not "--capture" in g.args:
		storage = FILE
		restore()

func mount(s):
	s.pets.settings = self

func restore():
	if storage.is_empty() or not FileAccess.file_exists(storage): return
	var c := ConfigFile.new()
	if c.load(storage)!=OK: return
	var row = c.get_value("view","knobs")
	if not ints(row,5,0,4) or not ints(row.slice(0,4),4,0,2): return
	apply(row)

func apply(row: Array):
	distance = int(row[0])
	detail = int(row[1])
	shadow = int(row[2])
	aa = int(row[3])
	cap = int(row[4])
	var vp: Viewport = game.get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_4X,Viewport.MSAA_8X][aa]
	vp.mesh_lod_threshold = [2.3,1.,.69][distance]
	game.day_sun.shadow_enabled = shadow!=0
	game.day_sun.directional_shadow_max_distance = depth(58. if game.street() else 52.)
	Engine.max_fps = RATES[cap]

func depth(base: float) -> float:
	return base*1.35 if shadow==2 else base

func values() -> Array:
	return [distance,detail,shadow,aa,cap]

func change(k: int):
	var row := values()
	if k==-1:
		row = STOCK.duplicate()
	elif k==-2:
		row.fill((distance+1)%3)
		row[4] = cap
	else:
		row[k] = (row[k]+1)%(5 if k==4 else 3)
	apply(row)
	if not storage.is_empty():
		var cfg := ConfigFile.new()
		cfg.set_value("view","knobs",row)
		saved = cfg.save(storage)==OK

func cards(ui):
	var fps := Engine.get_frames_per_second()
	var timing: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1e3
	var draw: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var heading: String = GRADES[distance] if distance==aa and aa==detail and detail==shadow else "직접 설정"
	ui.describe("내 PC의 화면   ·   "+heading,"움직이는 차량과 짐의 충돌, 잡는 힘과 수심은 양쪽에서 같은 기준으로 계산해요.","%d FPS     물리 %.2f ms     그리기 %d회     ·     %s"%[fps,timing,draw,"이 기기에만 저장" if saved else "설정 파일을 확인해 주세요"])
	ui.card("묶음",heading,"거리, 그림자와 물리 효과를 함께 조절해요. 프레임 제한은 유지해요.","다음 설정",change.bind(-2))
	ui.card("시야","차량 %d m     보행자 %d m     동물 %d m"%[CARS[distance],PEOPLE[distance],PETS[distance]],"멀리 보이는 차량과 사람 수, 3D 모형의 세부 표현을 조절해요.",GRADES[distance],change.bind(0))
	ui.card("효과","물리 효과   ·   "+GRADES[detail],"깨진 유리 파편 수와 먼 동물, 자동차 바퀴의 표현을 조절해요.","효과 조절",change.bind(1))
	ui.card("빛","햇빛 그림자   ·   "+["끄기","기본","먼 거리"][shadow],"마을과 현장에 햇빛 그림자가 비치는 거리를 바꿔요.","그림자 조절",change.bind(2))
	ui.card("계단","가장자리 다듬기   ·   "+["끄기","4배","8배"][aa],"물체의 테두리에 보이는 계단을 줄여요. MSAA를 사용해요.","단계 변경",change.bind(3))
	ui.card("제한","최대 FPS   ·   "+("제한 없음" if cap==0 else str(RATES[cap])),"모니터 주사율에 따라 실제 표시되는 속도가 달라져요.","제한 변경",change.bind(4))
	ui.card("초기","처음 화면 설정으로","균형, 기본 그림자, MSAA 4배, 프레임 제한 없음을 적용해요.","기본값",change.bind(-1))
