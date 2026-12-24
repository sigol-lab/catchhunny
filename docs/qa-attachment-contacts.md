# Catch hunny 도보 의뢰와 특수차 충돌 재검사

Godot 4.5.1 콘솔에서 60Hz로 두 캐릭터를 자동 조작했다. 아래 결과는 로컬 소스 기준이다.

## 검사 범위와 결과

- 유료 의뢰 46건은 현장 시작부터 완료 및 보상까지 통과했다. 목장 세차와 분리수거는 한 세션에 묶었다. 출동 차량과 장비 상자를 인계하지 않았다. 작업 대상인 고객 차량, 시험 운항할 배, 현장 설비와 기본 동작은 사용했다.
- 정지 장비의 충돌을 적용한 뒤 전체 실행에서 43건이 성공했다. 야적장 44번과 도로 공사 46·47번을 수정 후 처음부터 다시 완료했다. 마지막 결과는 개별 재실행을 합친 수치다.
- 중장비를 쓰는 기존 방식으로도 44·46·47번을 완료했다. 야적장 휠로더는 2.1m 뒤로 옮겼다. 천공기와 집게차는 돌출부를 피해 걷도록 테스트 경로를 조정했다. 하역은 최대 180프레임 동안 안착을 기다렸다.
- 별도로 48개 주소 모두 다른 의뢰를 병행하면서 NPC에게 두 번째 의뢰를 받고 빈손으로 입장한 뒤 종료 투표까지 확인했다. NPC와 입구 앞까지 이동은 단축했다. 이 검사는 46건의 정산 검사와 독립적이다.
- 소파 운반은 호스트 창에 W키와 마우스 이벤트를 보내고 2P 이동·잡기 패킷을 입력했다. 늦게 출발하고 도중에 내려놓은 뒤 역순으로 다시 들어 도착 시 한 번만 정산됐다.
- 나머지 의뢰는 게임 좌표를 읽어 이동과 행동 입력을 정했다. 실제 두 PC의 인터넷 연결과 화면을 보며 길을 찾는 난이도는 측정하지 않았다.

## 추가 경로 5건

| 의뢰 ID | 재현한 행동 |
|---|---|
| 12·13 | 견인 대상 세 대를 역순으로 밀고 도중에 75프레임 동안 손을 뗐다. |
| 44 | 엔진부터 옮기고 길 중간에 내려놓았다. 2P부터 다시 잡고, 도착 후 번갈아 던지거나 놓았다. |
| 48·49 | 낮은 화점부터 처리하고 분사를 끊었다 재개했다. 마지막 통풍구는 구조 상자 양쪽에서 동시에 조준했다. |

## 충돌 재현

시험장에서 시작 위치를 배치하고 탑승·작업 모드·방향·클릭 입력을 보냈다. 충격이나 장비 각도를 테스트가 직접 설정하지 않았다.

| 상황 | 관찰 |
|---|---|
| 정지 굴삭기 | 작업자가 버킷 중심에서 약 0.96m 떨어져 멈췄다. 정지 상태나 빗나간 회전에는 넘어지지 않았다. |
| 회전 버킷과 작업자 | 수정 전 이동량은 0m였다. 수정 후 약 0.85m 밀리고 발 높이가 약 0.27m까지 올라갔다. 머리가 낮아지고 다시 일어났다. 상대 복제 상태의 피격 시간과 운전자 안전도 검사했다. |
| 회전 버킷과 경차 | 경차가 약 2.02m 밀렸다. 멈춘 후 계속 밀리지 않았다. |
| 사다리차 | 세 단의 발판과 좌우 난간을 검사했다. 접거나 회전한 뒤 원래 위치에 충돌이 남지 않았다. 2.22m 높이 끝단을 회전할 때 지상에서는 무사했고 점프하면 맞았다. |
| 사다리 끝단과 덤프트럭 | 기존 충돌체는 운전석 상단을 놓쳤다. 보완 후 약 0.76m 옆으로 밀리고 호스트와 2P의 차량 위치가 일치했다. |

차량은 바퀴가 노면을 따르며 충격으로 밀리는 구조다. 공중 회전이나 전복은 구현하지 않았다. 충돌체는 상자로 근사하며 모든 장비와 모든 대상의 조합을 검사한 것은 아니다.

## 다시 실행하기

PowerShell에서 프로젝트 루트를 열고 `$g`에 Godot 콘솔 실행 파일 경로를 넣는다.

