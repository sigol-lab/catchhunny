# Catch hunny 1.2 온라인 데이터 운영

마을은 **함께 들어온 두 게임 계정** 단위로 보관한다. 옷차림과 색상, 키 설정, 앨범은 **개인 계정**에 저장한다. 게임 서버는 Supabase 프로젝트 내 PostgreSQL 함수로 동작한다. 운동, 충돌, 작업 완료 판단은 방장 PC에서 계산하고 DB에서 결제와 기록을 확정한다. 게임 전용 로그인은 프로젝트 관리자 계정 및 Supabase Auth 사용자 목록과 별개다.

## 잔액과 가계부 확인

Supabase의 Table Editor에서 `hunny` 스키마를 선택한다. 운영자는 두 조회용 뷰를 열거나 SQL Editor에서 아래 쿼리를 실행한다. `player_a`와 `player_b`는 고정된 계정 순서다. 게임 속 따치와 뭉치는 이번 방의 역할에 따라 바뀐다.

```sql
select town, player_a, player_b, coins, transactions, saved_at_kst, room_active, fuel
from hunny.wallet_overview
order by saved_at_kst desc;

select town, entry, paid_at_kst, player, title, change, balance
from hunny.account_book
order by paid_at_kst desc, entry desc
limit 100;
```

- `wallets.coins`는 공용 잔액이고 `ledger`에는 거래를 추가할 때마다 담당 계정, 금액, 그 시점의 잔액을 남긴다. 잔액만 직접 고치면 거래 합계와 맞지 않게 된다.
- `towns.state`에는 그 집의 보유 물품, 가구와 시설, 차고, 보유 모델별 차체 색상(출고색과 추가 색 10종), 차량별 연료, 달력, 출동과 현장 기록을 넣는다. 계정 식별자와 거래 이력은 별도 테이블에 둔다. 방장 PC는 입장할 때 DB에서 이 상태를 받아 두 플레이어에게 반영한다.
- `backups`는 변경 직전 상태 12개, `daily`는 최근 저장일 기준 14일 안에 플레이한 각 날짜의 마지막 상태다. 둘 다 그 시점의 코인과 누적 거래 수를 함께 남긴다. 마을의 새 저장 때 오래된 기록을 정리한다. 동일 DB 안의 복구용 이력이며 프로젝트 전체 장애에 대비한 외부 백업은 별도로 관리한다.
- 복원 검토 시 해당 방을 닫고 마을 ID, 버전, 저장 시각, 거래 수와 잔액을 함께 대조한다. 보유 자산이 결제와 엮여 있으므로 최신 잔액에 과거 마을 데이터만 덮어쓰면 안 된다. 게임은 불러올 수 없는 저장을 발견하면 연결을 중단하고 원본을 남긴다.
- `preferences`와 `memories`는 개인용이다. 사진은 최대 2560×1440 안에 맞춘 WebP 이미지로 한 장당 2MiB, 계정당 64MiB까지 저장한다. 프레임과 날짜·시간·메모는 따로 기록한다. 호스트에게 타인의 원본이나 메모를 전달하지 않는다. 촬영 시각은 기기 현지 시각, 거래와 일별 백업은 한국 시각을 쓴다.

## 새 프로젝트 설정

