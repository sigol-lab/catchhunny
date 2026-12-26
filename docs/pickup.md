# 픽업트럭 모델과 게임 연결

1.1에서는 아래 제작 공정을 마친 GLB에 바퀴와 하부 장식, 표면 처리를 더합니다. 재생성 전에 [차량 마감 단계](village-art.md#차량-26종)를 확인하세요.

이 모델은 마을과 작업 차량 목록의 PICKUP에 쓰인다. 이사 의뢰의 대형 트럭은 별도 모델이다.

- Blender 4.5에서 원본 pickup_truck.glb를 읽어 전방을 Godot의 -Z로 맞추고 1.16배 키웠다. 실내 머리 공간을 위해 지붕과 앞유리 프레임을 높였다. 0.19에서 tools/pickup_details.py로 차체와 바퀴, 문과 보닛에 별도 장식을 더했다.
- 재생성할 때는 원본 파일과 별도의 출력 경로 두 개를 지정한다. 아래 명령은 저장소 루트에서 실행한다. 원본은 사용자 제공 파일이다.
- 도장과 휠 장식은 paint_teal, hub_paint로 구분한다. 차량마다 pickup.paint(Color(...))를 호출하면 도장 패널의 재질만 복제한다. 게임 내 도색 메뉴는 별도다.
- 각 메시의 UV는 부품별로 사용한다. 차체, 도어, 보닛에 걸친 하나의 무늬를 만들 때는 부품별로 맞추거나 투사형 데칼을 사용한다.
- jobs/pickup.gd가 GLB를 한 번 읽고 PackedScene을 캐시한다. 차체, 운전석, 범퍼, 적재 바닥과 측판, 바퀴, 문과 보닛에 단순 충돌체를 붙인다. 좌석은 seat_L과 seat_R, 화물은 cargo_0부터 cargo_3까지를 사용한다.
- 주행 중 상자는 기존 고정 화물 방식을 따른다. 배치가 끝난 상자는 차체와 함께 움직이며 자유 낙하하지 않는다. 의뢰 도구는 여전히 측면 전용 슬롯을 쓴다.

```sh
blender --background --factory-startup --python-exit-code 1 --python tools/prepare_pickup.py -- /path/to/pickup_truck.glb ../Catch-hunny-0.19-Blender/pickup.blend assets/vehicles/pickup.glb
python tools/verify.py /path/to/godot pickup dashboard freight free_trip
```

tests/pickup.gd는 촬영용으로 시작 위치를 배치하고 이후에는 플레이어 이동과 버튼 입력으로 진행한다. 초당 60회 물리 갱신을 기준으로 한다.
