# 차량 23종 제작과 검증

Blender 4.5에서 작업했다. 게임의 앞쪽은 -Z, 위쪽은 +Y다. 차종 번호는 jobs/vehicle_art.gd의 enum을 따른다. 25는 기본 이사 트럭이다. 1, 3, 4는 생성하지 않는다.

```sh
blender --background --factory-startup --python-exit-code 1 --python tools/build_fleet.py -- 13 14
```

두 번호를 지우면 전체를 다시 만든다. 실행하면 해당 차종의 ../Catch-hunny-Fleet-Blender/*.blend와 assets/vehicles/fleet/*.glb가 덮어써지므로 수작업 수정본은 별도 보관한다. 부품마다 UV를 따로 펼쳤다. 차체 전체가 하나의 텍스처를 공유하려면 UV를 합쳐 다시 패킹해야 한다.

- coach는 차체, enamel은 도장 재질이다. 기본 트럭의 차고 도색은 이 재질만 바꾼다.
- front와 axle로 시작하는 오브젝트의 중심은 바퀴 축이다. 도어의 자식으로 창문을 유지한다. 조향, 창문, 와이퍼, 등화류는 jobs/fleet_model.gd에서 연결한다.
- 장비는 Godot의 기존 관절에 메시를 장착한다. 부품의 원점과 로컬 축을 유지한다. 유압 실린더, 일부 링크와 케이블, 물줄기, 물리 충돌과 화물 판정은 게임이 담당한다. Blender 원본에 게임 동작 애니메이션은 들어 있지 않다.
- Godot의 런타임 GLTFDocument로 읽으므로 에디터의 임포트 캐시는 필요 없다. Windows 패키지에는 GLB 원본이 포함된다.

```sh
python tools/verify.py GODOT fleet_film fleet machines dashboard motor_pool freight pickup
GODOT --path . --resolution 1280x720 --write-movie .tests/fleet_film.avi --fixed-fps 30 --script res://tests/fleet_film.gd
```

GODOT은 Godot 4.5.1 실행 파일 경로로 바꾼다. 촬영은 차량마다 6초다. 시연용으로 초기 위치, 탑승자, 화물, 수리가 끝난 보트를 준비하고 60Hz로 조작 입력을 보낸다. 장비 작동과 주행은 실제 게임 상태에서 계산한다.
