-- Catch hunny 2.0.0, compatible base save format 20. Apply game.sql, prices.sql, album.sql in one transaction.
-- The public API consists only of the RPCs granted at the end. Keep hunny
-- outside the Data API's exposed schemas, even when RLS is enabled.
create schema if not exists hunny;
revoke all on schema hunny from public, anon, authenticated;
create extension if not exists pgcrypto with schema extensions;

create table if not exists hunny.players (
  id uuid primary key default gen_random_uuid(),
  handle text unique not null,
  verifier text not null,
  created_at timestamptz not null default now()
);
create table if not exists hunny.sessions (
  proof bytea primary key,
  player uuid not null references hunny.players on delete cascade,
  expires timestamptz not null,
  created_at timestamptz not null default clock_timestamp()
);
create index if not exists ch_sessions_owner on hunny.sessions(player);
create index if not exists ch_sessions_ttl on hunny.sessions(expires);
create table if not exists hunny.limits (
  bucket bytea primary key, until_at timestamptz not null, hits int not null
);
create table if not exists hunny.invites (
  challenge bytea primary key,
  presenter bytea not null references hunny.sessions on delete cascade,
  participant bytea references hunny.sessions on delete cascade,
  ticket bytea,
  used_by bytea,
  expires timestamptz not null
);
create index if not exists ch_invites_ttl on hunny.invites(expires);
create table if not exists hunny.prices (
  category text not null, code int not null, title text not null,
  cost int not null check(cost>=0), extra int not null default 0,
  primary key(category,code)
);
create table if not exists hunny.defaults (version int primary key, initial jsonb not null);
create table if not exists hunny.towns (
  id uuid primary key default gen_random_uuid(),
  first_player uuid not null references hunny.players on delete cascade,
  second_player uuid not null references hunny.players on delete cascade,
  unique(first_player,second_player), check(first_player<second_player),
  version int not null default 20, state jsonb not null,
  revision bigint not null default 0, modified timestamptz not null default now(),
  host uuid, host_session bytea, lease bytea, expires timestamptz,
  last_lease bytea, last_request uuid, last_result jsonb
);
alter table hunny.towns add column if not exists guest_session bytea;
alter table hunny.towns add column if not exists wall_session uuid;
create table if not exists hunny.wallets (
  town uuid primary key references hunny.towns on delete cascade,
  coins bigint not null default 0 check(coins between 0 and 2000000000),
  entries bigint not null default 0
);
create table if not exists hunny.ledger (
  town uuid not null references hunny.towns on delete cascade,
  entry bigint not null, revision bigint not null,
  actor uuid not null, title text not null, change int not null check(change<>0),
  balance bigint not null check(balance>=0),
  paid_at timestamptz not null default now(),
  primary key(town,entry)
);
create table if not exists hunny.jobs (
  town uuid not null references hunny.towns on delete cascade,
  code int not null, accepted timestamptz not null default now(),
  primary key (town,code)
);
create table if not exists hunny.backups (
  town uuid not null references hunny.towns on delete cascade,
  revision bigint not null, version int not null,
  state jsonb not null, coins bigint not null, entries bigint not null,
  created_at timestamptz not null default now(),
  primary key (town,revision)
);
create table if not exists hunny.daily (
  town uuid not null references hunny.towns on delete cascade, day date not null,
  revision bigint not null, version int not null,
  state jsonb not null, coins bigint not null, entries bigint not null,
  created_at timestamptz not null default now(), primary key (town,day)
);
do $lock$
declare tab text;
begin
  foreach tab in array array['players','sessions','limits','invites','prices','defaults',
    'towns','wallets','ledger','jobs','backups','daily'] loop
    execute format('alter table hunny.%I enable row level security',tab);
  end loop;
end $lock$;
revoke all on all tables in schema hunny from public, anon, authenticated;

-- Operator views for the dashboard. These are private, respect the caller's
-- table permissions and never include session proofs or player verifiers.
create or replace view hunny.wallet_overview with (security_invoker=true) as
  select t.id as town, p.handle as player_a, q.handle as player_b,
         w.coins, w.entries as transactions, t.revision,
         coalesce(t.expires>now(),false) as room_active,
         t.modified at time zone 'Asia/Seoul' as saved_at_kst,
         t.state->'tanks' as fuel,
         coalesce((select jsonb_object_agg(regexp_replace(r.title,' 주유$',''),
                  (array['체리','살구','해바라기','새싹','민트','하늘','라일락','딸기우유','크림','차콜'])[c.value::int])
           from jsonb_each_text(t.state->'vehicle_colors') c
           join hunny.prices r on r.category='fuel' and r.code::text=c.key),'{}'::jsonb) as vehicle_colors
  from hunny.towns t
  join hunny.players p on p.id=t.first_player
  join hunny.players q on q.id=t.second_player
  join hunny.wallets w on w.town=t.id;
create or replace view hunny.account_book with (security_invoker=true) as
  select l.town, l.entry, l.paid_at at time zone 'Asia/Seoul' as paid_at_kst,
         p.handle as player, l.title, l.change, l.balance, l.revision
  from hunny.ledger l join hunny.players p on p.id=l.actor;
revoke all on hunny.wallet_overview,hunny.account_book from public,anon,authenticated;

create or replace function hunny.hash(t text) returns bytea
language sql immutable strict set search_path='' as $$
  select extensions.digest(t,'sha256')
$$;
create or replace function hunny.random_key() returns text
language sql volatile set search_path='' as $$
  select encode(extensions.gen_random_bytes(32),'hex')
$$;
create or replace function hunny.player(token text) returns uuid
language sql stable strict set search_path='' as $$
  select player from hunny.sessions where proof=hunny.hash(token) and expires>now()
$$;
create or replace function hunny.limited(label text, maximum int, span interval) returns boolean
language plpgsql set search_path='' as $$
declare used int;
begin
  insert into hunny.limits as l values(hunny.hash(label),now()+span,1)
  on conflict(bucket) do update set
    hits=case when l.until_at<=now() then 1 else l.hits+1 end,
    until_at=case when l.until_at<=now() then excluded.until_at else l.until_at end
  returning hits into used;
  return used>maximum;
end $$;

