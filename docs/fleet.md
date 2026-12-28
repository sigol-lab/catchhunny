# 차량 모델과 작업 장비

## 현행 모델

플레이 차량 26종은 [차량 폴더](../assets/vehicles)에 있다. 픽업트럭은 폴더 바로 아래, 나머지는 `fleet/` 아래에 있다. 공용 장비 18개는 [fittings.glb](../assets/vehicles/fittings.glb)에 묶여 있고 [마을 교통 6종](../assets/village/traffic.glb)은 한 파일 안에서 각각 다른 메시를 쓴다.

- 게임은 기존 차체와 좌석, 바퀴, 적재 슬롯, 문과 장비의 축을 사용한다. 각 장식은 해당 힌지나 장비에 붙는다. GLB에서 보이는 외곽선과 주행용 충돌체는 별개다. 범퍼 장식과 얇은 와이퍼에는 별도 충돌체가 없다.
- 도색은 `enamel` 또는 픽업트럭의 `paint_teal` 슬롯에 적용한다. 픽업트럭의 도색 가능 부품 9개는 모두 첫 슬롯에 이 재질을 두어야 한다. 크롬, 유리, 고무, 목재, 시트와 쇼핑 카트 손잡이는 독립 재질이다.
- 금속판, 타이어, 시트, 목재에는 반복 UV를 사용한다. 요철을 표현하는 재질은 모서리마다 투영 방향과 탄젠트를 분리한다. 유리의 두 번째 UV는 위쪽 선팅의 세기를 정한다. 전체 차체에 걸친 새 래핑 이미지를 쓰려면 별도 UV 아틀라스를 설계한다.
- `day.webp`와 `night.webp`는 게임 안 마을에서 촬영한 파노라마다. [차체 셰이더](../jobs/coach_finish.gdshader)가 카메라 방향과 시각, 비에 맞춰 섞는다. 근처에 움직이는 차량이나 캐릭터가 거울에 그대로 비치지는 않는다.
- [작업 장비](../jobs/workshop_art.gd)와 [크레인](../jobs/vehicle_art.gd)이 런타임에 실린더와 로드, 천공기 가이드, 훅, 호퍼 등을 연결한다. 궤도는 좌우 트랙 슈 한 개씩을 인스턴싱한다. 차종 GLB를 단독으로 열면 런타임 부품은 나타나지 않는다.

## Blender 4.5에서 재생성

기준 모델은 Git 태그 `v2.0.0`에 들어 있다. 아래 명령은 저장소 최상위에서 실행한다. 기준 모델과 출력 폴더는 분리하고 현재 차량 폴더에 마감 작업을 반복 적용하지 않는다.

```powershell
New-Item -ItemType Directory -Force .tests/rebuild
git archive --format=zip --output=.tests/rebuild/base.zip v2.0.0 assets/vehicles
Expand-Archive -LiteralPath .tests/rebuild/base.zip -DestinationPath .tests/rebuild/original
blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python tools/coachwork/build.py -- --source .tests/rebuild/original/assets/vehicles --out .tests/rebuild/models --samples 16
blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python tools/coachwork/editable.py -- --source .tests/rebuild/models --out .tests/rebuild/blender
blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python tools/mainstreet/build.py -- --only traffic --ao 14 --out .tests/rebuild/traffic --blend .tests/rebuild/blender/traffic.blend
```

[빌더](../tools/coachwork/build.py) 뒤에 차종 번호를 붙이면 해당 모델만 다시 만든다. `--samples 0`은 빠른 조형 검토용이다. 최종본은 부품마다 주변광 차폐를 16방향에서 계산한다. 편집용 Blender 파일은 텍스처를 내장한다. 궤도와 굴삭기 팔은 보기 좋은 자세로 배치하며, 공용 장비 파일의 각 부품은 작업하기 쉽게 떨어뜨려 놓는다. 편집 화면 전체를 그대로 GLB로 내보내면 런타임 조립과 중복될 수 있다.

검토를 마친 GLB를 같은 상대 경로로 `assets/vehicles/`에 반영한다. 마을 교통을 재생성할 때는 `traffic.glb`와 `assets/village/catalog.json`의 `group == "traffic"`인 여섯 항목을 키로 맞춰 함께 갱신한다. 전체 마을 카탈로그의 다른 항목은 유지한다.

## 모델 확인

```powershell
python tools/verify_models.py
python tools/verify_village.py
godot --path . --resolution 1920x1080 --disable-vsync --fixed-fps 30 --audio-driver Dummy --script res://tools/coachwork/showroom.gd -- frames=3
```

[촬영 장면](../tools/coachwork/showroom.gd)은 프로필을 저장하지 않고 각 모델의 도색 변경과 복원, 가동부의 변환을 확인한다. `frames=3` 뒤에 `1 3 4`를 붙이면 픽업트럭, 지게차, 굴삭기만 출력한다. 결과는 `.tests/coachwork/stills/`에 쓴다. 촬영에는 그래픽 장치가 필요하다. 주행이나 네트워크를 시험하는 장면은 아니다.

