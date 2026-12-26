# 1.1 그래픽 제작 안내

게임은 마을 배치와 물리 상태를 Godot에서 계산하고, 모델은 Blender의 Python API로 빌드해 GLB로 읽습니다. 일반 플레이에는 Blender나 Python이 필요 없습니다.

![첫 소파 배달](first-move-11.webp)

## 무엇이 어디에 있나요

| 찾는 것 | 원본과 게임 파일 | 담당 코드 |
| --- | --- | --- |
| 마을 건물, 상점, 나무, 화단, 놀이기구, 도로 시설과 통행 차량 | [모델 201종](../assets/village/catalog.json)과 같은 디렉터리의 GLB 12개 | [배치](../village/landscape.gd), [지형과 포장](../village/surfaces.gd), [들길](../village/outskirts.gd) |
| 이사 가구 20종과 상자 3종 | [목록](../assets/moving/catalog.json), [moving.glb](../assets/moving/moving.glb) | [물리 가구](../furniture.gd), [이사](../moving.gd), [제작](../tools/mainstreet/moving.py) |
| 집에 배치하는 벽, 바닥, 도구, 정원 소품 21종과 지붕, 기둥, 간판 5종 | [목록](../assets/homestead/catalog.json), [homestead.glb](../assets/homestead/homestead.glb) | [배치와 가림](../home/yard_space.gd), [꾸미기](../home/decor.gd), [제작](../tools/mainstreet/homestead.py) |
| 각 의뢰의 조경, 작업장, 눈, 풀, 물, 부두 바닥 | 마을과 같은 건물과 식물, 현장 전용 표면 | [현장 배치](../village/field_art.gd), [현장 재질](../village/field_finish.gdshader) |
| 운전하는 26종 | [픽업](../assets/vehicles/pickup.glb), [다른 25종](../assets/vehicles/fleet) | [차량 제작](fleet.md), [마감](../tools/mainstreet/finish_fleet.py) |

모델 수는 형상이 서로 다른 항목 기준입니다. 색상과 원거리 표현, 같은 나무를 반복한 횟수는 추가로 세지 않습니다. 마을에 배치된 173종과 꾸미기에서 더 만나는 28종을 합쳐 마을 201종입니다. 마을 시설 96개, 집 물건 111개에는 각각 이미 이용하던 상점 번호와 가격을 씁니다. 주행 가능한 26종의 개선은 새 모델 250종과 따로 계산합니다.

마을 전체를 하나의 GLB에 넣지 않습니다. 차도와 보도는 만나는 곳에서 겹치는 면을 잘라 내고, 흙길과 도로 경계는 같은 좌표에서 이어집니다. 포장과 지면의 이음새는 [surfaces.gd](../village/surfaces.gd)의 도로 생성 순서를 먼저 확인하세요. 장소를 옮길 때 움직이는 기반 지형은 표면의 좌표를 모델에 두어 무늬가 미끄러지지 않게 합니다.

## 모델을 바꾸기 전에

- [collection.gd](../village/collection.gd)가 복원하는 한 모델은 하나의 메시이고 한 재질을 사용합니다. 반복 요소는 공간 구역별로 묶습니다. 작은 부품의 노출 거리가 달라도 문, 회전축, 기둥처럼 따로 움직이는 부분은 부모에 남습니다.
- [mesh.py](../tools/mainstreet/mesh.py)의 길이 단위는 미터입니다. +Y가 위, 정면은 +Z입니다. 운전하는 차량의 앞은 −Z입니다. 이삿짐 메시 원점은 충돌 상자의 중심, 집에 놓는 벽은 바닥 중앙입니다. Blender 원본은 살펴보기 좋게 간격을 두어 펼쳐 놓습니다.
- 가까운 곳의 형상부터 지우는 순서는 면의 `tier` 속성으로 표시합니다. 0은 항상 남는 윤곽, 1은 중간 거리, 2는 가까운 곳의 장식입니다. GLB의 인덱스 머리 구간은 먼 거리, 그다음까지는 중간 거리, 전체는 근거리입니다. 같은 꼭짓점을 공유합니다.
- `Orchard`는 접촉 음영을 구운 꼭짓점 색상입니다. 낮밤의 태양과 그림자는 게임에서 계산합니다. `surface`와 모델에 따라 `paint_mask`가 부품의 재질과 도색 영역을 정합니다. UV에는 일반 이미지 좌표 대신 재질, 움직임과 도색 정보가 들어갑니다. [전용 빌더](../tools/mainstreet/build.py)는 이 정보와 거리별 삼각형 수를 보존합니다. 일반 glTF 내보내기로 덮어쓰면 이 데이터가 사라질 수 있습니다.
- 새 도색은 메시를 공유해도 개별 가구의 재질에만 적용합니다. 보상인 민트색 소파 커버는 별도 영역을 사용합니다. 집의 문틀과 리프트는 두 기둥만 충돌합니다. 지붕은 시야를 위한 표시물입니다. 집의 네 모서리에 지지할 벽이 있고 시야를 가리지 않을 때만 다락 지붕을 보입니다. 바닥과 모서리 좌표는 [layout.gd](../home/layout.gd)와 맞춰야 합니다.
- 원본 수정을 계속 유지하려면 [모델별 제작 코드](../tools/mainstreet)와 배포할 GLB, 같은 위치의 `catalog.json`을 함께 관리합니다. 원본 .blend는 제작 결과를 직접 관찰하거나 편집할 수 있는 사본입니다. 그 안에서 바꾼 내용은 Python 빌더로 역수입되지 않습니다.