-- A game handle is independent of email or the project's administrator.
-- Never return a password verifier, player UUID, IP or another player's proof.
create or replace function public.ch_account(p_handle text, p_password text, p_create boolean)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
  name0 text:=lower(btrim(p_handle) collate "C");
  request_headers jsonb:=coalesce(nullif(current_setting('request.headers',true),''),'{}')::jsonb;
  source0 text:=coalesce(request_headers->>'cf-connecting-ip',
                         split_part(request_headers->>'x-forwarded-for',',',1),'local');
  usr hunny.players; k text; dummy text;
begin
  if name0 is null or (name0 collate "C") !~ '^[a-z0-9_가-힣]{3,20}$'
     or p_password is null or char_length(p_password)<8 or octet_length(p_password)>72
     or btrim(p_password)='' or p_create is null then
    return '{"error":"format"}';
  end if;
  delete from hunny.limits where until_at<now();
  if hunny.limited('account:'||source0,45,interval '5 minutes')
    or hunny.limited('handle:'||name0,12,interval '5 minutes') then
    return '{"error":"rate"}';
  end if;
  delete from hunny.sessions where expires<=now();
  delete from hunny.invites where expires<=now();
  if p_create then
    if hunny.limited('signup:'||source0,12,interval '1 hour') then return '{"error":"rate"}'; end if;
    insert into hunny.players(handle,verifier)
    values(name0,extensions.crypt(p_password,extensions.gen_salt('bf',11)))
    on conflict(handle) do nothing returning * into usr;
    if not found then return '{"error":"unavailable"}'; end if;
  else
    select * into usr from hunny.players where handle=name0;
    if not found then
      dummy:=extensions.crypt(p_password,extensions.gen_salt('bf',11));
      return '{"error":"login"}';
    end if;
    if extensions.crypt(p_password,usr.verifier)<>usr.verifier then return '{"error":"login"}'; end if;
  end if;
  delete from hunny.limits where bucket=hunny.hash('handle:'||name0);
  k:=hunny.random_key();
  insert into hunny.sessions(proof,player,expires)
    values(hunny.hash(k),usr.id,now()+interval '30 days');
  delete from hunny.sessions where proof in (select proof from hunny.sessions
    where player=usr.id order by created_at desc offset 6);
  return jsonb_build_object('token',k,'handle',usr.handle);
end $$;

create or replace function public.ch_session(p_token text, p_logout boolean)
returns jsonb language plpgsql security definer set search_path='' as $$
declare owner0 uuid:=hunny.player(p_token); name0 text;
begin
  if owner0 is null then return '{"error":"session"}'; end if;
  if p_logout then
    delete from hunny.sessions where proof=hunny.hash(p_token);
    return '{"ok":true}';
  end if;
  select handle into name0 from hunny.players where id=owner0;
  return jsonb_build_object('handle',name0);
end $$;

