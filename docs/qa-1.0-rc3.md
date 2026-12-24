# Catch hunny 1.0 RC3 의뢰 검사

작업 차종, 장비 상자 인계, 윈치 사용 이력과 적재 이력을 정산 조건에서 제외했다. 현장 자체의 결과와 보수는 유지한다. [조작 안내](../PLAY.md#손작업과-운반)

## 어떤 범위를 확인했나

- **정산 경계** — `open_contracts`가 마을에서 보수 있는 46곳을 열었다. 소파는 트럭 없이 러그에 떨어뜨리고, 목장 세차는 RC2에서 남겨 둔 정산 대기를 재현했다. 나머지는 최종 완료 콜백을 호출했다. 전부 장비 없이 한 번만 지급됐다. 마지막에는 빈 대여 견인차를 직접 운전해 현장 윈치와 운전석이 연결되는지 확인했다.
- **대체 작업** — `hand_work`는 작업자와 물건을 시험 위치로 옮겼다. 이동 물체는 물리 프레임으로, 제자리 손작업은 0.1초 간격으로 검사했다. 진행도에 직접 값을 쓰지 않았다. 17개 현장 중 별등 96개와 도로 두 곳 각 352단계는 끝까지 정산했다. 다른 14곳은 개별 목표와 거부 조건을 확인했다.
- **오판 방지** — 고임목이 남은 차, 칸에 완전히 들어오지 않은 차, 떨어지는 정원 물건, 닫힌 급수전, 혼자 겨냥한 이중 화재, 닦지 않은 창 가장자리, 잘못된 주소와 포장, 바닥에 둔 선반 택배를 검사했다. 일반 택배를 다른 상자 위에 쌓아 그대로 인도했다.
- **기존 방식** — 견인·조립·배달·소방의 두 변형씩은 순서를 바꿔 끝까지 진행했다. 3개 이사 현장에서 짐 60개를 역순으로 보냈다. 43개 일반 의뢰를 두 번 섞어 총 3,529개 조작과 172회 저장 중단·복원을 검사했다.
- **멀티플레이** — 두 차량 운전 중 게스트가 마을 운전자를 이사 트럭 좌석에 붙이던 오류를 수정했다. 시점 재생 검사의 모의 세션에도 차량 구분을 추가했다. 동시 의뢰 테스트는 인계 전 즉시 정산과 나중에 장비를 받아도 한 번만 지급되는지를 검사한다. 두 대가 서쪽으로 출동하는 테스트에서 굴삭기가 연석에 걸려 자동 운전의 주행선을 1.85m 옮겼다. 충돌체는 유지했다.
- **고지연** — 기본 입력과 양쪽 문 동시 탑승, 이사 3곳, 모의 왕복 500·600·700ms의 18가지 조합을 통과했다. 일부 입력과 상태 보고를 의도적으로 누락했다.

Windows 실행판은 추출한 270개 파일의 바이트와 게임 스크립트를 대조했다. 패키지의 Godot 두 프로세스를 한 PC에서 연결해 동시 의뢰와 재접속, 특장차 운전·좌석 교대, 대여차 상자 두 개 하차, 운송 중 재접속과 소파 배달을 확인했다. 마지막 저장에는 450코인 한 건이 기록됐다. Python 통신 검사 10개가 통과했고 외부 인터넷 연결 선택 검사는 제외했다.

Godot 자동 검사 70종의 마지막 로그에서 PASS와 오류·경고 부재를 확인했다. 모든 의뢰를 모든 수단으로 처음부터 끝까지 플레이한 검사는 아니다. 실제 가정 간 인터넷과 운영 지갑은 사용하지 않았다.

## 재현 예시

저장소 루트의 PowerShell에서 Godot 4.5.1 콘솔 경로를 `$godot`으로 지정한다.

```powershell
python tools/verify.py $godot open_contracts hand_work parcel_physics parcel_physics_b alternate_move
python tools/verify.py $godot split_shift two_jobs convoy motion_playback case_unload independent parallel_all
python tools/verify.py $godot creative_tow creative_tow_b creative_assemble creative_assemble_b creative_delivery creative_delivery_b creative_brigade creative_brigade_b
python tools/verify.py $godot trade_detours job_shuffle job_shuffle_b walking_relay walking_relay_b
python tools/check_delay.py $godot --profiles original both --workers 2
```
