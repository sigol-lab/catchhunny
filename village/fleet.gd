extends RefCounted
## The shared save keeps purchases, then the model to bring back at each door.
## Both pads are always present. Boat #12 belongs on the water.
const FIRST := 8
const DESK := Vector2(-108.7,103.7)
const DEALER := ["토크","차량 딜러",DESK,3,"otter"]
const ENTRY := DESK+Vector2.DOWN*2.12
const PADS := [Vector2(-114,114.5), Vector2(-103,114.5)]
const PRICES := [480,0,960,0,1400,1560,1150,430,810,210,100,550,-1,
	1950,1450,1730,1280,2100,2350,1340,1490,1610,2040,2130,1790]
const BONUS := (1<<1)|(1<<3)
const MAXIMUM := ((1<<25)-1)^(1<<12)
const INITIAL := [BONUS,3,1]
const TITLE := ["작은 짐 · 뒷자리 접기","짐칸 · 뒷문","후방 리프트","포크 승강 · 기울기",
	"붐 · 암 · 버킷","후크 · 전자석","윈치 · 데크","골목길 주행","트레일러 · 제설날","깃발 표시","밀기 · 올라타기","회전날","",
	"바구니 · 신축","승강 · 돌출","퍼 올리기","적재함 기울이기","슈트 · 타설","물대포 · 급수","회전솔 · 흡입","진동 · 강약","삽날 · 각도","선회 · 집기","회전 · 굴착","호퍼 · 압축"]

static func legal(k: int) -> bool:
	return k>=0 and k<PRICES.size() and PRICES[k]>=0

static func clean(value: Variant) -> Array:
	if not value is Array or value.size()!=3:
		return []
	for n in value:
		if not (n is float or n is int) or not is_finite(n) or n<0 or n>0x1ffffff or n!=int(n):
			return []
	var keys := int(value[0])
	if keys&MAXIMUM!=keys or keys&BONUS!=BONUS:
		return []
	for k in [int(value[1]),int(value[2])]:
		if not legal(k) or not keys&(1<<k):
			return []
	return [keys,int(value[1]),int(value[2])]