```powershell
python tools/foot.py $g
python tools/foot.py $g --detour
python tools/verify.py $g parallel_foot sofa_controls attachment_hits driving_hud fleet machines vehicle road_clearance street_contacts physics tumble side_contacts click controls hand_work seat_order trade_detours depot civil civil_b
```

## 의뢰별 최종 로그

### foot

~~~text
0 PASS sofa carried direct, one payment
1+2 PASS 24 foamed and rinsed in 11.2 s, 12 sorted in 23.2 s, saved 375+400 once each
3 PASS 20 on foot, one receipt, 1095.04999999933 s
4 PASS all 3 vans, 72 spots, 216 passes, payout, 244.5 simulated s
5 PASS full cleanup 60 items + 24 spills. Time 320 s, walks [1176.931407578, 1158.8226656206] m
7 PASS full 바닷바람 폐차장 36 parts, 3 cars, paid once at 256 s
8 PASS full 다시 달리는 꼬마차 36 parts, 3 cars, paid once at 290 s
9 PASS inn 28 sections, 4 leaks, 4 paints, progress, shared payment at 326 s, 944 bytes
10 PASS 20 on foot, one receipt, 1165.5833333326 s
11 PASS 20 on foot, one receipt, 1137.39999999929 s
12 PASS 논둑길 긴급 견인 3 units, 110.5 s, walks 457 + 462 m, 1076 bytes, one payment
13 PASS 해안도로 구조대 3 units, 108.9 s, walks 460 + 462 m, 1076 bytes, one payment
14 PASS 오래된 헛간 철거 21 units, 230.8 s, walks 592 + 660 m, 1076 bytes, one payment
15 PASS 식당 문 닫는 날 21 units, 234.6 s, walks 600 + 666 m, 1076 bytes, one payment
16 PASS 아침 시장 택배 36 units, 1369.4 s, walks 3908 + 3992 m, 1076 bytes, one payment
17 PASS 과학실 가는 길 36 units, 1453.4 s, walks 4046 + 4131 m, 1076 bytes, one payment
18 PASS 도서관 책장 조립 27 units, 204.1 s, walks 600 + 603 m, 1076 bytes, one payment
19 PASS 신혼집 가구 조립 27 units, 209.3 s, walks 623 + 626 m, 1076 bytes, one payment
20 PASS 등대 유리창 청소 309 units, 732.4 s, walks 204 + 203 m, 1076 bytes, one payment
21 PASS 시청 유리창 청소 309 units, 732.4 s, walks 204 + 203 m, 1076 bytes, one payment
22 PASS 솔숲 야영장 24 units, 389.7 s, walks 1188 + 1196 m, 1076 bytes, one payment
23 PASS 강변의 비 가림막 24 units, 388.5 s, walks 1184 + 1191 m, 1076 bytes, one payment
24 PASS 옛 부두 보물 인양 88 units, 287.6 s, walks 395 + 389 m, 1076 bytes, one payment
25 PASS 푸른 만의 금고 88 units, 287.7 s, walks 395 + 389 m, 1076 bytes, one payment
26 PASS 산장의 첫눈 26 units, 922.4 s, walks 1949 + 1928 m, 1076 bytes, one payment
27 PASS 눈 덮인 종점 26 units, 1027.4 s, walks 2158 + 2155 m, 1076 bytes, one payment
28 PASS 양 떼가 나간 날 43 units, 661.8 s, walks 2135 + 2130 m, 1076 bytes, one payment
29 PASS 낙농장 울타리 37 units, 707.9 s, walks 2136 + 2121 m, 1076 bytes, one payment
30 PASS 회관 잔디밭 1196 units, 464.1 s, walks 1299 + 1294 m, 1076 bytes, one payment
31 PASS 과수원의 가을 1196 units, 477.8 s, walks 1348 + 1294 m, 1076 bytes, one payment
32 PASS 노을빛 관람차 43 units, 487.7 s, walks 1232 + 1236 m, 1076 bytes, one payment
33 PASS 별사탕 회전목마 43 units, 481.9 s, walks 1232 + 1236 m, 1076 bytes, one payment
34 PASS 어선 고치는 날 45 units, 265.0 s, walks 178 + 118 m, 1076 bytes, one payment
35 PASS 호수 대여소 45 units, 268.9 s, walks 171 + 118 m, 1076 bytes, one payment
36 PASS 벼룩시장 복원사 69 units, 215.1 s, walks 501 + 452 m, 1076 bytes, one payment
37 PASS 재봉소의 오래된 틀 69 units, 220.2 s, walks 500 + 450 m, 1076 bytes, one payment
38 PASS 목욕탕 출장 수리 63 units, 207.3 s, walks 659 + 561 m, 1076 bytes, one payment
39 PASS 공동 주방 수리 63 units, 207.4 s, walks 659 + 561 m, 1076 bytes, one payment
43 PASS 장터 골목 수거일 114 units, 181.5 s, walks 508 + 532 m, 1076 bytes, one payment
44 PASS 강둑 야적장 반출 40 units, 1061.6 s, walks 3154 + 3154 m, 1076 bytes, one payment
45 PASS 골목에 별을 켜요 96 units, 265.4 s, walks 181 + 209 m, 1076 bytes, one payment
46 PASS 숲길 다시 잇기 352 units, 288.7 s, walks 288 + 153 m, 1076 bytes, one payment
47 PASS 해안도로 난간 공사 352 units, 322.3 s, walks 288 + 172 m, 1076 bytes, one payment
48 PASS 불꽃놀이 뒤의 부두 144 units, 649.4 s, walks 692 + 682 m, 1076 bytes, one payment
49 PASS 단풍 야영장 소동 144 units, 593.0 s, walks 671 + 666 m, 1076 bytes, one payment
~~~