## 분리된 폴더에서 다시 만들기

Windows PowerShell에서 저장소 루트를 연 뒤 Blender 4.5 LTS를 사용합니다. 아래 경로는 예시입니다. 한 종류만 따로 만든 결과를 검증할 때도 나머지 두 묶음과 함께 둡니다. 마을의 하위 묶음 한 개만 지정하면 해당 GLB만 만들어지므로 배포하기 전에는 마을 전체의 목록을 갱신하세요.

```powershell
$blender = "C:\Program Files\Blender Foundation\Blender 4.5\blender.exe"
$stage = ".tests/rebuild-11"
& $blender --background --factory-startup -t 4 --python-exit-code 1 --python tools/mainstreet/build.py -- --ao 12 --out "$stage/assets/village" --blend "$stage/Village.blend"
& $blender --background --factory-startup -t 4 --python-exit-code 1 --python tools/mainstreet/build.py -- --only moving --ao 16 --out "$stage/assets/moving" --blend "$stage/Moving.blend"
& $blender --background --factory-startup -t 4 --python-exit-code 1 --python tools/mainstreet/build.py -- --only homestead --ao 16 --out "$stage/assets/homestead" --blend "$stage/Homestead.blend"
python -B tools/verify_village.py $stage
```

## 차량 26종

기존 차량의 색상, UV, 힌지와 동작을 유지하기 위해 마감은 원래 메시를 읽어 같은 부품에 세부 형상을 추가합니다. 타이어, 램프, 도어 고정구와 특수 장비를 부품 좌표에서 만듭니다. `OrchardTrim`이 이미 있으면 두 번 덧붙이지 않도록 빌더가 멈춥니다. 픽업, 지게차, 굴삭기와 카트도 이 검사를 거칩니다. 사용자가 제공한 카트의 손잡이 이미지도 원래 자리에 남습니다.

1.0의 마지막 로컬 커밋 `eb1789f`에 있던 GLB를 기준으로 한 재현 방법입니다. 이미 마감을 적용한 1.1 파일에 다시 실행하면 안 됩니다. 아래 예시는 해당 커밋이 포함된 로컬 저장소에서 사용합니다.

```powershell
New-Item -ItemType Directory -Force "$stage/source"
git archive --format=zip --output="$stage/fleet-base.zip" eb1789f assets/vehicles
Expand-Archive -LiteralPath "$stage/fleet-base.zip" -DestinationPath "$stage/source" -Force
& $blender --background --factory-startup -t 4 --python-exit-code 1 --python tools/mainstreet/finish_fleet.py -- --source "$stage/source/assets/vehicles" --out "$stage/assets/vehicles" --samples 16
python -B tools/verify_models.py $stage
```

게임에서 딜러 도색, 탑승, 조명, 유리, 힌지, 바퀴 회전과 특수 장비 동작을 함께 확인합니다. [픽업 작업 기록](pickup.md)과 [표면 수정 검사](fleet.md)도 참고하세요. 표면 이미지 교체 검사에는 현재 게임과 같은 버전의 원본 GLB가 필요합니다.

## 빠른 확인

아래는 작업 폴더에서 현재 모델을 그대로 읽는 독립 검사입니다. GLB 검사에는 같은 좌표에 포개진 삼각형과 노점·딜러·창고 등 여섯 곳의 천막을 뚫는 지지대 검사도 포함됩니다. Godot 4.5.1 콘솔 실행 파일을 `$godot`에 지정합니다. 검사 결과와 렌더링한 사진은 `.tests`에 둡니다.

