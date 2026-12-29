-- Catch hunny 4.0.0, compatible base save format 20. Apply game.sql, prices.sql, album.sql in one transaction.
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
  return jsonb_build_object('town',t.id,'edition',20,'valley',40,'starlight',50,'revision',t.revision,'state',t.state,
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

-- Keyed additions to edition 20. Keep the existing capability negotiation,
-- wallet, write lease, duplicate request receipt and automatic town backups.
create or replace function hunny.vint(x jsonb, lo bigint, hi bigint) returns boolean
language sql immutable set search_path='' as $$
  select coalesce(case when jsonb_typeof(x)='number' and x::text ~ '^-?[0-9]{1,14}$'
    then (x::text)::bigint between lo and hi else false end,false)
$$;

create or replace function hunny.vrow(x jsonb, ranges int[][]) returns boolean
language plpgsql immutable set search_path='' as $$
begin
  if jsonb_typeof(x) is distinct from 'array' or jsonb_array_length(x)<>array_length(ranges,1) then return false; end if;
  for j in 1..array_length(ranges,1) loop
    if not hunny.vint(x->(j-1),ranges[j][1],ranges[j][2]) then return false; end if;
  end loop;
  return true;
end $$;

-- Returns a server-priced ledger row, or a non-null empty receipt for a
-- free operation. Only an already repaired piece can be sold. No operation
-- can mint a body, go straight to stock or overwrite a previous sale.
create or replace function hunny.v_finds(prev jsonb, doc jsonb, cmd text, k int, day0 int)
returns jsonb language plpgsql immutable set search_path='' as $$
declare a jsonb; b jsonb; i int; x int; y int; bits int; afterbits int; coat int; gen int;
  ask int; bid int; pads int:=0; changed int:=0; pay int:=0; label0 text:=''; task int;
  seen int:=(doc->'seen')::int; sight int:=coalesce((prev->'seen')::int,0);
  gone int:=coalesce((prev->'broken')::int,0);
begin
  if jsonb_typeof(doc) is distinct from 'object' or doc-array['seen','broken','v','rows']::text[]<>'{}'
    or not hunny.vint(doc->'seen',0,4095) or seen&sight<>sight or not hunny.vint(doc->'broken',0,3)
    or ((doc->'broken')::int&gone)<>gone or jsonb_typeof(doc->'rows') is distinct from 'array'
    or jsonb_array_length(doc->'rows')<>12 then return null; end if;
  for i in 0..11 loop
    a:=coalesce(prev->'rows'->i,jsonb_build_array(0,0,i%8,0,0,0,0,0,0,0));
    b:=doc->'rows'->i;
    if not hunny.vrow(b,array[[0,5],[0,31],[0,7],[0,6],[0,999999],[-228000,228000],[-150000,150000],
                                  [-3142,3142],[0,999999],[-500,35000]]) then return null; end if;
    x:=(a->0)::int; y:=(b->0)::int; bits:=(a->1)::int; afterbits:=(b->1)::int; coat:=(b->2)::int;
    ask:=(a->3)::int; bid:=(b->3)::int; gen:=(a->4)::int;
    task:=(array[31,27,11,29,27,11,31,31,27,31,3,23])[i+1];
    if y=1 then pads:=pads+1; end if;
    if y<>0 and seen&(1<<i)=0 or afterbits&task<>afterbits or (y>=2)<>(afterbits=task)
      or (y=3 and (abs((b->5)::int)>7300 or abs((b->6)::int)>6500)) then return null; end if;
    if a=b then continue; end if;
    if x=4 and y=0 and day0>(a->8)::int then
      if (b->4)::int<>gen+1 or afterbits<>0 or bid<>0 or coat<>(i+gen+1)%8 or (b->8)::int<>0 then return null; end if;
      changed:=changed+1;
      continue;
    end if;
    if (b->4)::int<>gen or (y<>4 and a->8<>b->8) then return null; end if;
    if x=0 then
      if y not in (0,1) or afterbits<>0 or bid<>0 or coat<>(i+gen)%8 then return null; end if;
      changed:=changed+y;
      continue;
    end if;
    changed:=changed+1;
    if (x=1 and y in (1,2)) then
      if bid<>0 or afterbits&bits<>bits or (afterbits-bits) not in (1,2,4,8,16)
        or (afterbits-bits<>8 and a->2<>b->2) then return null; end if;
    elsif a->1<>b->1 or a->2<>b->2 then return null;
    elsif x=2 and y=2 then
      if ask>=4 or not ((ask<3 and bid=ask+1) or bid=4+(i*7+gen*5+day0)%3) then return null; end if;
    elsif bid<>ask then return null;
    elsif ((x=2 and cmd='finds.sale') or (x=5 and cmd='finds.counter')) and y=4 and k=i and (b->8)::int=day0 then
      pay:=(array[2100,830,540,780,980,1230,3680,4150,1010,680,2280,885])[i+1]*
           (array[100,108,115,94,103,117,127])[bid+1]/100;
      if x=5 then pay:=pay*118/100; end if;
      label0:=(case when x=5 then '가구점 · ' else '고물상 · ' end)||(array['월광 금고','나팔 축음기','마호가니 탁자','다이얼 텔레비전','추시계','청자 항아리',
                      '녹슨 경차','멈춘 지게차','약방 서랍장','우편 자전거','황금 도토리','발틀 재봉기'])[i+1];
    elsif not ((x=2 and y in (3,5)) or (x in (3,5) and y=2)) then return null;
    end if;
  end loop;
  if pads>1 or changed>1 or (cmd<>'')<>(pay<>0) then return null; end if;
  return jsonb_build_array(pay,label0);
end $$;

-- Saved pressures are kPa. A removed wheel cannot also be punctured.
-- The trailer's coupler is a live reference only. A cold load parks it.
create or replace function hunny.v_axles(doc jsonb, cmd text)
returns jsonb language plpgsql immutable set search_path='' as $$
declare row0 jsonb; key0 int; ids int[]:='{}'; lost int; flat0 int;
begin
  if cmd<>'' or jsonb_typeof(doc) is distinct from 'object' or doc-array['v','c','t']::text[]<>'{}'
    or not hunny.vrow(doc->'t',array[[-228000,228000],[-150000,150000],[-3142,3142]])
    or jsonb_typeof(doc->'c') is distinct from 'array' or jsonb_array_length(doc->'c')>58 then return null; end if;
  for row0 in select value from jsonb_array_elements(doc->'c') loop
    if not hunny.vrow(row0,array[[0,59],[0,24],[0,2000000000],[0,2047],[0,63],[220,1440],[0,1000],[0,3],
                  [0,345],[0,345],[0,345],[0,345],[0,345],[0,345]]) then return null; end if;
    key0:=(row0->0)::int;
    if key0 in (8,9) or key0=any(ids) or (key0>=10 and (key0-10)%25<>(row0->1)::int) then return null; end if;
    ids:=ids||key0;
    lost:=(row0->3)::int;
    flat0:=(row0->4)::int;
    if (lost&flat0)<>0 then return null; end if;
    for i in 0..5 loop
      if ((lost|flat0)&(1<<i))<>0 then
        if (row0->(i+8))::int<>0 then return null; end if;
      elsif (row0->(i+8))::int<106 then return null; end if;
    end loop;
  end loop;
  return '[0,""]';
end $$;

-- A purchased wreck confers the standard road chassis exactly once.
-- Home furniture uses integer centimetres. Check bounds and overlap even
-- after a host handover, before pricing a new order.
create or replace function hunny.v_campers(prev jsonb, doc jsonb, cmd text, k int, day0 int)
returns jsonb language plpgsql immutable set search_path='' as $$
declare oldkeys int:=coalesce((prev->'owned')::int,0); keys0 int;
  before_stage int; stage0 int; item jsonb; cell jsonb; suite jsonb;
  widths int[]:=array[92,55,136,28,84,38,60,32]; depths int[]:=array[174,58,67,28,50,43,45,23];
  x int; z int; w int; d int; id0 int; turn0 int; xs int[]; zs int[]; ws int[]; ds int[];
begin
  if jsonb_typeof(doc) is distinct from 'object' or doc-array['v','owned','cars','rooms','active','bay','stay']::text[]<>'{}'
    or not hunny.vint(doc->'owned',0,7) or not hunny.vint(doc->'active',-1,2) or not hunny.vint(doc->'bay',-1,1)
    or ((doc->'bay')::int=-1)<>((doc->'active')::int=-1)
    or not hunny.vint(doc->'stay',-1,3649999)
    or jsonb_typeof(doc->'cars') is distinct from 'array' or jsonb_array_length(doc->'cars')<>3
    or jsonb_typeof(doc->'rooms') is distinct from 'array' or jsonb_array_length(doc->'rooms')<>3 then return null; end if;
  keys0:=(doc->'owned')::int;
  if cmd='campers.buy' then
    if k is null or k not between 0 and 2 or (oldkeys&(1<<k))<>0 or keys0<>(oldkeys|(1<<k)) then return null; end if;
  elsif cmd<>'' or oldkeys<>keys0 then return null; end if;
  for i in 0..2 loop
    item:=doc->'cars'->i; suite:=doc->'rooms'->i;
    if not hunny.vrow(item,array[[0,3],[-229900,229900],[-151900,151900],[-3150,3150],[0,3],[0,3],[0,15]])
       or jsonb_typeof(suite) is distinct from 'array' or jsonb_array_length(suite)>14 then return null; end if;
    before_stage:=coalesce((prev->'cars'->i->0)::int,0);
    stage0:=(item->0)::int;
    if ((keys0&(1<<i))<>0)<>(stage0>0) or stage0 not between before_stage and before_stage+1 then return null; end if;
    if stage0<3 and ((item->4)::int<>0 or (item->5)::int<>3 or (item->6)::int<>0) then return null; end if;
    if (doc->'active')::int=i or suite<>'[]'::jsonb then
      if stage0<>3 or (item->5)::int<>0 or (item->4)::int=0 then return null; end if;
    end if;
    xs:='{}'; zs:='{}'; ws:='{}'; ds:='{}';
    for cell in select value from jsonb_array_elements(suite) loop
      if not hunny.vrow(cell,array[[0,7],[-135,135],[-192,192],[0,3],[0,1]]) then return null; end if;
      id0:=(cell->0)::int+1; x:=(cell->1)::int*2; z:=(cell->2)::int*2; turn0:=(cell->3)::int%2;
      w:=case turn0 when 0 then widths[id0] else depths[id0] end;
      d:=case turn0 when 1 then widths[id0] else depths[id0] end;
      if abs(x)+w>270 or abs(z)+d>384 then return null; end if;
      for j in 1..cardinality(xs) loop
        if abs(xs[j]-x)<ws[j]+w and abs(zs[j]-z)<ds[j]+d then return null; end if;
      end loop;
      xs:=xs||x; zs:=zs||z; ws:=ws||w; ds:=ds||d;
    end loop;
  end loop;
  if cmd='campers.buy' then
    return jsonb_build_array((array[-1390,-1160,-1580])[k+1],
      '캠핑카 · '||(array['달빛 폐버스','염전 화물 밴','능선 대형 트럭'])[k+1]);
  end if;
  return '[0,""]';
end $$;

-- No wall clock accrual. Stock comes from a paid outstanding order. Staff
-- are paid six ordinary orders at a time. A failed write also rolls back
-- the corresponding shared ledger row. Decorative edits have no cash value.
create or replace function hunny.v_shops(prev jsonb, doc jsonb, cmd text, k int, day0 int)
returns jsonb language plpgsql immutable set search_path='' as $$
declare a jsonb; b jsonb; initial0 jsonb; title0 text; kind0 text; pay int:=0; memo text:='';
  keys0 int; stock int; staff int; pending int; served int; hired int; pieces jsonb; row0 jsonb;
  widths int[]:=array[95,45,51,136,141,143,160,60,55,28,180,84]; depths int[]:=array[95,45,51,67,52,63,50,59,58,28,51,50];
  x int; z int; w int; d int; j0 int; rot int; xs int[]; zs int[]; ws int[]; ds int[];
begin
  if jsonb_typeof(doc) is distinct from 'object' or doc-array['v','stores','rooms','names']::text[]<>'{}'
    or jsonb_typeof(doc->'stores') is distinct from 'array' or jsonb_array_length(doc->'stores')<>4
    or jsonb_typeof(doc->'rooms') is distinct from 'array' or jsonb_array_length(doc->'rooms')<>4
    or jsonb_typeof(doc->'names') is distinct from 'array' or jsonb_array_length(doc->'names')<>4 then return null; end if;
  if cmd<>'' and (k is null or k not between 0 and (case cmd when 'shops.sale' then 7 else 3 end)) then return null; end if;
  for i in 0..3 loop
    initial0:=jsonb_build_array(0,i,6,18,0,0,0,0,0,0,0,0);
    a:=coalesce(prev->'stores'->i,initial0); b:=doc->'stores'->i;
    pieces:=doc->'rooms'->i; title0:=doc->'names'->>i;
    if not hunny.vrow(b,array[[0,1],[0,5],[0,23],[0,23],[0,12],[0,6],[0,1],[-228000,228000],[-150000,150000],[0,9999999],[0,1],[0,999999]])
       or jsonb_typeof(pieces) is distinct from 'array' or jsonb_array_length(pieces)>18
       or jsonb_typeof(doc->'names'->i) is distinct from 'string' or btrim(title0)<>title0 or char_length(title0) not between 1 and 12
       or title0 ~ '[^가-힣ㄱ-ㅣA-Za-z0-9 ·.!&-]' then return null; end if;
    if (b->0)::int=0 and (b<>initial0 or pieces<>'[]'::jsonb or title0<>(array['볕 드는 오후','앵두의 가구점','농로 모터스','물빛 세차'])[i+1]) then return null; end if;
    if (b->6)::int=1 and (b->4)::int>8 or (b->6)::int=0 and ((b->7)::int<>0 or (b->8)::int<>0) then return null; end if;
    keys0:=(a->0)::int; stock:=(a->4)::int; staff:=(a->5)::int; pending:=(a->6)::int;
    served:=(a->9)::int; hired:=(a->11)::int;
    if cmd<>'' and k%4=i then
      kind0:=(array['작은 카페','중고 가구점','자동차 정비소','손 세차장'])[i+1];
      if keys0=0 and cmd<>'shops.buy' then return null; end if;
      case cmd
      when 'shops.buy' then
        if keys0<>0 then return null; end if;
        keys0:=1; stock:=1; pay:=-(array[1350,1650,2180,1780])[i+1]; memo:=kind0||' · 인수';
      when 'shops.hire' then
        if staff<>0 then return null; end if;
        staff:=6; hired:=hired+1; pay:=-(array[105,153,192,147])[i+1]; memo:=kind0||' · 급여';
      when 'shops.order' then
        if pending<>0 then return null; end if;
        pending:=1; pay:=-(array[110,235,268,144])[i+1]; memo:=kind0||' · 매입';
      when 'shops.sale' then
        if (a->10)::int=0 or (b->10)::int=0 or stock<1 then return null; end if;
        stock:=stock-1; served:=served+1;
        if k>=4 then staff:=staff-1; end if;
        pay:=(array[83,151,183,106])[i+1]; memo:=kind0||' · 매출';
      else return null;
      end case;
    elsif pending=1 and (b->6)::int=0 and cmd='' then pending:=0; stock:=stock+4;
    end if;
    if (b->0)::int<>keys0 or (b->4)::int<>stock or (b->5)::int<>staff or (b->6)::int<>pending
      or (b->9)::int<>served or (b->11)::int<>hired then return null; end if;
    xs:='{}'; zs:='{}'; ws:='{}'; ds:='{}';
    if pieces is not distinct from prev->'rooms'->i then continue; end if;
    for row0 in select value from jsonb_array_elements(pieces) loop
      if not hunny.vrow(row0,array[[0,11],[-310,310],[-237,237],[0,3],[1,1]]) then return null; end if;
      j0:=(row0->0)::int+1; x:=(row0->1)::int*2; z:=(row0->2)::int*2; rot:=(row0->3)::int%2;
      w:=case rot when 0 then widths[j0] else depths[j0] end;
      d:=case rot when 1 then widths[j0] else depths[j0] end;
      if abs(x)+w>620 or abs(z)+d>474 then return null; end if;
      for j in 1..cardinality(xs) loop
        if abs(xs[j]-x)<ws[j]+w and abs(zs[j]-z)<ds[j]+d then return null; end if;
      end loop;
      xs:=xs||x; zs:=zs||z; ws:=ws||w; ds:=ds||d;
    end loop;
  end loop;
  if (cmd<>'')<>(pay<>0) then return null; end if;
  return jsonb_build_array(pay,memo);
end $$;

-- Only an open generation with every required physical result persisted can
-- be settled. The server computes its price. Withdrawal always pays zero.
create or replace function hunny.v_rescue(prev jsonb, doc jsonb, cmd text, k int, day0 int)
returns jsonb language plpgsql immutable set search_path='' as $$
declare old_id int:=coalesce((prev->'id')::int,-1); old_event int:=coalesce((prev->'event')::int,0);
  old_won int:=coalesce((prev->'won')::int,0); old_bits int:=coalesce((prev->'bits')::int,0);
  id0 int; serial0 int; won0 int; bits0 int; lot0 int; item jsonb;
  counts int[]:=array[3,6,5,4,6,3,5,3]; full0 int[]:=array[7,63,31,15,63,7,31,15];
begin
  if jsonb_typeof(doc) is distinct from 'object' or doc-array['v','rate','next','event','won','id','lot','bits','loads']::text[]<>'{}'
    or not hunny.vint(doc->'rate',0,3) or not hunny.vint(doc->'next',0,2147483647)
    or not hunny.vint(doc->'event',0,9999999) or not hunny.vint(doc->'won',0,9999999)
    or not hunny.vint(doc->'id',-1,7) or not hunny.vint(doc->'lot',-1,7)
    or not hunny.vint(doc->'bits',0,63) or jsonb_typeof(doc->'loads') is distinct from 'array' then return null; end if;
  id0:=(doc->'id')::int; serial0:=(doc->'event')::int; won0:=(doc->'won')::int; bits0:=(doc->'bits')::int; lot0:=(doc->'lot')::int;
  if id0=-1 then
    if doc->'loads'<>'[]'::jsonb or lot0<>-1 or bits0<>0 or serial0<>old_event then return null; end if;
    if cmd='rescue.clear' and k=old_id and k>=0 and old_bits=full0[k+1] and won0=old_won+1 then
      return jsonb_build_array((array[470,710,635,725,850,560,615,810])[k+1],
        '긴급 복구 · '||(array['잠긴 도로','비탈길 산사태','고립된 눈길','태풍 지난 지붕','급커브 연쇄 추돌','작은 마을 정전','시장 돌풍','끊어진 도하교'])[k+1]);
    end if;
  else
    if won0>=serial0 or lot0<0 or bits0>full0[id0+1] or jsonb_array_length(doc->'loads')<>counts[id0+1] then return null; end if;
    if old_id<0 then
      if serial0<>old_event+1 or bits0<>0 then return null; end if;
    elsif old_id<>id0 or serial0<>old_event or lot0<>(prev->'lot')::int or old_bits & bits0<>old_bits then return null;
    elsif bits0<>old_bits and (bits0-old_bits)&(bits0-old_bits-1)<>0 then return null;
    elsif id0=7 and (bits0&8)<>0 and old_bits&7<>7 then return null;
    end if;
    for item in select value from jsonb_array_elements(doc->'loads') loop
      if not hunny.vrow(item,array[[-228000,228000],[-150000,150000],[-3150,3150]]) then return null; end if;
    end loop;
  end if;
  if cmd<>'' or won0<>old_won then return null; end if;
  return '[0,""]';
end $$;

create or replace function hunny.v_trails(prev jsonb, doc jsonb, cmd text, k int, day0 int)
returns jsonb language plpgsql immutable set search_path='' as $$
declare knobs int; cars int; badges int; change0 int;
  a int:=coalesce((prev->'power')::int,0); b int:=coalesce((prev->'keys')::int,0); c int:=coalesce((prev->'visits')::int,0);
begin
  if jsonb_typeof(doc) is distinct from 'object' or doc-array['v','visits','power','keys']::text[]<>'{}'
     or not hunny.vint(doc->'visits',0,4095) or not hunny.vint(doc->'power',0,15)
     or not hunny.vint(doc->'keys',0,3) then return null; end if;
  knobs:=(doc->'power')::int; cars:=(doc->'keys')::int; badges:=(doc->'visits')::int;
  if a&knobs<>a or b&cars<>b or c&badges<>c or (badges&512<>0 and knobs&8=0) then return null; end if;
  if cmd='trails.claim' then
    if k is null or k not in (0,1) or knobs<>a or badges<>c or a&(4<<k)=0 or cars-b<>(1<<k) then return null; end if;
  else
    change0:=((badges-c)<<4)+(knobs-a);
    if cmd<>'' or cars<>b or change0=0 or change0&(change0-1)<>0 then return null; end if;
  end if;
  return '[0,""]';
end $$;

-- Same centimetre limits as build_kit.gd. Fixed objects cannot be resized
-- by sending a custom client snapshot. Check copied sheets once, and
-- only recheck a previously validated sheet if its rows have changed.
create or replace function hunny.v_studio(prev jsonb,doc jsonb,cmd text,k int,day0 int)
returns jsonb language plpgsql immutable set search_path='' as $$
declare
  dims constant int[][]:=array[
    [50,960,18,18,65,440],[50,960,13,13,65,440],[50,960,22,22,65,440],[50,960,18,18,65,440],[50,960,13,13,65,440],
    [50,960,38,38,65,440],[50,960,16,16,65,440],[50,960,11,11,65,440],[36,36,36,36,65,440],[32,32,32,32,65,440],
    [145,960,22,22,216,440],[145,960,22,22,216,440],[310,960,24,24,294,440],[145,960,21,21,216,440],[145,960,17,17,65,440],
    [145,960,22,22,216,440],[145,960,28,28,216,440],[145,960,24,24,216,440],[145,960,18,18,216,440],[145,960,17,17,216,440],
    [60,1200,65,1030,17,17],[60,1200,65,1030,18,18],[60,1200,65,1030,17,17],[60,1200,65,1030,19,19],[60,1200,65,1030,20,20],
    [60,1200,65,1030,12,12],[60,1200,65,1030,18,18],[60,1200,65,1030,17,17],[60,1200,65,1030,15,15],[60,1200,65,1030,13,13],
    [126,390,462,795,340,340],[126,390,462,795,340,340],[60,1200,65,1030,23,23],[50,960,14,14,65,189],[50,960,12,12,65,189],
    [60,1200,65,1030,122,122],[60,1200,65,1030,85,85],[60,1200,65,1030,266,266],[60,1200,143,143,278,278],[60,1200,65,1030,115,115],
    [480,480,734,734,416,416],[408,408,612,612,355,355],[484,964,631,831,446,446],[60,1200,65,1030,2,2],[60,1200,65,1030,2,2],
    [208,208,27,27,16,16],[358,358,41,41,118,118],[67,67,53,53,174,174],[60,1200,109,109,5,5],[142,142,224,224,2,2],
    [169,1070,150,850,118,118],[169,1070,150,850,79,79],[169,1070,150,850,87,87],[169,1070,150,850,45,45],[184,184,123,123,205,205],
    [56,56,66,66,123,123],[113,113,126,126,239,239],[194,194,194,194,158,158],[259,259,259,259,263,263],[96,96,51,51,118,118],
    [97,97,101,101,111,111],[187,187,93,93,113,113],[67,67,69,69,99,99],[53,53,53,53,74,74],[220,220,65,65,81,81],
    [58,58,62,62,98,98],[92,92,99,99,135,135],[91,91,175,175,87,87],[284,284,101,101,102,102],[189,189,68,68,91,91],
    [159,159,82,82,117,117],[204,204,93,93,96,96],[222,222,192,192,231,231],[214,214,111,111,205,205],[163,163,209,209,36,36],
    [289,289,82,82,89,89],[136,136,68,68,170,170],[163,163,111,111,126,126],[96,96,96,96,114,114],[157,157,81,81,109,109],
    [96,96,67,67,95,95],[151,151,66,66,111,111],[162,162,73,73,218,218],[156,156,61,61,68,68],[81,81,48,48,169,169],
    [133,133,72,72,127,127],[129,129,59,59,193,193],[117,117,74,74,68,68],[89,89,81,81,212,212],[108,108,56,56,132,132],
    [91,91,81,81,198,198],[126,126,88,88,215,215],[139,139,79,79,102,102],[152,152,84,84,191,191],[98,98,87,87,119,119],
    [172,172,74,74,128,128],[155,155,88,88,123,123],[169,169,114,114,107,107],[82,82,57,57,105,105],[242,242,98,98,139,139],
    [197,197,93,93,137,137],[74,74,81,81,171,171],[186,186,85,85,132,132],[109,109,79,79,109,109],[152,152,88,88,139,139],
    [105,105,69,69,132,132],[180,180,109,109,207,207],[228,228,124,124,84,84],[135,135,56,56,146,146],[181,181,44,44,196,196],
    [144,144,69,69,130,130],[68,68,62,62,172,172],[184,184,114,114,136,136],[94,94,49,49,73,73],[121,121,55,55,173,173],
    [116,116,88,88,108,108],[158,158,91,91,199,199],[94,94,87,87,186,186],[168,168,94,94,146,146],[122,122,65,65,178,178],
    [138,138,61,61,221,221],[62,62,59,59,162,162],[66,66,61,61,218,218],[61,61,61,61,101,101],[52,52,52,52,116,116],
    [44,44,44,44,193,193],[93,93,61,61,187,187],[127,127,84,84,222,222],[91,91,82,82,104,104],[144,144,68,68,211,211],
    [163,163,119,119,142,142],[158,158,64,64,177,177],[86,86,88,88,137,137],[127,127,94,94,85,85],[160,160,72,72,221,221],
    [141,141,239,239,164,164],[74,74,146,146,111,111],[123,123,103,103,108,108],[93,93,93,93,201,201],[128,128,79,79,91,91],
    [267,267,95,95,262,262],[172,172,85,85,114,114],[137,137,76,76,139,139],[69,69,69,69,146,146],[97,97,76,76,192,192],
    [260,260,242,242,289,289],[126,126,82,82,86,86],[98,98,62,62,81,81],[184,184,125,125,175,175],[159,159,87,87,122,122],
    [194,194,149,149,255,255],[201,201,130,130,212,212],[221,221,63,63,219,219],[237,237,75,75,232,232],[213,213,124,124,232,232],
    [145,145,83,83,117,117],[140,140,95,95,164,164],[94,94,86,86,147,147],[76,76,73,73,181,181],[126,126,126,126,143,143]
  ];
  sheet jsonb; data0 jsonb; ix int; bound0 int; which0 int; level0 int;
  r int[]; machines int[]; used int[];
begin
  if cmd<>'' or jsonb_typeof(doc) is distinct from 'object'
    or (doc-'next'-'plans'-'rows'-'v')<>'{}'::jsonb
    or not hunny.vint(doc->'next',coalesce((prev->'next')::int,1),10000000)
    or jsonb_typeof(doc->'plans') is distinct from 'array'
    or jsonb_array_length(doc->'plans')<>3 then return null; end if;
  bound0:=(doc->'next')::int;
  for ix in -1..2 loop
    sheet:=case when ix<0 then doc->'rows' else doc->'plans'->ix end;
    if jsonb_typeof(sheet) is distinct from 'array' or jsonb_array_length(sheet)>240 then return null; end if;
    if sheet=(case when ix<0 then prev->'rows' else prev->'plans'->ix end)
      or (ix>=0 and (sheet=doc->'rows' or sheet=prev->'rows')) then continue; end if;
    machines:='{}'; used:='{}';
    for data0 in select value from jsonb_array_elements(sheet) loop
      if jsonb_typeof(data0)<>'array' or jsonb_array_length(data0)<>10
        or data0::text!~'^\[-?[0-9]{1,7}(, -?[0-9]{1,7}){9}\]$' then return null; end if;
      r:=translate(data0::text,'[]','{}')::int[];
      which0:=r[2]+1; level0:=r[3];
      if r[1]<1 or r[1]>=bound0 or r[1]=any(used) or which0 not between 1 and 160 or level0 not between -1 and 2
        or r[4] not between -1200 and 2000 or r[5] not between -1600 and 1000 or r[6] not between 0 and 71
        or r[10] not between 0 and 10 or (r[2]=40 and (level0<>0 or r[6]%18<>0))
        or (r[2] in (30,31) and (level0=2 or level0<0 and r[6]%18<>0))
        or r[7] not between dims[which0][1] and dims[which0][2]
        or r[8] not between dims[which0][3] and dims[which0][4]
        or r[9] not between dims[which0][5] and dims[which0][6] then return null; end if;
      if r[2] in (40,41,42) then
        if r[2]=any(machines) then return null; end if;
        machines:=array_append(machines,r[2]);
      end if;
      used:=array_append(used,r[1]);
    end loop;
  end loop;
  return '[0,""]'::jsonb;
end $$;

-- A route pays the original job rate once. Both the main result and all
-- cargo bits must already exist when that job consumes its row, and the
-- other partner's route must compare equal byte-for-byte in that commit.
create or replace function hunny.v_routes(prev jsonb,doc jsonb,cmd text,k int,day0 int)
returns jsonb language plpgsql immutable set search_path='' as $$
declare a jsonb; b jsonb; n int; i int; j int; k0 int; mask int; original int;
  old_n int:=coalesce((prev->'n')::int,0); won int:=coalesce((prev->'wins')::int,0);
  made int:=0; removed int:=0; paid int:=0; old_job int:=-1; old_serial int:=-1;
  family int[]:=array[0,1,2,0,1,2,-1,2,3,4,0,0,7,7,2,2,0,3,4,4,1,1,6,6,3,0,7,7,5,5,5,5,6,6,1,3,3,0,3,4,-1,-1,-1,2,2,3,4,4,7,7,0,0,6,6,3,7,7,6,7,4,6,3,4,7,4];
  pools jsonb:='[[0,1,2,3,4,5],[6,7,8,5],[9,10,11],[12,13,14,1],[14,15,16],[17,18],[19,20,21,3],[22,23,7]]';
begin
  if cmd not in ('','routes.retire') or jsonb_typeof(doc) is distinct from 'object'
     or doc-array['v','wins','runs','n']::text[]<>'{}' or not hunny.vint(doc->'n',1,9999999)
     or not hunny.vint(doc->'wins',0,(doc->'n')::int)
     or jsonb_typeof(doc->'runs') is distinct from 'array' or jsonb_array_length(doc->'runs')<>2 then return null; end if;
  for i in 0..1 loop
    a:=coalesce(prev->'runs'->i,'[]'::jsonb);
    b:=doc->'runs'->i;
    if cmd='routes.retire' then
      if a='[]' or (a->0)::int<>k then
        if a<>b then return null; end if;
        continue;
      end if;
      if b<>'[]' or (a->10)::int<0 or (a->9)::int<>((1<<jsonb_array_length(a->12))-1) then return null; end if;
      paid:=paid+1;
      continue;
    end if;
    if b='[]' then
      if a<>'[]' then removed:=removed+1; end if;
      continue;
    end if;
    if jsonb_typeof(b) is distinct from 'array' or jsonb_array_length(b)<>13
      or not hunny.vrow(b-12,array[[0,64],[1,9999999],[0,10],[0,8],[0,4],[0,2],[0,3],[115,535],[-1,1],[0,31],[-1,1],[0,15]])
      or (b->8)::int=0 or jsonb_typeof(b->12) is distinct from 'array'
      or jsonb_array_length(b->12) not between 1 and 5 then return null; end if;
    k0:=(b->0)::int;
    if k0=old_job or (b->1)::int=old_serial or family[k0+1]<0 then return null; end if;
    old_job:=k0; old_serial:=(b->1)::int;
    n:=jsonb_array_length(b->12);
    mask:=(b->9)::int;
    if mask>=(1<<n) then return null; end if;
    if a='[]' then
      made:=made+1;
      if (b->1)::int<>old_n+1 or mask<>0 or (b->10)::int<>-1 or (b->11)::int<>0 then return null; end if;
    else
      original:=(a->9)::int;
      if (a-12-11-10-9)<>(b-12-11-10-9) or n<>jsonb_array_length(a->12) or (mask&original)<>original
        or ((a->11)::int&(b->11)::int)<>(a->11)::int or ((a->10)::int>=0 and a->10<>b->10) then return null; end if;
    end if;
    for j in 0..n-1 loop
      if not hunny.vrow(b->12->j,array[[0,23],[-228000,228000],[-520,37000],[-150000,150000],[-3142,3142]])
        or not (pools->family[k0+1] @> jsonb_build_array(b->12->j->0))
        or (a<>'[]' and a->12->j->0<>b->12->j->0) then return null; end if;
    end loop;
  end loop;
  if made+removed>1 or (doc->'n')::int<>old_n+made or (doc->'wins')::int<>won+paid
    or (cmd='routes.retire')<>(paid=1) then return null; end if;
  return '[0,""]'::jsonb;
exception when data_exception then return null;
end $$;

-- Construction progress, purchased concessions and sales are independent.
-- Receipts are priced here. A replay can neither reissue a concession nor
-- roll a shop back to a previous day to claim its income twice.
create or replace function hunny.v_commons(prev jsonb,doc jsonb,cmd text,k int,day0 int)
returns jsonb language plpgsql immutable set search_path='' as $$
declare
  a jsonb; b jsonb; z jsonb; fresh jsonb;
  p0 jsonb:=coalesce(prev->'party','[-1,0,0,0,0,-1,0,-1]'::jsonb);
  p1 jsonb:=doc->'party';
  d0 jsonb:=coalesce(prev->'date','[0,0,0,0,0,0,-1]'::jsonb);
  d1 jsonb:=doc->'date';
  old_w int:=coalesce((prev#>>'{work,0}')::int,-1);
  serial0 int:=coalesce((prev#>>'{work,1}')::int,0);
  new_w int; x int; y int; bits int; held boolean; old_venue int; venue int;
  today int:=day0+1; n int; i int; j int; cards int:=0; stars int:=0; opened int:=0;
  last_time bigint:=9223372036854775807; at_time bigint; title0 text; price int;
  row_limit int[][]:=array[[0,127],[0,7],[0,3],[0,3650000],[0,1],[0,9999999],[0,3650000],[0,9999],[0,3650000],[0,3],[0,7],[0,1]];
  labels text[]:=array['중고책 위탁','아침 빵 상자','바다 유리 등','맞춤 앞치마','가족사진 인화','둘이 마시는 차'];
begin
  if cmd not in ('','commons.license','commons.serve') or (cmd<>'' and (k is null or k not between 0 and 5))
    or jsonb_typeof(doc) is distinct from 'object'
    or doc-array['v','plots','shops','work','loads','party','date','log','snap']::text[]<>'{}'
    or not hunny.vrow(doc->'plots',array[[-1,5],[-1,5],[-1,5]])
    or not hunny.vrow(doc->'work',array[[-1,5],[0,2147483647]])
    or not hunny.vrow(p1,array[[-1,2],[0,2],[0,7],[0,9999999],[0,3650000],[-1,2],[0,2],[-1,2399]])
    or not hunny.vrow(d1,array[[0,365],[0,10000],[0,10000],[0,2],[0,2],[0,3650000],[-1,2399]])
    or jsonb_typeof(doc->'snap') is distinct from 'array' or jsonb_array_length(doc->'snap')<>16
    or jsonb_typeof(doc->'log') is distinct from 'array' or jsonb_array_length(doc->'log')>96
    or jsonb_typeof(doc->'shops') is distinct from 'array' or jsonb_array_length(doc->'shops')<>6
    or jsonb_typeof(doc->'loads') is distinct from 'array' or jsonb_array_length(doc->'loads')<>3
    then return null; end if;
  for z in select value from jsonb_array_elements(doc->'snap') loop
    if not hunny.vint(z,0,2147483647) then return null; end if;
  end loop;
  for z in select value from jsonb_array_elements(doc->'log') loop
    if not hunny.vrow(z,array[[1,3650000],[0,2399],[0,16],[-1,9999999],[-1,2],[-1,2147483647],[-1,2147483647]]) then return null; end if;
    at_time:=(z->0)::bigint*2400+(z->1)::int;
    if at_time>last_time or (z->0)::int>today then return null; end if;
    last_time:=at_time;
  end loop;
  new_w:=(doc#>>'{work,0}')::int;
  if (old_w>=0 and new_w>=0 and old_w<>new_w)
    or (doc#>>'{work,1}')::int<>serial0+(old_w<>new_w)::int then return null; end if;
  for i in 0..5 loop
    a:=prev->'shops'->i;
    if (a->0)::int=127 then
      stars:=stars+2+((a->5)::int>0)::int+(a->11)::int;
      opened:=opened|(1<<(i/2));
    end if;
  end loop;
  for i in 0..2 loop
    if not hunny.vrow(doc->'loads'->i,array[[-228000,228000],[-520,37000],[-150000,150000],[-3142,3142]]) then return null; end if;
    x:=coalesce((prev->'plots'->i)::int,-1);
    y:=(doc->'plots'->i)::int;
    if x<>y and (x>=0 or new_w<0 or new_w/2<>i or stars<i*4
      or (i>0 and (opened&(1<<(i-1)))=0)) then return null; end if;
  end loop;
  if new_w>=0 and ((doc->'plots'->(new_w/2))::int<0 or (doc->'shops'->new_w->0)::int=127) then return null; end if;
  old_venue:=(p0->0)::int;
  venue:=(p1->0)::int;
  held:=(p0->3)::int+1=(p1->3)::int;
  if held then
    if old_venue<0 or venue<>-1 or (p0->2)::int<>7 or (p0->4)::int>=today or p1->1<>p0->1
      or (p1->2)::int<>0 or (p1->4)::int<>today or p1->5<>p0->0 or p1->6<>p0->1
      or (p1->7)::int<0 then return null; end if;
  elsif p1<>p0 then
    if (p1-0-0-0)<>(p0-0-0-0) then return null; end if;
    if old_venue<0 then
      if venue<0 or opened&(1<<venue)=0 or (p1->2)::int<>0 or (p0->4)::int>=today then return null; end if;
    elsif venue<0 then
      if (p1->2)::int<>0 or p1->1<>p0->1 then return null; end if;
    else
      if venue<>old_venue or p1->1<>p0->1 or ((p0->2)::int & (p1->2)::int)<>(p0->2)::int
        or ((p0->2)::int # (p1->2)::int) not in (1,2,4) then return null; end if;
    end if;
  end if;
  if d1<>d0 then
    if (d1->0)::int=0 then return null; end if;
    if d1->0<>d0->0 then
      if (d0-0)<>(d1-0) then return null; end if;
    elsif (d1->0)::int<>day0%365+1 or (d1->1)::int<>(d0->1)::int+1
      or (d1->2)::int<>day0/365+1 or (d1->2)::int<=(d0->2)::int
      or (d1->5)::int<>today or (d1->6)::int<0 then return null; end if;
  end if;
  if cmd<>'' and (old_w<>new_w or p1<>p0 or d1<>d0) then return null; end if;
  for i in 0..5 loop
    a:=coalesce(prev->'shops'->i,jsonb_build_array(0,i,0,0,0,0,0,0,0,0,0,0));
    b:=doc->'shops'->i;
    if not hunny.vrow(b,row_limit) then return null; end if;
    x:=(a->0)::int; y:=(b->0)::int;
    if (x&y)<>x or y between 64 and 126
      or (y>0 and (doc->'plots'->(i/2))::int<0)
      or ((a->2)::int&(b->2)::int)<>(a->2)::int
      or (b->10)::int>=(1<<(b->9)::int)
      or ((b->9)::int=3)<>((b->11)::int=1) then return null; end if;
    if x<>127 then
      if a<>b and (cmd<>'' or (i<>old_w and i<>new_w)) then return null; end if;
      if y=127 then
        if old_w<>i or new_w<>-1 or x<>63 or (b->2)::int=0 or b->1<>a->1 or
          (b-0-0-0)<>jsonb_build_array(today,0,0,0,1,0,0,0,0) then return null; end if;
      else
        if (b-0-0-0)<>'[0,0,0,0,0,0,0,0,0]'::jsonb then return null; end if;
        if x<>y then
          bits:=x#y;
          if old_w<>i or new_w<>i or (bits not in (1,2,4) and bits&7<>0) then return null; end if;
        end if;
      end if;
      continue;
    end if;
    if y<>127 or b->2<>a->2 or b->3<>a->3 then return null; end if;
    fresh:=a;
    if cmd<>'' and i=k then
      n:=(a->7)::int;
      if cmd='commons.license' then
        if (a->4)::int<>0 then return null; end if;
        fresh:=jsonb_set(fresh,'{4}','1',false);
        n:=n+1;
        price:=-(array[185,220,245,255,298,330])[i+1];
        title0:=labels[i+1]||' · 제휴';
      else
        if (a->4)::int<>1 or (a->6)::int>=today then return null; end if;
        fresh:=jsonb_set(fresh,'{5}',to_jsonb((a->5)::int+1),false);
        fresh:=jsonb_set(fresh,'{6}',to_jsonb(today),false);
        n:=n+2;
        price:=(array[96,123,144,151,189,207])[i+1];
        title0:=labels[i+1]||' · 매출';
      end if;
      fresh:=jsonb_set(fresh,'{7}',to_jsonb(least(9999,n)),false);
    elsif held then
      fresh:=jsonb_set(a,'{7}',to_jsonb(least(9999,(a->7)::int+1)),false);
    elsif cmd='' and a<>b then
      cards:=cards+1;
      if cards>1 then return null; end if;
      if b->1<>a->1 then
        fresh:=jsonb_set(a,'{1}',b->1,false);
      elsif b->8<>a->8 then
        if (a->8)::int>=today then return null; end if;
        fresh:=jsonb_set(a,'{8}',to_jsonb(today),false);
        fresh:=jsonb_set(fresh,'{7}',to_jsonb(least(9999,(a->7)::int+1)),false);
      elsif b->9<>a->9 then
        j:=(a->9)::int;
        if j>=3 or (a->7)::int<(array[0,2,5])[j+1] or (b->9)::int<>j+1
          or ((b->10)::int # (a->10)::int) not in (0,1<<j) then return null; end if;
        fresh:=jsonb_set(a,'{7}',to_jsonb(least(9999,(a->7)::int+1)),false);
        fresh:=jsonb_set(fresh,'{9}',b->9,false);
        fresh:=jsonb_set(fresh,'{10}',b->10,false);
        fresh:=jsonb_set(fresh,'{11}',b->11,false);
      end if;
    end if;
    if b<>fresh then return null; end if;
  end loop;
  if cmd='' then return '[0,""]'::jsonb; end if;
  if price is null then return null; end if;
  return jsonb_build_array(price,title0);
exception when data_exception then return null;
end $$;

-- A specific paid commission must have been opened in a prior revision.
-- Cash is a server-side quote. A save, abort or replay cannot award coins.
create or replace function hunny.v_heirloom(prev jsonb,doc jsonb,cmd text,k int,day0 int)
returns jsonb language plpgsql immutable set search_path='' as $$
declare
  id int:=(doc->>'task')::int; prior int:=coalesce((prev->>'task')::int,-1);
  wins int:=coalesce((prev->>'won')::int,0); n int:=coalesce((prev->>'runs')::int,0);
begin
  if jsonb_typeof(doc) is distinct from 'object'
    or doc-array['v','task','won','runs','pose','age','fault','water','variant','flap','actor']::text[]<>'{}'
    or not hunny.vint(doc->'task',-1,2) or not hunny.vint(doc->'won',0,7)
    or not hunny.vint(doc->'runs',0,9999999) or not hunny.vint(doc->'actor',0,1)
    or not hunny.vint(doc->'age',0,9999999) or not hunny.vint(doc->'water',0,100)
    or not hunny.vint(doc->'fault',0,1) or not hunny.vint(doc->'flap',0,1)
    or not hunny.vint(doc->'variant',0,4106) or ((doc->>'variant')::int & ~4106)<>0 then return null; end if;
  if id=-1 then
    if doc->'pose' is distinct from '[]' or doc->>'water'<>'100' or doc->>'fault'<>'0' then return null; end if;
  elsif not hunny.vrow(doc->'pose',array[[-228000,228000],[-600,39600],[-150000,150000],[-3142,3142],[-3142,3142],[-3142,3142]])
    or (prior<>-1 and (prior<>id or (doc->>'age')::int<(prev->>'age')::int)) then return null; end if;
  if cmd='' then
    if (doc->>'won')::int<>wins or (doc->>'runs')::int<>n then return null; end if;
    return '[0,""]';
  end if;
  if cmd not in ('heirloom.swift','heirloom.deliver') or k is null or k not between 0 and 2 or id<>-1
     or prior<>k or (doc->>'runs')::int<>n+1 or (doc->>'won')::int<>(wins|(1<<k))
     or (cmd='heirloom.swift' and (prev->>'age')::int>480)
     or doc->'variant'<>prev->'variant' or doc->'flap'<>prev->'flap' then return null; end if;
  return jsonb_build_array((array[530,690,590])[k+1]+case when cmd='heirloom.swift' then 80 else 0 end,
    (array['돌아온 역 시계','유리공방의 바람개비','찻집의 출렁이는 물탱크'])[k+1]);
end $$;

create or replace function hunny.v_label(s jsonb,m int)
returns boolean language sql immutable set search_path='' as $$
  select coalesce(jsonb_typeof(s)='string' and length(s#>>'{}') between 1 and m
    and (s#>>'{}')=btrim(s#>>'{}') and (s#>>'{}') !~ '[[:cntrl:]\[\]]',false)
$$;

create or replace function hunny.v_works(prev jsonb,doc jsonb,cmd text,k int,day0 int)
returns jsonb language plpgsql immutable set search_path='' as $$
declare a jsonb; slot int:=(doc->>'live')::int; mask int:=0;
begin
  if cmd<>'' or jsonb_typeof(doc) is distinct from 'object'
    or doc-array['v','live','plans','lock','wing','rail']::text[]<>'{}'
    or not hunny.vint(doc->'live',-1,2) or not hunny.vint(doc->'lock',0,1)
    or not hunny.vint(doc->'wing',0,1) or not hunny.vint(doc->'rail',0,1)
    or jsonb_typeof(doc->'plans') is distinct from 'array' or jsonb_array_length(doc->'plans')<>3 then return null; end if;
  for a in select value from jsonb_array_elements(doc->'plans') loop
    if a<>'[]' and (jsonb_typeof(a)<>'array' or jsonb_array_length(a)<>2 or not hunny.v_label(a->0,12) or not hunny.vint(a->1,0,63)) then return null; end if;
  end loop;
  if slot>=0 then
    mask:=(doc->'plans'->slot->>1)::int;
    if mask is null or (coalesce((prev->>'live')::int,-1)>=0 and
      ((prev->>'live')::int<>slot or prev->'plans'->slot<>doc->'plans'->slot)) then return null; end if;
  end if;
  if (doc->>'wing'='1' and (mask&4)=0) or (doc->>'lock'='1' and (mask&8)=0) then return null; end if;
  return '[0,""]';
end $$;

create or replace function hunny.v_film(prev jsonb,doc jsonb,cmd text,k int,day0 int)
returns jsonb language plpgsql immutable set search_path='' as $$
declare old int:=coalesce((prev->>'bits')::int,0); flag0 int:=1<<(doc->>'last')::int;
begin
  if cmd<>'' or jsonb_typeof(doc) is distinct from 'object' or doc-array['v','bits','last']::text[]<>'{}'
    or not hunny.vint(doc->'last',0,14) or not hunny.vint(doc->'bits',1,32767)
    or (old&flag0)<>0 or (doc->>'bits')::int<>(old|flag0) then return null; end if;
  return '[0,""]';
end $$;

create or replace function hunny.v_cinema(prev jsonb,doc jsonb,cmd text,k int,day0 int)
returns jsonb language plpgsql immutable set search_path='' as $$
declare a int:=coalesce((prev->>'cloth')::int,0); b int:=coalesce((prev->>'focus')::int,0);
begin
  if cmd<>'' or jsonb_typeof(doc) is distinct from 'object' or doc-array['v','cloth','focus']::text[]<>'{}'
    or not hunny.vint(doc->'cloth',0,2) or not hunny.vint(doc->'focus',0,3) or (a=2 and b=2)
    or not (((doc->>'cloth')::int=(a+1)%3 and (doc->>'focus')::int=b)
      or ((doc->>'cloth')::int=a and (doc->>'focus')::int=(b+1)%4)) then return null; end if;
  return '[0,""]';
end $$;

create or replace function hunny.v_snacks(prev jsonb,doc jsonb,cmd text,k int,day0 int)
returns jsonb language plpgsql immutable set search_path='' as $$
declare
  old jsonb:=coalesce(prev,'{"v":0,"partner":-1,"left":0,"where":-1,"made":0,"served":0,"runs":0,"fans":0,"pose":[]}'::jsonb);
  craft int:=(doc->>'partner')::int; stock int:=(doc->>'left')::int; queue int:=(doc->>'where')::int;
  place int:=(old->>'where')::int; count0 int:=(old->>'served')::int; n int:=(old->>'left')::int;
  order0 int:=((old->>'partner')::int + count0 + place)%3;
begin
  if jsonb_typeof(doc) is distinct from 'object' or doc-array['v','partner','left','where','made','served','runs','fans','pose']::text[]<>'{}'
    or not hunny.vint(doc->'partner',-1,1) or not hunny.vint(doc->'left',0,3)
    or not hunny.vint(doc->'where',-1,3) or not hunny.vint(doc->'made',0,1)
    or not hunny.vint(doc->'served',0,3000000) or not hunny.vint(doc->'runs',0,1000000) or not hunny.vint(doc->'fans',0,4095)
    or (doc->>'served')::int+stock<>(doc->>'runs')::int*3 then return null; end if;
  if craft<0 then
    if stock<>0 or queue>=0 or doc->>'made'<>'0' or doc->'pose' is distinct from '[]' then return null; end if;
  elsif stock<=0 or not hunny.vrow(doc->'pose',array[[-228000,228000],[-600,39600],[-150000,150000],[-3142,3142],[-3142,3142],[-3142,3142]])
    or (queue<0 and doc->>'made'<>'0') then return null; end if;
  if cmd='' then
    if old-array['v','pose','where','made']::text[]<>doc-array['v','pose','where','made']::text[]
      or (place>=0 and queue>=0 and place<>queue)
      or (old->>'made'='1' and doc->>'made'<>'1')
      or (place<0 and doc->>'made'='1') then return null; end if;
    return '[0,""]';
  elsif cmd='snacks.hire' and k is not null and k between 0 and 1 and n=0 and stock=3 and craft=k and queue=-1
    and (doc->>'served')::int=count0 and doc->'fans'=old->'fans' then
    return jsonb_build_array(-30,'간식차 · 재료 세 묶음');
  elsif cmd='snacks.sell' and k=order0 and place>=0 and old->>'made'='1' and n=stock+1
    and doc->>'made'='0' and (doc->>'served')::int=count0+1
    and (doc->>'fans')::int=((old->>'fans')::int|(1<<(3*place+k)))
    and (stock=0 or (queue=place and doc->'partner'=old->'partner' and doc->'pose'=old->'pose')) then
    return jsonb_build_array((array[45,39,56])[k+1],(array['간식차 · 노릇한 호떡','간식차 · 과일 소다','간식차 · 포켓 샌드위치'])[k+1]);
  end if;
  return null;
end $$;

create or replace function hunny.v_barge(prev jsonb,doc jsonb,cmd text,k int,day0 int)
returns jsonb language plpgsql immutable set search_path='' as $$
declare
  old int:=coalesce((prev->>'job')::int,-1); id int:=(doc->>'job')::int;
  wins int:=coalesce((prev->>'won')::int,0); runs0 int:=coalesce((prev->>'runs')::int,0);
begin
  if jsonb_typeof(doc) is distinct from 'object' or doc-array['v','job','won','runs','lit','port']::text[]<>'{}'
    or not hunny.vint(doc->'job',-1,2) or not hunny.vint(doc->'won',0,7)
    or not hunny.vint(doc->'runs',0,9999999) or not hunny.vint(doc->'lit',0,1) or not hunny.vint(doc->'port',0,1)
    or (doc->>'lit'='1' and (id<>2 or old<>2)) or (old>=0 and id>=0 and old<>id) then return null; end if;
  if cmd='' then
    if (doc->>'won')::int<>wins or (doc->>'runs')::int<>runs0 then return null; end if;
    return '[0,""]';
  end if;
  if cmd<>'barge.deliver' or k is null or old<>k or old not between 0 and 2 or id<>-1 or (old=2 and prev->>'lit'<>'1')
    or (doc->>'runs')::int<>runs0+1 or (doc->>'won')::int<>(wins|(1<<old)) or prev->'port'<>doc->'port' then return null; end if;
  return jsonb_build_array((array[392,457,436])[k+1],(array['매표소 간판 인양','떠내려간 가판대','야간 등부표 수리'])[k+1]);
end $$;

create or replace function hunny.v_rail(prev jsonb,doc jsonb,cmd text,k int,day0 int)
returns jsonb language plpgsql immutable set search_path='' as $$
declare a int:=coalesce((prev->>'switch0')::int,0); b int:=coalesce((prev->>'bar')::int,0); c int:=coalesce((prev->>'jack')::int,0);
  x int:=(doc->>'switch0')::int; y int:=(doc->>'bar')::int; z int:=(doc->>'jack')::int;
begin
  if cmd<>'' or jsonb_typeof(doc) is distinct from 'object' or doc-array['v','switch0','bar','jack']::text[]<>'{}'
    or not hunny.vint(doc->'switch0',0,2) or not hunny.vint(doc->'bar',0,3) or not hunny.vint(doc->'jack',0,3)
    or not ((x=a+1 and y=b and z=c) or (x=a and z=c and (b&y)=b and (b#y) in (1,2))
    or (x=a and y=b and (c&z)=c and (c#z) in (1,2))) then return null; end if;
  return '[0,""]';
end $$;

create or replace function hunny.v_carriage(prev jsonb,doc jsonb,cmd text,k int,day0 int)
returns jsonb language plpgsql immutable set search_path='' as $$
declare
  a jsonb; box0 jsonb; j int; x int; z int; w int; h int; edge int;
  width0 int[]:=array[92,55,136,28,84,38,60,32,73,76,75,118];
  depth0 int[]:=array[174,58,67,28,50,43,45,23,65,56,73,58];
  occupied jsonb:='[[0,0,95,1170],[-120,0,145,224],[-122,-344,149,485],[121,-441,148,286],[0,490,380,211]]';
begin
  if cmd<>'' or jsonb_typeof(doc) is distinct from 'object' or doc-array['v','kind','name','rows','at','bag']::text[]<>'{}'
    or not hunny.vint(doc->'kind',0,2) or not hunny.vint(doc->'at',0,1) or not hunny.vint(doc->'bag',-1,2)
    or not hunny.v_label(doc->'name',10) or jsonb_typeof(doc->'rows') is distinct from 'array'
    or jsonb_array_length(doc->'rows')>16 then return null; end if;
  for a in select * from jsonb_array_elements(doc->'rows') loop
    if not hunny.vrow(a,array[[0,11],[-187,187],[-585,585],[0,3],[0,1]]) then return null; end if;
    j:=(a->>0)::int+1; x:=(a->>1)::int; z:=(a->>2)::int;
    w:=width0[j]; h:=depth0[j];
    if (a->>3)::int%2=1 then edge:=w; w:=h; h:=edge; end if;
    if abs(x)*2+w>374 or abs(z)*2+h>1170 then return null; end if;
    for box0 in select * from jsonb_array_elements(occupied) loop
      if abs(x-(box0->>0)::int)*2<w+(box0->>2)::int and abs(z-(box0->>1)::int)*2<h+(box0->>3)::int then return null; end if;
    end loop;
    occupied:=occupied||jsonb_build_array(jsonb_build_array(x,z,w,h));
  end loop;
  return '[0,""]';
end $$;

create or replace function hunny.v_journey(prev jsonb,doc jsonb,cmd text,k int,day0 int,life0 jsonb)
returns jsonb language plpgsql immutable set search_path='' as $$
declare
  default_doc jsonb:='{"name":"바람골","mode":0,"live":0,"day":0,"from":0,"trips":[0,0,0,0],"first":-1,"ticket":"","served":0,"orders":[9,10,11],"memory":0,"hurt":0}';
  a jsonb:=coalesce(prev-'v',default_doc); b jsonb:=doc-'v';
  m int:=(a->>'mode')::int; live0 boolean:=a->>'live'='1'; meals int:=(a->>'served')::int;
  old_trips int:=(a->'trips'->>m)::int; i int; after_run jsonb;
  dock int:=coalesce((life0#>>'{carriage,at}')::int,0);
  at0 int:=(a->>'from')::int; chosen int; people int:=coalesce((life0#>>'{snacks,fans}')::int,0);
begin
  if not coalesce((life0->'rail') @> '{"switch0":2,"bar":3,"jack":3}'::jsonb,false)
    or jsonb_typeof(b) is distinct from 'object' or not b ?& array['name','mode','live','day','from','trips','first','ticket','served','orders','memory','hurt']
    or not hunny.v_label(b->'name',10) or not hunny.vint(b->'mode',0,3)
    or not hunny.vint(b->'live',0,1) or not hunny.vint(b->'day',0,3649999)
    or not hunny.vint(b->'from',0,1) or not hunny.vint(b->'memory',0,63)
    or not hunny.vint(b->'first',-1,3649999) or not hunny.vint(b->'hurt',0,2) or not hunny.vint(b->'served',0,3)
    or not hunny.vrow(b->'trips',array[[0,1],[0,9999999],[0,9999999],[0,9999999]])
    or not hunny.vrow(b->'orders',array[[0,11],[0,11],[0,11]]) then return null; end if;
  if not live0 then
    if cmd<>'' then return null; end if;
    if b->>'live'='1' then
      if b-array['day','from','served','hurt','orders','memory','live']::text[]<>a-array['day','from','served','hurt','orders','memory','live']::text[]
        or (b->>'day')::int<>day0 or (b->>'from')::int<>dock or b->>'served'<>'0' or b->>'hurt'<>'0' then return null; end if;
      for i in 0..2 loop
        chosen:=case when (people&(1<<(9+i)))<>0 then 9+i when (people&(1<<(6+i)))<>0 then 6+i
          when (people&(1<<(3+i)))<>0 then 3+i when (people&(1<<i))<>0 then i else 9+i end;
        if (b->'orders'->>i)::int<>chosen then return null; end if;
      end loop;
    elsif b-'name'=a-'name' and b->'name'<>a->'name' then null;
    elsif (a->>'first')::int>=0 and b->>'mode'<>'0' and b->'mode'<>a->'mode'
      and b-array['mode','served','hurt']::text[]=a-array['mode','served','hurt']::text[] and b->>'served'='0' and b->>'hurt'='0' then null;
    else return null; end if;
    return '[0,""]';
  end if;
  if cmd='journey.meal' and m=2 and at0=dock and meals<3 and k is not null and k=(old_trips+meals)%3
    and b=jsonb_set(a,'{served}',to_jsonb(meals+1)) then
    return jsonb_build_array((array[45,39,56])[k+1],(array['장터 열차 · 노릇한 호떡','장터 열차 · 과일 소다','장터 열차 · 포켓 샌드위치'])[k+1]);
  end if;
  if m=3 and at0=dock and cmd='' and b-'hurt'=a-'hurt' and b->'hurt'<>a->'hurt' then return '[0,""]'; end if;
  if cmd='' and b=a||'{"live":0}'::jsonb then return '[0,""]'; end if;
  if at0=dock then return null; end if;
  after_run:=jsonb_set(a,array['trips',m::text],to_jsonb(old_trips+1))||'{"live":0}'::jsonb;
  if m=0 then
    if a->>'first'<>'-1' or old_trips<>0 then return null; end if;
    after_run:=after_run||jsonb_build_object('mode',1,'ticket',a->'name','first',a->'day');
  end if;
  if b<>after_run then return null; end if;
  if cmd='' then return '[0,""]'; end if;
  if m=3 and cmd='journey.mail' and k in (0,1) and k=(a->>'hurt')::int then
    return jsonb_build_array((array[235,135])[k+1],(array['별빛 우편 · 안전 도착','별빛 우편 · 포장 손상'])[k+1]);
  end if;
  return null;
end $$;

create or replace function hunny.valley_trade(before0 jsonb, after0 jsonb, ev jsonb)
returns jsonb language plpgsql stable set search_path='' as $$
declare op text:=coalesce(ev->>'kind','save'); cmd text:=''; k int; section0 text;
  day0 int:=floor(coalesce((after0->'village_seconds')::numeric,0)/2400);
  prev jsonb; doc jsonb; deal jsonb;
  manifest jsonb:=before0->'life';
  car0 jsonb:=coalesce(manifest->'carriage','{"v":0,"kind":1,"name":"바람 한 칸","rows":[],"at":0,"bag":-1}'::jsonb);
  arriving boolean:=false;
begin
  if op='valley' then
    if jsonb_typeof(ev->'cmd') is distinct from 'string' or not hunny.vint(ev->'id',0,2147483647)
      or (ev->>'cmd')!~ '^[a-z]{1,16}\.[a-z]{1,20}$' then return null; end if;
    cmd:=ev->>'cmd'; k:=(ev->'id')::int;
  end if;
  foreach section0 in array array['finds','axles','campers','shops','rescue','trails','studio','routes','commons','heirloom','works','film','cinema','snacks','barge','rail','carriage','journey'] loop
    prev:=before0->'life'->section0; doc:=after0->'life'->section0;
    -- Switching platforms with passengers and closing the same trip must
    -- succeed or roll back together. All other writes stay single-section.
    if section0='carriage' and prev is distinct from doc and manifest#>>'{journey,live}'='1' and car0->'at' is distinct from doc->'at' then
      if op not in ('save','valley') or deal is not null or doc is null or not hunny.vint(doc->'v',1,2147483647)
        or (doc->>'v')::int<>(car0->>'v')::int+1 or doc-'v'-'at'<>car0-'v'-'at'
        or car0->'at' is distinct from manifest#>'{journey,from}' or hunny.v_carriage(prev,doc,'',0,day0) is null
        or after0#>>'{life,journey,live}' is distinct from '0'
        or after0#>'{life,journey,trips}' is not distinct from manifest#>'{journey,trips}' then return null; end if;
      arriving:=true;
      manifest:=jsonb_set(manifest,'{carriage}',doc);
      continue;
    end if;
    if op='job' and section0='routes' then
      k:=(ev->'id')::int;
      if prev is not distinct from doc and exists(
        select 1 from jsonb_array_elements(prev->'runs') r where r->0=to_jsonb(k)
      ) then return null; end if;
    end if;
    if prev is not distinct from doc then continue; end if;
    if (op not in ('save','valley') and not (op='job' and section0='routes')) or deal is not null or doc is null
      or not hunny.vint(doc->'v',1,2147483647) or (doc->'v')::int<>coalesce((prev->'v')::int,0)+1
      or (op='valley' and split_part(cmd,'.',1)<>section0) then return null; end if;
    case section0
      when 'finds' then deal:=hunny.v_finds(prev,doc,cmd,k,day0);
      when 'heirloom' then deal:=hunny.v_heirloom(prev,doc,cmd,k,day0);
      when 'works' then deal:=hunny.v_works(prev,doc,cmd,k,day0);
      when 'film' then deal:=hunny.v_film(prev,doc,cmd,k,day0);
      when 'cinema' then deal:=hunny.v_cinema(prev,doc,cmd,k,day0);
      when 'snacks' then deal:=hunny.v_snacks(prev,doc,cmd,k,day0);
      when 'barge' then deal:=hunny.v_barge(prev,doc,cmd,k,day0);
      when 'rail' then deal:=hunny.v_rail(prev,doc,cmd,k,day0);
      when 'carriage' then
        if not coalesce((before0->'life'->'rail') @> '{"switch0":2,"bar":3,"jack":3}'::jsonb,false) then return null; end if;
        deal:=hunny.v_carriage(prev,doc,cmd,k,day0);
      when 'journey' then deal:=hunny.v_journey(prev,doc,cmd,k,day0,manifest);
      when 'commons' then deal:=hunny.v_commons(prev,doc,cmd,k,day0);
      when 'routes' then
        if op='valley' then return null; end if;
        deal:=hunny.v_routes(prev,doc,case when op='job' then 'routes.retire' else cmd end,k,day0);
      when 'studio' then deal:=hunny.v_studio(prev,doc,cmd,k,day0);
      when 'trails' then deal:=hunny.v_trails(prev,doc,cmd,k,day0);
      when 'rescue' then deal:=hunny.v_rescue(prev,doc,cmd,k,day0);
      when 'shops' then deal:=hunny.v_shops(prev,doc,cmd,k,day0);
      when 'campers' then deal:=hunny.v_campers(prev,doc,cmd,k,day0);
      when 'axles' then deal:=hunny.v_axles(doc,cmd);
      else return null;
    end case;
    if deal is null then return null; end if;
  end loop;
  if (after0#>'{life,finds}') is distinct from (before0#>'{life,finds}') then
    if (select count(*) from jsonb_array_elements(after0#>'{life,finds,rows}') r where (r->0)::int=5) >
        coalesce((after0#>'{life,shops,stores,1,0}')::int,0) then return null; end if;
    if cmd='finds.counter' and coalesce(after0#>'{life,shops,stores,1,10}','0'::jsonb)<>'1'::jsonb then return null; end if;
  end if;
  if (op='valley' or arriving) and deal is null then return null; end if;
  return coalesce(deal,'[0,""]'::jsonb);
exception when data_exception then return null;
end $$;

create or replace function hunny.town_life(before0 jsonb, after0 jsonb, op text, k int)
returns boolean language plpgsql set search_path='' as $$
declare z jsonb:='[0,0,0,0,0,0,0,0,0,0]'; expected jsonb; last0 int;
begin
  if after0 is null then return before0 is null and op<>'help'; end if;
  if jsonb_typeof(after0)<>'object' or octet_length(after0::text)>175000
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
  -- First conversion includes the road chassis. The matching purchase
  -- and the only legal 0 -> 1 shell transition are priced in valley_trade.
  if op='valley' and old0#>'{life,campers}' is distinct from next0#>'{life,campers}'
     and coalesce((old0#>>'{life,campers,owned}')::int,0)=0
     and (next0#>>'{life,campers,owned}')::int>0 then
    oldkeys:=oldkeys|4;
  end if;
  -- The transition check admits one specific key at a time and
  -- requires the matching switch to be on before this transaction.
  if op='valley' and k in (0,1)
     and (next0#>>'{life,trails,keys}')::int-coalesce((old0#>>'{life,trails,keys}')::int,0)=(1<<k) then
    oldkeys:=oldkeys|(1<<(8-k));
  end if;
  if newkeys is distinct from oldkeys or (next0#>'{garage,0}') is distinct from to_jsonb(oldkeys) then return false; end if;
  if coalesce((next0#>'{life,campers,bay}')::int,-1)>=0 and
      next0->'garage'->(1+(next0#>'{life,campers,bay}')::int) is distinct from '2'::jsonb then return false; end if;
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
  if op not in ('save','begin','job','fair','item','piece','wing','town','vehicle','fuel','rescue','help','motor','register','valley') then return '{"error":"invalid"}'; end if;
  if op not in ('save','help','motor','register','valley') then
    select * into rate from hunny.prices where category=(case when op='begin' then 'job' when op='rescue' then 'fuel' else op end) and code=k;
    if not found then return '{"error":"price"}'; end if;
  end if;
  if op in ('motor','register') then
    if (op='register') is distinct from (p_event->>'cmd'='keep') then return '{"error":"market"}'; end if;
    deal:=hunny.used_motor(t.state#>'{life,market}',p_state#>'{life,market}',p_event->>'cmd',k);
    if deal is null then return '{"error":"market"}'; end if;
  elsif (t.state#>'{life,market}') is distinct from (p_state#>'{life,market}') then return '{"error":"market"}';
  end if;
  receipt:=hunny.valley_trade(t.state,p_state,p_event);
  if receipt is null then return '{"error":"valley"}'; end if;
  if op='valley' then deal:=receipt; end if;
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
  elsif op in ('motor','register','valley') then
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