마을 파노라마를 갱신할 때는 `tools/coachwork/panorama.gd`를 렌더링 가능한 Godot에서 실행한다. 기존 두 WebP가 교체된다.

## 이전 모델 제작 기록

1.1에서는 아래 제작 공정을 마친 GLB에 바퀴와 하부 장식, 표면 처리를 더합니다. 재생성 전에 [차량 마감 단계](village-art.md#차량-26종)를 확인하세요.

Blender 4.5에서 작업했다. 게임의 앞쪽은 -Z, 위쪽은 +Y다. 차종 번호는 jobs/vehicle_art.gd의 enum을 따른다. 25는 기본 이사 트럭이다. 0부터 25까지 중 1번 픽업트럭만 [별도 제작 절차](pickup.md)를 쓴다. 나머지 25종에는 지게차와 굴삭기도 포함된다.

```sh
blender --background --factory-startup --python-exit-code 1 --python tools/build_fleet.py -- 3 4
```

두 번호를 지우면 전체를 다시 만든다. 실행하면 해당 차종의 ../Catch-hunny-0.20-Blender/*.blend와 assets/vehicles/fleet/*.glb가 덮어써지므로 수작업 수정본은 별도 보관한다. 부품마다 UV를 따로 펼쳤다. 차체 전체가 하나의 텍스처를 공유하려면 UV를 합쳐 다시 패킹해야 한다.

### 표면 이미지만 바꿀 때

원본은 별도로 보관한다. ZIP 배포 폴더에서 수정할 파일은 **assets/vehicles/fleet/** 아래 각 차종의 GLB와 픽업 전용 `assets/vehicles/pickup.glb`다. 새 GLB를 원본과 **같은 이름으로 다른 폴더에** 저장한 다음 `tools/check_reskin.cmd` 위로 끌어놓는다. CLI에서는 `python tools/check_reskin.py 수정본경로`로 검사한다. 통과한 뒤 두 PC에서 게임을 닫고 각 파일을 교체한다. 단일 실행 파일을 다시 풀면 배포 원본으로 돌아갈 수 있으므로 수정용으로는 ZIP을 권한다.

딜러 색상은 픽업의 `paint_teal`, 나머지 모델의 `enamel` 재질을 기준으로 한다. 노드 이름·축·원점·크기·UV·도색 슬롯은 유지한다. 로고나 크롬 등 색을 바꾸지 않을 부위는 도색 슬롯과 분리한다. 새 쇼핑 카트의 손잡이 이미지는 사용자 수정본에 포함되어 있다. 생성 도구를 다시 실행하면 해당 수작업 이미지가 사라질 수 있다.

### 장비 제작

- tools/build_fleet.py는 tools/industrial.py와 tools/fleet_details.py를 불러온다. 조작 가능한 부품은 원점과 계층을 그대로 두고 축, 림, 트레드, 유압 장치, 계기판과 손잡이 등을 붙인다.
- 3번 지게차는 mast 아래의 carriage가 오르내린다. 4번 굴삭기는 turret → boom → stick → scoop 순서로 연결한다. 운전석은 turret의 로컬 좌표 (-0.5, 0.06, -0.08)를 따른다.
- 굴삭기와 불도저는 Blender에서 각각 한 쌍의 원본 슈를 두고 Godot에서 한쪽당 각각 40개와 48개를 MultiMesh로 반복한다. 진행 속도와 선회에 따라 좌우 궤도를 따로 보낸다.
- coach는 차체, enamel은 도장 재질이다. 기본 트럭의 차고 도색은 이 재질만 바꾼다.
- front와 axle로 시작하는 오브젝트의 중심은 바퀴 축이다. 도어의 자식으로 창문을 유지한다. 조향, 창문, 와이퍼, 등화류는 jobs/fleet_model.gd에서 연결한다.
- 장비는 Godot의 기존 관절에 메시를 장착한다. 부품의 원점과 로컬 축을 유지한다. 유압 실린더, 일부 링크와 케이블, 물줄기, 물리 충돌과 화물 판정은 게임이 담당한다. Blender 원본에 게임 동작 애니메이션은 들어 있지 않다.
- Godot의 런타임 GLTFDocument로 읽으므로 에디터의 임포트 캐시는 필요 없다. Windows 패키지에는 GLB 원본이 포함된다.

```sh
python tools/verify_models.py
python tools/verify.py GODOT fleet_film fleet machines dashboard motor_pool freight pickup night_drive
GODOT --path . --resolution 1280x720 --write-movie .tests/fleet_film.avi --fixed-fps 30 --script res://tests/fleet_film.gd
```

verify_models.py는 26종의 GLB 구성, 꼭짓점·삼각형·UV·법선, 도장용 재질과 주요 가동축을 확인한다. 설치 폴더도 같은 스크립트에 경로를 덧붙여 확인할 수 있다. GLB 안에는 탈것별 메시와 재질이 있고 충돌체·승하차·하중·화물 상태는 Godot에서 계산한다.

GODOT은 Godot 4.5.1 실행 파일 경로로 바꾼다. 촬영은 차량마다 6초다. 시연용으로 초기 위치, 탑승자, 화물, 수리가 끝난 보트를 준비하고 60Hz로 조작 입력을 보낸다. 장비 작동과 주행은 실제 게임 상태에서 계산한다.

## 영상에서 차종 찾기

[26종 주행 영상](https://github.com/sigol-lab/catchhunny/releases/download/v0.19.0/Catch-hunny-0.19-Fleet.mp4)에는 6초마다 차종별 챕터가 있다. 마을 지도에서 **토크 · 차량 구매**를 누르면 공동 차고로 안내한다. 시승과 장비별 키는 [조작 안내서](../PLAY.md#승하차와-차량-조작판)에서 볼 수 있다.

|시작|차량|영상에 나오는 조작|이용 방법|모델 파일|
|---|---|---|---|---|
|00:00|기본 이사 트럭|앞유리 와이퍼|이사 의뢰|[moving.glb](../assets/vehicles/fleet/moving.glb)|
|00:06|픽업트럭|짐칸 문 열기|기본 제공|[pickup.glb](../assets/vehicles/pickup.glb)|
|00:12|지게차|팔레트 들어 올리기|기본 제공|[fork.glb](../assets/vehicles/fleet/fork.glb)|
|00:18|굴삭기|굴착 · 버킷 말기와 선회|1,400 코인|[digger.glb](../assets/vehicles/fleet/digger.glb)|
|00:24|경차|해치 열기|480 코인|[mini.glb](../assets/vehicles/fleet/mini.glb)|
|00:30|이삿짐 트럭|리프트 내리기|960 코인|[van.glb](../assets/vehicles/fleet/van.glb)|
|00:36|골프 카트|뒷문 열기|430 코인|[cart.glb](../assets/vehicles/fleet/cart.glb)|
|00:42|트랙터|트레일러 분리와 제설판|810 코인|[tractor.glb](../assets/vehicles/fleet/tractor.glb)|
|00:48|전동 킥보드|방향 전환|210 코인|[scooter.glb](../assets/vehicles/fleet/scooter.glb)|
|00:54|쇼핑 카트|발로 밀기|100 코인|[trolley.glb](../assets/vehicles/fleet/trolley.glb)|
|01:00|잔디깎이|회전날 내리기|550 코인|[mower.glb](../assets/vehicles/fleet/mower.glb)|
|01:06|보트|부두 출항|수상 현장|[boat.glb](../assets/vehicles/fleet/boat.glb)|
|01:12|이동식 크레인|붐 연장과 선회|1,560 코인|[crane.glb](../assets/vehicles/fleet/crane.glb)|
|01:18|견인차|경사판과 윈치|1,150 코인|[tow.glb](../assets/vehicles/fleet/tow.glb)|
|01:24|사다리차|사다리 상승과 연장|1,950 코인|[ladder.glb](../assets/vehicles/fleet/ladder.glb)|
|01:30|고소작업차|작업대 올리기|1,450 코인|[skylift.glb](../assets/vehicles/fleet/skylift.glb)|
|01:36|휠로더|버킷 들기와 기울이기|1,730 코인|[loader.glb](../assets/vehicles/fleet/loader.glb)|
|01:42|덤프트럭|적재함 기울이기|1,280 코인|[tipper.glb](../assets/vehicles/fleet/tipper.glb)|
|01:48|레미콘|슈트 회전과 배출|2,100 코인|[mixer.glb](../assets/vehicles/fleet/mixer.glb)|
|01:54|소방 펌프차|방수포 조준과 분사|2,350 코인|[fire.glb](../assets/vehicles/fleet/fire.glb)|
|02:00|노면 청소차|브러시 회전|1,340 코인|[sweeper.glb](../assets/vehicles/fleet/sweeper.glb)|
|02:06|진동 롤러|다짐과 진동|1,490 코인|[roller.glb](../assets/vehicles/fleet/roller.glb)|
|02:12|불도저|블레이드 각도 조절|1,610 코인|[dozer.glb](../assets/vehicles/fleet/dozer.glb)|
|02:18|집게차|집게로 들어 올리기|2,040 코인|[logger.glb](../assets/vehicles/fleet/logger.glb)|
|02:24|천공기|드릴 회전과 굴착|2,130 코인|[auger.glb](../assets/vehicles/fleet/auger.glb)|
|02:30|압축 수거차|들어 올려 압축하기|1,790 코인|[refuse.glb](../assets/vehicles/fleet/refuse.glb)|