1. Supabase의 SQL Editor에서 한 트랜잭션 안에 [game.sql](game.sql), [prices.sql](prices.sql), [album.sql](album.sql)을 순서대로 적용한다. 또는 아래처럼 `psql`에서 실행한다. DB 관리자 접속 정보는 로컬의 PostgreSQL 설정에만 둔다.
2. [verify.sql](verify.sql)을 실행해 권한과 거래 합계를 확인한다. 현재 정상 결과는 열 순서대로 `14, 2, 0, 0, 8, 308, 0, 0, 0`이다. 첫 두 열은 RLS가 켜진 테이블 수와 운영용 뷰 수다. 게임은 공개 스키마의 RPC 8개만 사용한다. 마지막 세 값은 가계부 잔액 불일치, 공용 지갑 불일치, 지갑 누락 건수다.
3. [net/service.gd](../net/service.gd)에 해당 프로젝트의 HTTPS 주소와 **publishable** 키만 설정한다. `hunny`는 API 노출 스키마에 추가하지 않는다. DB 비밀번호, 관리자 토큰, `service_role` 또는 비공개 키는 빌드와 저장소에 넣지 않는다. [Supabase API 키 안내](https://supabase.com/docs/guides/api/api-keys)
4. 가격이나 시작 물품을 바꿨다면 Godot으로 [tools/prices.gd](../tools/prices.gd)를 실행해 SQL을 재생성한다. 구매자에게 적용할 버전과 DB 가격표를 맞춘다. 아래 검사 명령으로 차이를 탐지한다.

```sh
psql -v ON_ERROR_STOP=1 --single-transaction -f database/game.sql -f database/prices.sql -f database/album.sql
psql -v ON_ERROR_STOP=1 -f database/verify.sql
godot --headless --path . --script res://tools/prices.gd -- --check
```

### 0.20에서 0.21로 업데이트

0.20 온라인 프로젝트는 기존 **hunny** 스키마와 마을을 유지한 채 [prices.sql](prices.sql)과 [album.sql](album.sql)을 적용한다. 신규 가구 코드는 61~110이다. 기존 가구 코드와 초기 집터 데이터 버전 20은 유지한다. 적용 후 [verify.sql](verify.sql)로 308개 가격과 원장 합계를 확인한다.

키는 개인별 `hunny.preferences.controls`에 기본값과 다른 항목만 저장한다. `ch_album`의 `index`가 로그인 계정의 설정을 반환하고 `controls` 요청은 이 열만 갱신한다. 기존 앨범 프레임, 자동 촬영과 집 액자는 그대로 둔다. 사용자는 F1에서 기본값을 복원할 수 있다.

## 개인 옷장

1.1 서버를 1.2로 업데이트할 때는 [album.sql](album.sql)만 한 트랜잭션으로 적용합니다. 기존 프로젝트에 `game.sql`과 `prices.sql`을 다시 실행할 필요가 없습니다. 기존 앨범과 키 설정을 유지합니다. 1.1 클라이언트는 응답에 추가된 두 필드를 무시합니다.

- `hunny.preferences`에 `outfit`과 `outfit_revision`을 추가합니다. 새 필드의 기본값은 기본 차림과 0입니다. 후드 색과 옷차림은 계정 소유자를 따릅니다. 마을 및 가계부에는 쓰지 않습니다.
- `ch_album`의 `index`에서 현재 모습을 받습니다. `outfit` 요청의 `p_info`는 아이템 5개, 색 5개, 캐릭터 색 1개의 번호 배열입니다. `p_version`이 현재 버전과 다르면 최신 값을 반환합니다. 새 옷으로 덮어쓰려면 다시 확인해야 합니다.
- 기본 온라인 서버에서는 옷차림과 옷장 키가 계정마다 저장됩니다. 개발용 1.1 서버처럼 옷장 필드가 없는 경우에는 해당 로그인 동안만 유지합니다. 싱글은 옷차림을 메모리에 보관하며 서버로 보내지 않습니다.
- 확인할 때는 Supabase의 Table Editor에서 `hunny` 스키마와 `preferences` 테이블을 선택합니다. 첫 착용 전에는 11개 값이 모두 0이며 저장 버전도 0입니다. 새 옷을 확정할 때만 버전이 올라갑니다. 로그인과 단순 재접속으로는 올라가지 않습니다.
- 개발용 DB에서 [개인 저장 테스트](../tests/outfit_account.sql)로 소유자 분리와 잘못된 요청 거부를 확인할 수 있습니다. 이 테스트는 모의 계정을 만들고 끝에서 롤백합니다.

## 로그인과 쓰기 순서

- `ch_account`와 `ch_session`이 가입, 로그인, 로그인 유지와 로그아웃을 처리한다. 비밀번호 검증에는 pgcrypto bcrypt 비용 11을 사용한다. 최대 길이는 UTF-8 72바이트다. 아이디와 접속 출처별로 시도 횟수를 제한한다. 계정은 기기별로 최대 6개 세션을 가지며 세션 수명은 30일이다. 원본 세션 문자열은 DB에 저장하지 않는다. 게임 비밀번호 복구용 이메일을 받지 않으며 자동 찾기 기능은 없다.
- Windows에서만 **로그인 유지**를 선택할 수 있다. `net/vault.py`는 세션을 Windows 자격 증명 관리자에서 다룬다. 게임 데이터와 비밀번호는 여기에 기록하지 않는다. 로그인 유지가 꺼져 있으면 세션 문자열은 메모리에서만 쓴다.
- `ch_offer → ch_accept → ch_open`으로 두 사용자를 확인한다. 방에는 한 번만 쓸 수 있는 확인값만 전달한다. 계정 쌍을 정렬해 어느 쪽이 방을 열든 같은 마을을 고른다. 세 번째 계정으로 기존 방에 복귀할 수 없다. 중복 쓰기를 막기 위해 방을 연 세션 한 곳에 쓰기 권한을 준다.
- `ch_open`은 마을과 최신 거래 256건을 보내고, 이전 거래는 `ch_history`로 읽는다. 방장은 29초 간격으로 쓰기 권한을 갱신한다. 마지막 갱신에서 110초가 지나면 새 방이 마을을 가져갈 수 있다. 중단된 방은 그 사이 다른 방이 열리지 않았을 때만 복귀한다.
- `ch_commit`은 DB의 마을 행을 잠그고 세션, 쓰기 권한, 저장 버전과 요청 ID를 대조한다. 지갑, 장부, 연료, 재산 및 변경 이력은 한 트랜잭션으로 처리한다. 확인을 기다리는 동안 다음 거래는 메모리에 대기하고 같은 요청에 대한 응답이 끊기면 동일한 ID로 다시 보낸다. 일반 진행 저장은 연속분만 합치고 거래 순서는 유지한다.
- 의뢰 수락과 단일 지급, 보유 물품과 유료 시설 추가, 차량 구입, 연료 증가, 잔액 부족 및 오락실 추첨을 서버에서 검사한다. 코인이나 장부를 세이브 JSON에 넣어서 직접 변경하는 요청은 거절한다. 주행 거리와 의뢰 성공 여부는 호스트가 보내므로 신뢰할 수 있는 두 사람의 협동 플레이를 전제로 한다. 금전 거래나 경쟁 서비스에 적용하려면 독립적인 서버 시뮬레이션이 필요하다.
- `ch_album`은 세션 소유자의 사진, 메모, 액자와 설정만 다룬다. 편집과 삭제는 사진 버전까지 확인한다. 원본이 담긴 민감한 요청이나 세션 전문을 로그에 남기지 않는다.

## 테스트

[검증 기록](../docs/qa-0.21.md)을 참고한다. `tools/verify.py`의 시뮬레이션과 `tests/two_pcs.py`는 실제 계정과 독립된 테스트 데이터를 쓴다. 개발 중에는 별도 프로젝트와 임시 계정을 사용한다. [1.2 운영 배포 검사](../docs/qa-1.2.md)에는 새로 만든 일회용 계정 두 개와 빈 마을을 사용하고 검사 후 정리했다.

- [tests/cloud_api.py](../tests/cloud_api.py)의 `exercise(handles,password,create)`는 빈 마을을 가진 테스트 계정 3개로 가격, 중복 지급, 권한과 복구를 검사한다.
- [tests/cloud_pair.py](../tests/cloud_pair.py)는 `CH_TEST_CREW`에 쉼표로 나눈 테스트 아이디 2개, `CH_TEST_PASSWORD`에 일회용 비밀번호를 받아 두 게임을 띄운다. `CH_TEST_PROJECT`로 소스 대신 별도 Windows 패키지를 선택할 수 있다. `--create --internet --delivery`는 소파 배송과 주유, `--create --internet --rejoin`은 세 번째 계정 거절과 기존 파트너 재참가를 검사한다. `--create --internet --parallel`은 이사와 세차를 동시에 진행하며 양쪽 현장과 미지급 상태가 복원되는지 검사한다. `--create --internet --dealer`는 두 사람이 고른 차종과 도장, 추가 도색과 결제 내역을 검사한다. `--create --internet --living`은 두 사람이 새 가구 10종씩을 구입해 배치하고, 수족관을 다시 칠하고, 그네에 함께 앉는 과정과 양쪽 도로 통행을 확인한다. 다섯 시나리오 모두 방장 교대를 확인한다. 각각 별도 계정 쌍을 준비한다.
- [tests/online_album.gd](../tests/online_album.gd)는 별도 테스트 자격 증명으로 사진 업로드, 날짜와 메모 수정, 액자, 재로그인 및 삭제를 검사한다. 테스트 전용 계정과 마을은 검사 종료 후 소유자가 대상 계정을 확인하여 정리한다.

### 옷장 재접속 검사

Windows에서 두 게임을 로컬로 실행하는 검사는 `postgres:17-alpine` 이미지가 준비된 Docker 환경을 사용합니다. 아래 경로에는 각각 압축을 푼 게임의 `Godot.exe`가 있어야 합니다. 각 검사마다 격리된 임시 DB를 만들고 종료 시 지웁니다. 두 게임은 복사본에서만 로컬 서버에 연결합니다. 직접 연결 포트를 함께 쓰므로 한 번에 한 검사만 실행하세요.

```powershell
python tests/local_store.py wardrobe --package .\Catch-hunny-1.2-Windows
python tests/upgrade_pair.py .\Catch-hunny-1.1-Windows .\Catch-hunny-1.2-Windows wardrobe
python tests/store_race.py
```

첫 검사는 새 계정 둘의 저장과 재접속, 두 번째 검사는 1.1의 키와 앨범 테마가 1.2의 옷차림과 함께 유지되는지 확인합니다. 마지막 검사는 두 창에서 동시에 저장하며 상대방도 옷을 갈아입고 단축키가 갱신되는 상황을 만듭니다.

실제 Supabase와 통신하는 검사에는 개발용 프로젝트에서 빈 테스트 계정 두 개를 준비하고 `CH_TEST_CREW`, `CH_TEST_PASSWORD`를 위와 같이 설정합니다. 처음 등록할 때만 `--create`를 붙입니다. 로그인 정보는 명령줄이나 파일에 기록하지 마세요.

```powershell
python tests/cloud_pair.py godot.exe --create --internet --wardrobe --rejoin
```

서로 다른 차림을 확정한 뒤 손님이 로그아웃하고 같은 방에 다시 들어옵니다. 두 게임을 모두 종료하고 방장을 바꿔 다시 실행한 다음 처음의 역할로 돌아옵니다. 옷, 색상, 이전 버전 저장 거부, 가계부와 지갑을 확인합니다. 기존 계정에 덮어쓰지 않도록 신규 기본 상태를 검사합니다. 1.1 구조를 따로 테스트할 때만 `--legacy-closet`을 사용합니다.
