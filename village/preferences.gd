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
var shake := 1
var aa := 1
var cap := 0
var storage := ""
var saved := true
var adaptive := false
var relief := 0
var elapsed := 0.
var samples := 0
var late := 0
var mean_ms := .0
var late_percent := 0
var slow := 0
var fast := 0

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
	var automatic = c.get_value("view","auto_detail",false)
	adaptive = automatic if automatic is bool else false
	apply(row)
	var force = c.get_value("view","shake",1)
	if force is int and force in [0,1,2]: shake = force

func apply(row: Array):
	var changed_mode := shadow!=int(row[2]) or aa!=int(row[3])
	distance = int(row[0])
	detail = int(row[1])
	shadow = int(row[2])
	aa = int(row[3])
	cap = int(row[4])
	var vp: Viewport = game.get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_4X,Viewport.MSAA_8X][aa]
	reset_window()
	relief = 0
	adjust_budget()
	game.day_sun.shadow_enabled = shadow!=0
	if game.job==game.Job.HOME: house_light(game.day_sun)
	Engine.max_fps = RATES[cap]
	if changed_mode: preload("res://village/paint_start.gd").prepare_mode(game)

# Cover the players and porch in the near split. The small yard doesn't
# need four overlapping shadow passes at the standard distance. Keep
# the original four splits for extended-range shadows and other jobs.
func house_light(sun: DirectionalLight3D,inside:=true):
	var compact := inside and shadow<2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if compact else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_split_1 = .20 if compact else .10

func adjust_budget():
	var vp: Viewport = game.get_viewport()
	vp.mesh_lod_threshold = [2.3,1.,.69][distance]*[1.,1.58,2.24][relief]
	game.day_sun.directional_shadow_max_distance = depth(58. if game.street() else 52.)

func reset_window():
	samples = 0
	elapsed = 0.
	late = 0
	slow = 0
	fast = 0

# Render frames only. Never reallocate the MSAA framebuffer at speed or
# change the time step, contact bodies, traffic count or host simulation.
func sample_frame(dt: float):
	if dt<=0. or dt>.18:
		reset_window()
		return
	samples += 1
	elapsed += dt
	if dt>.020: late += 1
	if elapsed<1.: return
	mean_ms = 1000.*elapsed/samples
	late_percent = roundi(late*100./samples)
	samples = 0
	elapsed = 0.
	late = 0
	if not adaptive: return
	slow = slow+1 if mean_ms>=19.4 or late_percent>=28 else 0
	fast = fast+1 if mean_ms<=17.45 and late_percent<=4 else 0
	if (slow>=2 and relief<2) or (fast>=14 and relief>0):
		relief += 1 if slow>=2 else -1
		reset_window()
		adjust_budget()

func effects() -> int:
	return maxi(0,detail-relief)

func depth(base: float) -> float:
	return base*(1.35 if shadow==2 else 1.)*[1.,.74,.50][relief]

func values() -> Array:
	return [distance,detail,shadow,aa,cap]

func change(k: int):
	var row := values()
	if k==-1:
		row = STOCK.duplicate()
		shake = 1
		adaptive = false
	elif k==-4:
		adaptive = not adaptive
	elif k==-3:
		shake = (shake+1)%3
	elif k==-2:
		row.fill((distance+1)%3)
		row[4] = cap
	else:
		row[k] = (row[k]+1)%(5 if k==4 else 3)
	apply(row)
	if not storage.is_empty():
		var cfg := ConfigFile.new()
		cfg.set_value("view","knobs",row)
		cfg.set_value("view","shake",shake)
		cfg.set_value("view","auto_detail",adaptive)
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
	ui.card("시점","카메라 흔들림","급제동과 충격 때만 적용해요. 끄면 상하좌우 떨림이 사라져요.",["끄기","약하게","기본"][shake],change.bind(-3))
	var adaptive_state: String = (["원래 화질","1단계 절약","2단계 절약"][relief] if adaptive else "수동 설정")
	ui.card("자동","프레임 안정화   ·   "+adaptive_state,"느려지면 먼 경치와 그림자를 줄였다가 여유가 생기면 복원해요.","끄기" if adaptive else "사용하기",change.bind(-4))
	var reading := "화면을 측정하고 있어요" if mean_ms==0. else "평균 %.1f ms   ·   20 ms 초과 %d%%"%[mean_ms,late_percent]
	ui.card("속도",reading,"최근 1초의 프레임 시간이에요. 짧을수록 더 부드러워요.","내 PC")
	var link := "오프라인 연습" if game.solo else "연결을 확인하고 있어요"
	var note := "이 모드는 네트워크를 사용하지 않아요." if game.solo else "방이 열리면 주기적으로 신호를 확인해요."
	if not game.solo and game.rtt>=0 and Time.get_ticks_msec()-game.ping_at<4500:
		link = "왕복   ·   "+game.quality
		note = "지연 변화 약 %d ms. 경로가 바뀌면 다시 측정해요."%roundi(game.variation)
	ui.card("연결",link,note,"두 사람" if not game.solo else "싱글")