create or replace function public.ch_offer(p_token text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare owner0 uuid:=hunny.player(p_token); k text:=hunny.random_key();
begin
  if owner0 is null then return '{"error":"session"}'; end if;
  if hunny.limited('offer:'||owner0,45,interval '1 minute') then return '{"error":"rate"}'; end if;
  delete from hunny.invites where expires<=now() or presenter=hunny.hash(p_token);
  insert into hunny.invites(challenge,presenter,expires)
    values(hunny.hash(k),hunny.hash(p_token),now()+interval '90 seconds');
  return jsonb_build_object('challenge',k,'edition',20);
end $$;

create or replace function public.ch_accept(p_token text, p_challenge text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare owner0 uuid:=hunny.player(p_token); k text:=hunny.random_key(); inv hunny.invites;
begin
  if owner0 is null then return '{"error":"session"}'; end if;
  select * into inv from hunny.invites where challenge=hunny.hash(p_challenge)
    and expires>now() and ticket is null for update;
  if not found then return '{"error":"ticket"}'; end if;
  if exists(select 1 from hunny.sessions where proof=inv.presenter and player=owner0) then
    return '{"error":"same"}';
  end if;
  update hunny.invites set participant=hunny.hash(p_token),ticket=hunny.hash(k)
    where challenge=inv.challenge;
  return jsonb_build_object('ticket',k);
end $$;

create or replace function hunny.history(tid uuid, viewer uuid, before_entry bigint)
returns jsonb language sql stable set search_path='' as $$
  select coalesce(jsonb_agg(jsonb_build_array(
    to_char(paid_at at time zone 'Asia/Seoul','YYYY-MM-DD HH24:MI:SS'),
    case when actor=viewer then 0 else 1 end,title,change,balance) order by entry desc),'[]')
  from (select * from hunny.ledger where town=tid and entry<before_entry order by entry desc limit 256) a
$$;

create or replace function public.ch_open(p_token text, p_challenge text, p_ticket text,
  p_lease text, p_existing text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare
  a uuid:=hunny.player(p_token); b uuid; inv hunny.invites; t hunny.towns; w hunny.wallets;
  lock0 bytea:=hunny.hash(p_lease); start0 jsonb;
begin
  if a is null then return '{"error":"session"}'; end if;
  -- This version tag is a compatibility check, never a credential. Older
  -- pairs ignore the offer's edition. Stop them before taking a lock,
  -- inserting a blank town, or reusing a lease for an unreadable save.
  if left(p_ticket,3) is distinct from '20:' then return '{"error":"version"}'; end if;
  if p_lease is null or p_lease!~'^[a-f0-9]{64}$' or p_existing is null then return '{"error":"ticket"}'; end if;
  select * into inv from hunny.invites where challenge=hunny.hash(p_challenge)
    and ticket=hunny.hash(substr(p_ticket,4)) and presenter=hunny.hash(p_token) and expires>now() for update;
  if not found or (inv.used_by is not null and inv.used_by<>lock0) then return '{"error":"ticket"}'; end if;
  select player into b from hunny.sessions where proof=inv.participant and expires>now();
  if b is null or b=a then return '{"error":"ticket"}'; end if;
  if p_existing='' then
    select initial into strict start0 from hunny.defaults where version=20;
    insert into hunny.towns(first_player,second_player,state)
      values(least(a,b),greatest(a,b),start0) on conflict(first_player,second_player) do nothing;
  end if;
  select * into t from hunny.towns where first_player=least(a,b) and second_player=greatest(a,b) for update;
  if not found or (p_existing<>'' and p_existing<>t.id::text) then return '{"error":"different"}'; end if;
  if t.version<>20 then return '{"error":"version"}'; end if;
  if t.lease is distinct from lock0 or t.host_session is distinct from inv.presenter then
    if p_existing<>'' then return '{"error":"stale"}'; end if;
    if inv.used_by is not null then return '{"error":"ticket"}'; end if;
    if t.expires>now() and exists(select 1 from hunny.sessions where proof=t.host_session and expires>now()) then
      return '{"error":"busy"}';
    end if;
  end if;
  update hunny.invites set used_by=lock0 where challenge=inv.challenge;
  update hunny.towns set lease=lock0,host=a,host_session=inv.presenter,guest_session=inv.participant,
    wall_session=case when lease=lock0 and guest_session=inv.participant and wall_session is not null
                       then wall_session else gen_random_uuid() end,
    expires=now()+interval '110 seconds' where id=t.id;
  insert into hunny.wallets(town) values(t.id) on conflict(town) do nothing;
  select * into w from hunny.wallets where town=t.id;
  if p_existing<>'' then return jsonb_build_object('town',t.id,'resumed',true); end if;
  return jsonb_build_object('town',t.id,'edition',20,'revision',t.revision,'state',t.state,
    'cash',w.coins,'count',w.entries,'rows',hunny.history(t.id,a,w.entries+1));
end $$;

create or replace function public.ch_history(p_token text,p_town uuid,p_before bigint)
returns jsonb language plpgsql security definer set search_path='' as $$
declare a uuid:=hunny.player(p_token);
begin
  if a is null or not exists(select 1 from hunny.towns where id=p_town and a in(first_player,second_player)) then
    return '{"error":"session"}';
  end if;
  return jsonb_build_object('rows',hunny.history(p_town,a,p_before));
end $$;

-- Private helpers run only from the owner-privileged transaction below.
create or replace function hunny.charge(tid uuid,r bigint,who uuid,memo text,delta int)
returns bigint language plpgsql set search_path='' as $$
declare w hunny.wallets;
begin
  update hunny.wallets set coins=coins+delta,entries=entries+1
    where town=tid and coins+delta>=0 returning * into w;
  if not found then raise exception using errcode='CH001',message='funds'; end if;
  insert into hunny.ledger(town,entry,revision,actor,title,change,balance)
    values(tid,w.entries,r,who,memo,delta,w.coins);
  return w.coins;
end $$;
create or replace function hunny.dice(sides int) returns int language plpgsql set search_path='' as $$
declare n int;
begin
  loop
    n:=get_byte(extensions.gen_random_bytes(1),0);
    if n<256-(256%sides) then return n%sides; end if;
  end loop;
end $$;
create or replace function hunny.fair(mode0 int,choice int)
returns jsonb language plpgsql set search_path='' as $$
declare lane int:=choice; links int[]:='{}'; won boolean; j int; k int;
begin
  if choice is null or choice<0 or choice>(case when mode0=0 then 3 else 1 end) then
    raise exception using errcode='CH001',message='invalid';
  end if;
  case mode0
    when 0 then
      for i in 1..3 loop
        k:=hunny.dice(3); links:=links||array[k,k];
      end loop;
      for i in 1..3 loop
        k:=hunny.dice(i+1);
        for a in reverse (i-1)..k loop links:=array_append(links,a); end loop;
      end loop;
      foreach j in array links loop
        if lane=j then lane:=lane+1; elsif lane=j+1 then lane:=lane-1; end if;
      end loop;
      won:=lane in (0,2);
    when 1 then
      links:=array[hunny.dice(12)]; won:=links[1]%2=choice;
    when 2 then
      links:=array[1+hunny.dice(6),1+hunny.dice(6)]; won:=(links[1]+links[2])%2=choice;
    else raise exception using errcode='CH001',message='invalid';
  end case;
  return jsonb_build_object('roll',links,'won',won);
end $$;

-- Only owned road vehicles can have a custom finish. Zero means factory paint
-- and is represented by the absence of the corresponding key in the save.
create or replace function hunny.valid_colors(owned int, colors jsonb)
returns boolean language plpgsql immutable set search_path='' as $$
declare pair record;
begin
  if owned is null or jsonb_typeof(colors) is distinct from 'object'
    or octet_length(colors::text)>320 then return false; end if;
  for pair in select * from jsonb_each(colors) loop
    if pair.key !~ '^([0-9]|1[0-9]|2[0-4])$' or pair.key='12'
       or jsonb_typeof(pair.value)<>'number' or pair.value::text !~ '^([1-9]|10)$'
       then return false; end if;
    if (owned & (1<<pair.key::int))=0 then return false; end if;
  end loop;
  return true;
end $$;

-- No town document can re-open an awarded window or backdate its tally.
-- 'help' is an ordinary ledger transaction, not a client-supplied amount.
-- The field guide only accumulates discoveries. Building rows share an
-- edge even if the wall is reached through its neighbouring grid square.
create or replace function hunny.leisure(prev jsonb, doc jsonb)
returns boolean language plpgsql immutable set search_path='' as $$
declare col text; new0 int; old0 int; b jsonb; a jsonb; k int; x int; z int;
  rot int; grade int; tag int; piece int; seen_keys int[]:='{}';
begin
  foreach col in array array['fish','dishes','datebook','travel'] loop
    old0:=coalesce((prev->col)::int,0);
    new0:=coalesce((doc->col)::int,0);
    if new0 not between 0 and (case col when 'fish' then 4095 when 'dishes' then 63 when 'travel' then 2097151 else 1048575 end)
        or new0 & old0 <> old0 or coalesce(doc->col,'0')::text !~ '^[0-9]+$' then return false; end if;
  end loop;
  if doc?'camp' then
    if jsonb_typeof(doc->'camp')<>'array' or jsonb_array_length(doc->'camp')<>2 then return false; end if;
    for a in select value from jsonb_array_elements(doc->'camp') loop
      if a='[]' then continue; end if;
      if jsonb_typeof(a)<>'array' or jsonb_array_length(a)<>2
         or a::text !~ '^\[-?[0-9]+, -?[0-9]+\]$'
         or abs((a->0)::int)>=2900 or abs((a->1)::int)>=2400 then return false; end if;
    end loop;
  end if;
  if not doc?'house' then return not coalesce(prev?'house',false); end if;
  b:=doc->'house';
  if b=prev->'house' then return true; end if;
  if jsonb_typeof(b)<>'object' or not b?&array['r','v'] or b-array['r','v']::text[]<>'{}'
    or jsonb_typeof(b->'r')<>'array' or jsonb_array_length(b->'r')>384
    or (b->'v')::text !~ '^[0-9]{1,7}$'
    or (b->'v')::int<=coalesce((prev#>'{house,v}')::int,0) then return false; end if;
  for a in select value from jsonb_array_elements(b->'r') loop
    if a::text !~ '^\[-?[0-1], [0-7], [0-7], ([0-9]|1[0-6]), [0-3], [0-7]\]$' then return false; end if;
    grade:=(a->0)::int; x:=(a->1)::int; z:=(a->2)::int;
    k:=(a->3)::int; rot:=(a->4)::int;
    if k=7 and (grade=1 or (rot=0 and z<2) or (rot=2 and z>5) or
               (rot=1 and x<2) or (rot=3 and x>5)) then return false; end if;
    if k=8 and grade<>0 then return false; end if;
    tag:=case when k in (0,1,2,8) then 0 when k=14 then 15 when k between 3 and 6 then 5+rot%2 else 10 end;
    if k between 3 and 6 then
      if rot=3 then x:=x+1; end if;
      if rot=2 then z:=z+1; end if;
    end if;
    piece:=(((grade+1)*10+z)*10+x)*20+tag;
    if piece=any(seen_keys) then return false; end if;
    seen_keys:=array_append(seen_keys,piece);
  end loop;
  return true;
exception when data_exception then return false;
end $$;

create or replace function hunny.pet_family(old0 jsonb, doc jsonb)
returns boolean language plpgsql immutable set search_path='' as $$
declare i int; row0 jsonb; prev jsonb; n int;
begin
  if doc is null then return old0 is null; end if;
  if doc=old0 then return true; end if;
  if jsonb_typeof(doc)<>'object' or not doc?&array['r','v'] or doc-array['r','v']::text[]<>'{}'
      or (doc->'v')::text !~ '^[1-9][0-9]{0,6}$'
      or (doc->'v')::int<=coalesce((old0->'v')::int,0)
      or jsonb_typeof(doc->'r')<>'array' or jsonb_array_length(doc->'r')<>5 then return false; end if;
  for i in 0..4 loop
    row0:=doc->'r'->i;
    prev:=old0->'r'->i;
    if row0='[]' and coalesce(prev,'[]')='[]' then continue; end if;
    if jsonb_typeof(row0)<>'array' or jsonb_array_length(row0)<>4
        or (row0->0)::text !~ '^([0-9]|1[0-6])$'
        or jsonb_typeof(row0->1)<>'string' or (row0->>1)<>btrim(row0->>1)
        or (row0->>1) collate "C" !~ '^[가-힣A-Za-z0-9 ]{1,10}$'
        or (row0->2)::text !~ '^[0-7]$' or (row0->3)::text !~ '^[0-3]$'
        or (prev->0 is not null and prev->0<>row0->0) then return false; end if;
    n:=(row0->0)::int;
    if (case when n<15 then n%3 else n-12 end)<>i then return false; end if;
  end loop;
  return true;
exception when data_exception then return false;
end $$;

-- Market lots use independently recomputed prices and damage. The state
-- is compared with the entire expected result of exactly one operation.
create or replace function hunny.used_motor(prev jsonb, doc jsonb, cmd text, k int)
returns jsonb language plpgsql stable set search_path='' as $$
declare expected jsonb:=coalesce(prev,'{"v":0,"n":0,"w":[],"s":[0,0,0,0,0,0,0,0],"sold":0}'::jsonb);
  n int:=(expected->'n')::int; v int:=(expected->'v')::int; car jsonb:=expected->'w'; spares jsonb:=expected->'s';
  val int:=0; note0 text:=''; faults int; i int; lot int; sample int; model int; rec hunny.prices; subtitle text;
begin
  if k is null or v>=9999999 or n>999999 or doc is null then return null; end if;
  if cmd in ('buy','skip') then
    if car<>'[]' then return null; end if;
    if cmd='buy' then
      if k<n*3 or k>=n*3+3 then return null; end if;
      lot:=k;
    end if;
    expected:=jsonb_set(expected,'{n}',to_jsonb(n+1));
  else
    if car='[]' then return null; end if;
    lot:=(car->0)::int;
    faults:=(car->2)::int;
  end if;
  if lot is not null then
    model:=(array[0,6,16,2,14,13,17,19,18,24])[(lot*7+lot/30)%10+1];
    select * into rec from hunny.prices where category='vehicle' and code=model;
    if not found then return null; end if;
    subtitle:=split_part(rec.title,' · ',2);
  end if;
  case cmd
    when 'buy' then
      sample:=k%7919;
      faults:=(array[85,170,151,46,201,53,231,121,156,232,38,217,117,57,176,142,99,125,149,193,143,60,181,108,247,226,141,27,67])[(sample*sample*13+sample*7+sample/19)%29+1];
      val:=-(rec.cost*31/100+10*(1+(k*7+k/5)%4));
      car:=jsonb_build_array(k,-val,faults,0);
      note0:='경매 낙찰 · '||subtitle;
    when 'peek' then
      if car->3<>'0' then return null; end if;
      car:=jsonb_set(car,'{3}','1');
    when 'fix' then
      if k<0 or k>7 or car->3<>'1' or faults & (1<<k)=0 then return null; end if;
      car:=jsonb_set(car,'{2}',to_jsonb(faults & ~(1<<k)));
      if (spares->k)::int>0 then
        spares:=jsonb_set(spares,array[k::text],to_jsonb((spares->k)::int-1));
      else
        val:=-(array[41,19,23,16,27,12,36,26])[k+1];
        note0:='중고차 정비 · '||(array['엔진','타이어','배터리','차체','앞유리','녹','문','침수'])[k+1];
      end if;
    when 'strip' then
      for i in 0..7 loop
        if faults & (1<<i)=0 then
          spares:=jsonb_set(spares,array[i::text],to_jsonb(least(5,(spares->i)::int+1)));
        end if;
      end loop;
      car:='[]';
    when 'sell' then
      val:=case when faults=0 then rec.cost*69/100 else (car->1)::int*2/5 end;
      note0:='중고차 판매 · '||subtitle;
      car:='[]';
      expected:=jsonb_set(expected,'{sold}',to_jsonb((expected->'sold')::int+1));
    when 'keep' then
      if faults<>0 or k<>model then return null; end if;
      car:='[]';
    when 'skip' then null;
    else return null;
  end case;
  expected:=expected||jsonb_build_object('w',car,'v',v+1,'s',spares);
  if doc is distinct from expected then return null; end if;
  return jsonb_build_array(val,note0);
exception when data_exception then return null;
end $$;

create or replace function hunny.motor_trim(doc jsonb, ids int)
returns boolean language plpgsql immutable set search_path='' as $$
declare rec record; m int; j int; k int;
begin
  if doc is null then return true; end if;
  if jsonb_typeof(doc)<>'object' then return false; end if;
  for rec in select key,value from jsonb_each(doc) loop
    if rec.key !~ '^([0-9]|1[0-9]|2[0-4])$' then return false; end if;
    m:=rec.key::int;
    if m=12 or ids & (1<<m)=0 or jsonb_typeof(rec.value)<>'array' or jsonb_array_length(rec.value)<>12 then return false; end if;
    for j in 0..10 loop
      if (rec.value->j)::text !~ '^[0-3]$' then return false; end if;
      k:=(rec.value->j)::int;
      if k=0 then continue; end if;
      if (k=3 and j not in (0,1,4,8)) or (j=10 and m<>8) or (j=9 and m not in (1,2,8,16))
        or (j=0 and m in (4,21,9,10)) or (j in (1,2,3,4) and m in (9,10))
        or (j in (5,6,7) and m not in (0,1,2,6,7,8,13,14,16,17,18,19,22,23,24)) then return false; end if;
    end loop;
    if jsonb_typeof(rec.value->11)<>'string' or (rec.value->>11)<>btrim(rec.value->>11)
      or (rec.value->>11) collate "C" !~ '^[가-힣A-Za-z0-9 ]{0,7}$' then return false; end if;
  end loop;
  return true;
exception when data_exception then return false;
end $$;

-- Non-financial, bounded counters. Existing photos, ledger rows and user
-- identities do not go in the town diary. A recorded first date never moves.
create or replace function hunny.diary(prev jsonb, doc jsonb, elapsed numeric)
returns boolean language plpgsql immutable set search_path='' as $$
declare k text; i int; val bigint; was bigint; limit0 int; oldbits int; newbits int;
  dates int[]:='{1,7,30,50,100,365}'; today int;
begin
  if doc is null then return prev is null; end if;
  if prev=doc then return true; end if;
  if jsonb_typeof(doc)<>'object' or not doc?&array['m','n','g','f']
    or doc-array['m','n','g','f']::text[]<>'{}'
    or (doc->'g')::text !~ '^[0-9]{1,2}$' then return false; end if;
  today:=least(floor(elapsed/2400)+1,3650000);
  oldbits:=coalesce((prev->'g')::int,0);
  newbits:=(doc->'g')::int;
  if newbits>63 or newbits & oldbits<>oldbits then return false; end if;
  for i in 1..6 loop
    if newbits & (1<<(i-1))<>0 and today<dates[i] then return false; end if;
  end loop;
  foreach k in array array['m','n','f'] loop
    limit0:=case k when 'm' then 25 when 'n' then 6 else 10 end;
    if jsonb_typeof(doc->k)<>'array' or jsonb_array_length(doc->k)<>limit0 then return false; end if;
    for i in 0..limit0-1 loop
      if (doc->k->i)::text !~ '^[0-9]{1,10}$' then return false; end if;
      val:=(doc->k->i)::bigint;
      was:=coalesce((prev->k->i)::bigint,0);
      if val>2147483647 then return false; end if;
      if k='f' then
        if val>today or (was<>0 and was<>val) then return false; end if;
      elsif k='n' and i>=4 then
        if (i=4 and val>=25) or (i=5 and val>today) then return false; end if;
        if (doc->'n'->3)::int=coalesce((prev->'n'->3)::int,0) and val<>was then return false; end if;
      elsif val<was then return false;
      end if;
    end loop;
  end loop;
  return ((doc->'n'->3)::int=0)=((doc->'n'->5)::int=0);
exception when data_exception then return false;
end $$;

-- A home on the island has its own furnishings. Its flags never spend
-- coins, move possessions between lots or create a second salary.
create or replace function hunny.island(prev jsonb, doc jsonb)
returns boolean language plpgsql immutable set search_path='' as $$
declare marks int; before_marks int; revision int; old_revision int;
  part jsonb; z jsonb; cells bigint:=0; spot int; one bigint; j int;
begin
  if doc is null then return prev is null; end if;
  if jsonb_typeof(doc)<>'object' or not (doc ?& array['v','flags','skin','r'])
    or doc-array['v','flags','skin','r']::text[]<>'{}'
    or (doc->'v')::text !~ '^[0-9]{1,7}$'
    or (doc->'flags')::text !~ '^[0-9]{1,4}$'
    or jsonb_typeof(doc->'skin')<>'array' or jsonb_array_length(doc->'skin')<>5
    or jsonb_typeof(doc->'r')<>'array' or jsonb_array_length(doc->'r')>36
    then return false; end if;
  marks:=(doc->'flags')::int;
  before_marks:=coalesce((prev->'flags')::int,0);
  revision:=(doc->'v')::int;
  old_revision:=coalesce((prev->'v')::int,0);
  if marks>4095 or (marks & before_marks)<>before_marks
    or ((marks & 16)<>0 and (marks & 4032)<>4032) or revision<old_revision then return false; end if;
  if (marks & 32)=0 then
    return revision=0 and doc->'skin'='[2,0,6,4,1]'::jsonb and doc->'r'='[]'::jsonb;
  end if;
  if revision=0 or ((doc-array['v','flags']::text[]) is distinct from (prev-array['v','flags']::text[])
    and revision<=old_revision) then return false; end if;
  for z in select * from jsonb_array_elements(doc->'skin') loop
    if z::text !~ '^[0-6]$' then return false; end if;
  end loop;
  for part in select * from jsonb_array_elements(doc->'r') loop
    if jsonb_typeof(part)<>'array' or jsonb_array_length(part)<>4 then return false; end if;
    for j in 0..3 loop
      if (part->j)::text !~ '^[0-9]{1,2}$' or (part->j)::int>(array[35,35,3,6])[j+1] then return false; end if;
    end loop;
    spot:=(part->0)::int;
    one:=1::bigint<<spot;
    if (cells & one)<>0 then return false; end if;
    cells:=cells|one;
  end loop;
  return true;
exception when data_exception then return false;
end $$;

create or replace function hunny.town_life(before0 jsonb, after0 jsonb, op text, k int)
returns boolean language plpgsql set search_path='' as $$
declare z jsonb:='[0,0,0,0,0,0,0,0,0,0]'; expected jsonb; last0 int;
begin
  if after0 is null then return before0 is null and op<>'help'; end if;
  if jsonb_typeof(after0)<>'object' or octet_length(after0::text)>85000
    or coalesce(after0->'rev','0')::text !~ '^[0-9]{1,10}$'
    or coalesce((after0->'rev')::int,0)<coalesce((before0->'rev')::int,0)
    or coalesce(after0->'seen','0')::text !~ '^[0-7]$'
    or coalesce((after0->'seen')::int,0)&coalesce((before0->'seen')::int,0)<>coalesce((before0->'seen')::int,0)
    then return false; end if;
  if not hunny.island(before0->'isle',after0->'isle') then return false; end if;
  if not hunny.leisure(before0,after0) then return false; end if;
  if not hunny.pet_family(before0->'pets',after0->'pets') then return false; end if;
  expected:=coalesce(before0->'aids',z);
  last0:=coalesce((before0->'last')::int,-1);
  if op='help' then
    if k is null or k not between 0 and 9 or (after0->'last') is null
      or (after0->'last')::text !~ '^[0-9]{1,8}$' or (after0->'last')::int<=last0
      or (after0->'last')::int%10<>k then return false; end if;
    expected:=jsonb_set(expected,array[k::text],to_jsonb((expected->k)::int+1),false);
  elsif coalesce(after0->'last','-1')<>to_jsonb(last0) then return false;
  end if;
  return coalesce(after0->'aids',z)=expected;
exception when data_exception then return false;
end $$;

-- Repositioning and repainting are free. Permanent inventory can only grow
-- by the item in the same transaction (plus the starter facilities).
create or replace function hunny.inventory(old0 jsonb, next0 jsonb, op text, k int)
returns boolean language plpgsql set search_path='' as $$
declare oldkeys int; newkeys int; wings int; section0 text; a jsonb; b jsonb;
  n int; m int; item0 int; free0 int; expected jsonb;
begin
  if next0 is null or jsonb_typeof(next0)<>'object' or octet_length(next0::text)>1800000
    or next0-array['owned','plot','village','garage','vehicle_colors','village_seconds','tanks','outbound','visit','shifts','side','crew','life']::text[]<>'{}'
    or not (next0 ?& array['owned','plot','village','garage','village_seconds','tanks'])
    or jsonb_typeof(next0->'tanks')<>'object' or jsonb_typeof(next0->'village_seconds')<>'number'
    or jsonb_typeof(next0->'garage')<>'array' or jsonb_array_length(next0->'garage')<>3
    or jsonb_typeof(next0->'owned')<>'array' then return false; end if;
  if not hunny.town_life(old0->'life',next0->'life',op,k) then return false; end if;
  if not hunny.diary(old0#>'{life,diary}',next0#>'{life,diary}',(next0->'village_seconds')::numeric) then return false; end if;
  expected:=old0->'owned';
  if op='item' then
    if expected @> jsonb_build_array(k) then return false; end if;
    expected:=expected||jsonb_build_array(k);
  end if;
  if (next0->'owned') is distinct from expected then return false; end if;
  oldkeys:=(old0#>'{garage,0}')::int;
  newkeys:=(next0#>'{garage,0}')::int;
  if op in ('vehicle','register') then
    if k is null or k not between 0 and 24 or k=12 then return false; end if;
    if oldkeys & (1<<k)<>0 then return false; end if;
    oldkeys:=oldkeys|(1<<k);
  end if;
  if newkeys is distinct from oldkeys or (next0#>'{garage,0}') is distinct from to_jsonb(oldkeys) then return false; end if;
  if not hunny.motor_trim(next0#>'{life,trims}',newkeys) then return false; end if;
  if coalesce(next0#>'{life,tune_v}','0')::text !~ '^[0-9]{1,7}$'
    or coalesce((next0#>'{life,tune_v}')::int,0)<coalesce((old0#>'{life,tune_v}')::int,0)
    or ((old0#>'{life,trims}') is distinct from (next0#>'{life,trims}')
         and coalesce((next0#>'{life,tune_v}')::int,0)<=coalesce((old0#>'{life,tune_v}')::int,0)) then return false; end if;
  if not hunny.valid_colors(newkeys,coalesce(next0->'vehicle_colors','{}')) then return false; end if;
  for i in 1..2 loop
    item0:=(next0->'garage'->i)::int;
    if item0 is null or item0 not between 0 and 24 or (newkeys & (1<<item0))=0
      or (next0->'garage'->i) is distinct from to_jsonb(item0) then return false; end if;
  end loop;
  wings:=(old0#>'{plot,wings}')::int;
  if op='wing' then
    if (wings & k)<>0 then return false; end if;
    wings:=wings|k;
  end if;
  if next0#>'{plot,wings}' is distinct from to_jsonb(wings) then return false; end if;
  foreach section0 in array array['plot','village'] loop
    a:=old0->section0->'rows'; b:=next0->section0->'rows';
    if jsonb_typeof(b) is distinct from 'array' then return false; end if;
    n:=jsonb_array_length(a); m:=jsonb_array_length(b);
    if m<n or m>n+1 or m>(case when section0='plot' then 288 else 1536 end) then return false; end if;
    if a is distinct from b then
      if exists(select 1 from jsonb_array_elements(a) with ordinality x(v,i)
        where v->0 is distinct from b->(i::int-1)->0 or v->1 is distinct from b->(i::int-1)->1)
        then return false; end if;
    end if;
    if section0='plot' then
      if op='piece' then
        if m<>n+1 or b->n->1 is distinct from to_jsonb(k) then return false; end if;
      elsif m<>n then return false; end if;
    elsif m>n then
      item0:=(b->n->1)::int;
      select extra into free0 from hunny.prices where category='town' and code=item0;
      if not found then return false; end if;
      if (select count(*) from jsonb_array_elements(a) v where v->1=to_jsonb(item0))<free0 then
        if op='town' then return false; end if;
      elsif op<>'town' or item0 is distinct from k then return false; end if;
    elsif op='town' then return false; end if;
  end loop;
  return true;
end $$;

-- World physics supplies fuel consumption and road distance. Validate the
-- resulting tank and debit together, even across a retried write.
create or replace function hunny.tanks(prev jsonb, cur jsonb, ev jsonb)
returns boolean language plpgsql set search_path='' as $$
declare
  op text:=coalesce(ev->>'kind','save'); key0 text:=ev->>'tank'; rec record;
  before0 numeric; after0 numeric; distance0 numeric; units0 numeric; goal0 numeric;
begin
  if op in ('fuel','rescue') then
    if key0 is null or not cur ? key0 or jsonb_typeof(ev->'start') is distinct from 'number' then return false; end if;
    before0:=(ev->'start')::numeric;
    after0:=(cur->key0)::numeric;
    if before0 not between 0 and 100 or after0<=before0 then return false; end if;
    if op='fuel' then
      if jsonb_typeof(ev->'units') is distinct from 'number' then return false; end if;
      units0:=(ev->'units')::numeric;
      if units0 not between 1 and 100 or trunc(units0)<>units0 or units0>ceil(100-before0)
        or abs(after0-least(100,before0+units0))>0.00001 then return false; end if;
    else
      if before0>0.500001 or jsonb_typeof(ev->'metres') is distinct from 'number' then return false; end if;
      distance0:=(ev->'metres')::numeric;
      if distance0 not between 0 and 2500 then return false; end if;
      goal0:=(distance0*1.07+18)*0.01;
      if after0<goal0-0.00001 or after0>goal0+0.10001
        or abs(round(after0,1)-after0)>0.00001 then return false; end if;
    end if;
  end if;
  if (select count(*) from jsonb_object_keys(cur))>512 or exists(
    select 1 from jsonb_object_keys(prev) a(tag) where not cur ? tag) then return false; end if;
  for rec in select * from jsonb_each(cur) loop
    if rec.key !~ '^(road|local|hire)--?[0-9]{1,3}--?[0-9]{1,3}(-[0-9]{1,3})?$'
      or jsonb_typeof(rec.value)<>'number' or (rec.value)::numeric not between 0 and 100 then return false; end if;
    -- A restored vehicle's network representation rounds up to tenths.
    if rec.key not like 'local-%' and prev ? rec.key and
      (case when op in ('fuel','rescue') and rec.key=key0 then before0 else (rec.value)::numeric end)
        >ceil((prev->rec.key)::numeric*10)/10+0.00001 then return false; end if;
  end loop;
  return true;
end $$;

create or replace function public.ch_commit(p_token text,p_town uuid,p_lease text,p_revision bigint,
  p_request uuid,p_state jsonb,p_event jsonb,p_close boolean)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
  a uuid:=hunny.player(p_token); who uuid; t hunny.towns; w hunny.wallets;
  lock0 bytea:=hunny.hash(p_lease); r bigint; receipt jsonb; rate hunny.prices;
  op text:=coalesce(p_event->>'kind','save'); k int:=(p_event->'id')::int;
  by0 int:=coalesce((p_event->'by')::int,0); sec int; pct int; bonus int; amount int;
  deal jsonb; memo text; extra0 jsonb:='{}'; start0 timestamptz; n bigint; today date:=(now() at time zone 'Asia/Seoul')::date;
begin
  if a is null then return '{"error":"session"}'; end if;
  if p_request is null or p_close is null or lock0 is null or p_revision is null or by0 not in (0,1)
    or p_event is null or jsonb_typeof(p_event)<>'object' or octet_length(p_event::text)>768
    then return '{"error":"invalid"}'; end if;
  select * into t from hunny.towns where id=p_town and a in(first_player,second_player) for update;
  if not found then return '{"error":"stale"}'; end if;
  if t.last_request=p_request and t.last_lease=lock0 and t.revision=p_revision+1 then return t.last_result; end if;
  -- After an outage, the same lease may resume only if no one else opened the town.
  if t.host_session is distinct from hunny.hash(p_token) or t.lease is distinct from lock0
    or t.host is distinct from a or t.revision<>p_revision then return '{"error":"stale"}'; end if;
  if op='release' and p_close then
    update hunny.towns set expires=null,host_session=null,guest_session=null,wall_session=null,host=null,lease=null where id=t.id;
    return '{"ok":true}';
  end if;
  if op='ping' and not p_close then
    update hunny.towns set expires=now()+interval '110 seconds' where id=t.id;
    return jsonb_build_object('revision',t.revision);
  end if;
  if op not in ('save','begin','job','fair','item','piece','wing','town','vehicle','fuel','rescue','help','motor','register') then return '{"error":"invalid"}'; end if;
  if op not in ('save','help','motor','register') then
    select * into rate from hunny.prices where category=(case when op='begin' then 'job' when op='rescue' then 'fuel' else op end) and code=k;
    if not found then return '{"error":"price"}'; end if;
  end if;
  if op in ('motor','register') then
    if (op='register') is distinct from (p_event->>'cmd'='keep') then return '{"error":"market"}'; end if;
    deal:=hunny.used_motor(t.state#>'{life,market}',p_state#>'{life,market}',p_event->>'cmd',k);
    if deal is null then return '{"error":"market"}'; end if;
  elsif (t.state#>'{life,market}') is distinct from (p_state#>'{life,market}') then return '{"error":"market"}';
  end if;
  if not hunny.inventory(t.state,p_state,op,k) then return '{"error":"inventory"}'; end if;
  -- The first cottage is unlocked by an existing, authoritative salary.
  -- This is checked once, not on every subsequent save of the same town.
  if coalesce((t.state#>>'{life,isle,flags}')::int,0)&32=0 and coalesce((p_state#>>'{life,isle,flags}')::int,0)&32<>0
    and not exists(select 1 from hunny.ledger l join hunny.prices p on p.category='job' and p.code=64
      where l.town=t.id and l.change>0 and (l.title=p.title or l.title like p.title||' · 빠른 완료 +%'))
    then return '{"error":"cottage"}'; end if;
  if not hunny.tanks(t.state->'tanks',p_state->'tanks',p_event) then return '{"error":"fuel"}'; end if;
  select * into strict w from hunny.wallets where town=t.id for update;
  r:=t.revision+1; n:=w.entries;
  who:=case when by0=0 then a when a=t.first_player then t.second_player else t.first_player end;
  if op='begin' then
    insert into hunny.jobs (town,code) values(t.id,k) on conflict(town,code) do nothing;
  elsif op='job' then
    sec:=(p_event->'seconds')::int;
    if sec is null or sec< -1 then return '{"error":"invalid"}'; end if;
    select accepted into start0 from hunny.jobs where town=t.id and code=k;
    if not found then return '{"error":"job"}'; end if;
    -- Physics runs on the host. Never accept a quoted reward or a client balance.
    pct:=case when sec<0 then 0 when sec<=rate.extra then 25 when sec*2<=rate.extra*3 then 15
      when sec<=rate.extra*2 then 5 else 0 end;
    bonus:=round(rate.cost*pct/100.0)::int;
    memo:=rate.title||case when bonus>0 then ' · 빠른 완료 +'||bonus else '' end;
    perform hunny.charge(t.id,r,who,memo,rate.cost+bonus);
    delete from hunny.jobs where town=t.id and code=k;
  elsif op='fair' then
    amount:=(p_event->'stake')::int;
    if amount is null or amount not in (10,25,50,100) then return '{"error":"stake"}'; end if;
    perform hunny.charge(t.id,r,who,rate.title||' 참가',-amount);
    extra0:=hunny.fair(k,(p_event->'choice')::int);
    if (extra0->>'won')::boolean then perform hunny.charge(t.id,r,who,rate.title||' 당첨',amount*2); end if;
  elsif op='help' then
    -- A held object can extend a window by at most 110 seconds.
    sec:=(p_state#>'{life,last}')::int;
    if (p_event->'slot') is distinct from to_jsonb(sec)
      or (p_state->'village_seconds')::numeric-31-sec::bigint*320 not between 0 and 431
      or (p_state->'village_seconds')::numeric<coalesce((t.state->'village_seconds')::numeric,0)
      then return '{"error":"window"}'; end if;
    memo:=(array['비바람에 쓰러진 나무','진창에 빠진 여행객','길에 쏟아진 택배','산책줄을 놓친 강아지',
      '멈춘 마을버스','떠내려가는 나룻배','살구 언덕 정전','와르르 수박 수레','장터의 거센 바람','순환로 접촉 사고'])[k+1];
    perform hunny.charge(t.id,r,who,'이웃 돕기 · '||memo,90+10*k);
  elsif op in ('motor','register') then
    if (deal->0)::int<>0 then perform hunny.charge(t.id,r,who,deal->>1,(deal->0)::int); end if;
  elsif op='fuel' then
    amount:=(p_event->'units')::int;
    if amount is null or amount not between 1 and 100 then return '{"error":"fuel"}'; end if;
    perform hunny.charge(t.id,r,who,rate.title||' · '||amount||'칸',-amount*rate.cost);
  elsif op not in ('save','rescue') then
    perform hunny.charge(t.id,r,who,rate.title,-rate.cost);
  end if;
  if p_state is distinct from t.state or w.entries<>(select entries from hunny.wallets where town=t.id) then
    insert into hunny.backups(town,revision,version,state,coins,entries)
      values(t.id,t.revision,t.version,t.state,w.coins,w.entries);
    delete from hunny.backups where town=t.id and revision<(
      select revision from hunny.backups where town=t.id order by revision desc offset 11 limit 1);
  end if;
  select * into w from hunny.wallets where town=t.id;
  insert into hunny.daily(town,day,revision,version,state,coins,entries)
    values(t.id,today,r,t.version,p_state,w.coins,w.entries)
    on conflict(town,day) do update set revision=excluded.revision,state=excluded.state,coins=excluded.coins,
      entries=excluded.entries,version=excluded.version,created_at=now();
  delete from hunny.daily where town=t.id and day<today-13;
  receipt:=jsonb_build_object('revision',r,'cash',w.coins,'count',w.entries,'rows',
    (select coalesce(jsonb_agg(jsonb_build_array(to_char(paid_at at time zone 'Asia/Seoul','YYYY-MM-DD HH24:MI:SS'),
      case when actor=a then 0 else 1 end,title,change,balance) order by entry desc),'[]')
     from hunny.ledger where town=t.id and entry>n))||extra0;
  update hunny.towns set revision=r,state=p_state,modified=now(),last_request=p_request,
    last_lease=lock0,last_result=receipt,lease=case when not p_close then lock0 end,
    host_session=case when not p_close then host_session end,host=case when not p_close then a end,
    guest_session=case when not p_close then guest_session end,wall_session=case when not p_close then wall_session end,
    expires=case when not p_close then now()+interval '110 seconds' end where id=t.id;
  return receipt;
exception when sqlstate 'CH001' then return jsonb_build_object('error',sqlerrm);
  when data_exception or check_violation then return '{"error":"invalid"}';
end $$;

revoke all on all functions in schema hunny from public,anon,authenticated;
do $api$
declare proc regprocedure;
begin
  foreach proc in array array[
    'public.ch_account(text,text,boolean)'::regprocedure,
    'public.ch_session(text,boolean)'::regprocedure,
    'public.ch_offer(text)'::regprocedure,
    'public.ch_accept(text,text)'::regprocedure,
    'public.ch_open(text,text,text,text,text)'::regprocedure,
    'public.ch_history(text,uuid,bigint)'::regprocedure,
    'public.ch_commit(text,uuid,text,bigint,uuid,jsonb,jsonb,boolean)'::regprocedure
  ] loop
    execute format('revoke all on function %s from public,anon,authenticated',proc);
    execute format('grant execute on function %s to anon',proc);
  end loop;
end $api$;
notify pgrst,'reload schema';