### detour

~~~text
12 PASS 논둑길 긴급 견인 3 units, 112.7 s, walks 458 + 461 m, 1076 bytes, one payment
13 PASS 해안도로 구조대 3 units, 114.6 s, walks 467 + 469 m, 1076 bytes, one payment
44 PASS 강둑 야적장 반출 40 units, 1087.7 s, walks 3135 + 3144 m, 1076 bytes, one payment
48 PASS 불꽃놀이 뒤의 부두 144 units, 758.5 s, walks 690 + 686 m, 1076 bytes, one payment
49 PASS 단풍 야영장 소동 144 units, 759.3 s, walks 692 + 694 m, 1076 bytes, one payment
~~~

### verify

~~~text
parallel_foot PASS 48 secondary jobs, 0 case handovers, independent routes, HUD and close votes
sofa_controls PASS viewport clicks, W, guest packets, stop, drop, regrip and delivery
attachment_hits PASS attachment contacts, free aim, recovery and replicated state
driving_hud PASS HUD, left/right, U-turn, hydraulic shove, fork and boosted speed
fleet PASS all 12 rigs, handovers, steering, tools, helper on trolley, snapshots, recovery
machines PASS two-seat machinery, all 12 attachments, manual hydraulics and remote poses
vehicle PASS crew, passenger window, network, alternate exit, handover, bumper, damage and new truck
road_clearance PASS drivable clearance over 52.4 km (2959 sections), all 9 river and 8 outer bridges, 96 routes from both possible warehouse sites
street_contacts PASS 13 street contacts, impacts, recovery, cargo, rebase and replica 0.003 m
physics PASS single-handed tilt, lift, loading, belt, slalom, unload, carry to rug (42 s)
tumble PASS punch, pull, recover, pet, pickup, drive, exit, put down, remote state
side_contacts PASS second job rental, two street origins, head-on bump, guest, retreat, exit and independent progress
click PASS mouse press, carry, release, gesture, spray, cannon, UI capture, map, NPC and design
controls PASS settings, map, account overrides, swap, typing guards, sprint, carry, peer flags, rendered=false
hand_work PASS 17 manual sites, chocks, overhang, stacking, cold hydrant, double hose, three payouts and guest agreement
seat_order PASS seat ordering, repeat enter/exit, active driver, old job and reordered movement
trade_detours PASS wrong door, wrap, shelf, fit twice, undo, blocked gates, fence, valve, wrong spare, hydrant, partial double fire, 25 attempts and 12 reloads
depot PASS 강둑 야적장 반출 40 units, 577.4 s, walks 17 + 98 m, 1076 bytes, one payment
civil PASS 숲길 다시 잇기 352 units, 652.1 s, walks 121 + 123 m, 1076 bytes, one payment
civil_b PASS 해안도로 난간 공사 352 units, 686.8 s, walks 121 + 123 m, 1076 bytes, one payment
~~~