```powershell
New-Item -ItemType Directory -Force .tests
python -B tools/verify_models.py
python -B tools/verify_village.py
& $godot --headless --fixed-fps 60 --path . --script res://tests/mainstreet.gd -- --solo --inspect-art
& $godot --headless --fixed-fps 60 --path . --script res://tests/field_review.gd -- --inspect-art
& $godot --headless --fixed-fps 60 --path . --script res://tests/household.gd -- --inspect-art
& $godot --headless --fixed-fps 60 --path . --script res://tests/homestead.gd -- --inspect-art
& $godot --resolution 1280x720 --audio-driver Dummy --path . --script res://tests/field_review.gd -- view front yard parlor lit
```

`--inspect-art`를 붙이면 화면 없는 검사에서도 모델을 읽습니다. 화면을 띄우는 마지막 검사에는 렌더러가 필요합니다. [검사 기록](qa-1.1.md)에는 성능 조건과 별도의 네트워크 검사 범위를 적었습니다.

## 게임 화면으로 확인하기

가까이에서 특정 부품을 확인할 때는 목록의 영문 이름을 고릅니다. 모든 모델을 한꺼번에 생성할 때는 마을, 이삿짐, 집 순서로 각각 실행합니다. 파일은 `.tests/samples/`에 저장됩니다. 도로 검사는 현장에서 약 260m 떨어진 곳에 차량을 배치한 뒤 키 입력으로 운전하고 제동해 진입합니다. 세 집의 내부 번호는 3, 10, 11입니다.

```powershell
& $godot --path . --resolution 640x360 --audio-driver Dummy --script res://tests/studio.gd -- petal_cart toast_stall dispatch_roof
& $godot --path . --resolution 640x360 --audio-driver Dummy --script res://tests/studio.gd
& $godot --path . --resolution 640x360 --audio-driver Dummy --script res://tests/studio.gd -- moving
& $godot --path . --resolution 640x360 --audio-driver Dummy --script res://tests/studio.gd -- homestead
& $godot --path . --resolution 1440x810 --audio-driver Dummy --fixed-fps 60 --script res://tests/gallery.gd -- --village photos warehouse market dealer arcade
foreach ($id in 3,10,11) {
    & $godot --path . --resolution 1280x720 --disable-vsync --max-fps 120 --audio-driver Dummy --script res://tests/render_approach.gd -- --solo --through-gate $id
    if ($LASTEXITCODE) { throw "Drive $id failed" }
}
```

## 다시 쓸 수 있는 촬영 도구

`tests/`에는 게임을 실행하고 화면을 기록하는 코드가 있습니다. `.tests/`에는 실행할 때 만든 로그, 임시 마을, 사진과 촬영 프레임이 생깁니다. 테스트를 정리할 때는 둘을 구분하세요. 같은 경로를 다시 쓰는 촬영 도구가 있으므로 마음에 드는 사진을 먼저 옮겨 두세요.

| 살펴볼 내용 | 저장소에서 열 파일 |
| --- | --- |
| 마을 전경, 날씨와 운전석 시야 | [마을 사진](../tests/village_photos.gd) · [외곽 풍경](../tests/scenic_view.gd) · [마을 주행](../tests/village_film.gd) |
| 부품과 도색 | [차량 앞뒤](../tests/fleet_gallery.gd) · [딜러 창](../tests/dealer_view.gd) · [메뉴와 차량](../tests/cloud_views.gd) |
| 짐이 손에서 트럭으로 넘어가는 과정 | [배송 영상](../tests/delivery_film.gd) · [두 시점의 사진](../tests/split_photos.gd) |
| 집과 장비 | [집과 화로](../tests/hearth_film.gd) · [출동 시연](../tests/service_film.gd) |
| 화면 속도와 현장 준비 | [일곱 구간](../tests/map_budget.gd) · [차량 접근](../tests/render_approach.gd) · [두 화면](../tests/display_pair.gd) |
| 이전 버전의 집과 장부 | [분리된 로컬 DB에서 저장 이관](../tests/upgrade_pair.py) |

이전 테스트에서 조작이나 경로가 어떻게 바뀌었는지는 [0.19 의뢰와 정산](qa-0.19.md), [0.20 온라인 접속](qa-0.20.md), [RC2 의뢰 물리](qa-rc2-physics.md), [도보 의뢰 46건](qa-foot-contracts.md), [특수 차량 접촉](qa-attachment-contacts.md) 기록에서 확인할 수 있습니다.
