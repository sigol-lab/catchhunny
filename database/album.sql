-- Private album. Only a game's newly rendered photos can be sent by the UI.
-- Store a single compressed source. Reframing or editing a memo costs no copy.
create table if not exists hunny.memories (
  owner_id uuid not null references hunny.players on delete cascade,
  picture uuid not null, info jsonb not null,
  source_image bytea not null check(octet_length(source_image) between 24 and 2097152),
  revision int not null default 1,
  captured timestamptz not null default clock_timestamp(),
  primary key(owner_id,picture)
);
create index if not exists ch_photo_order on hunny.memories(owner_id,captured desc);
create table if not exists hunny.preferences (
  owner_id uuid primary key references hunny.players on delete cascade,
  theme int not null default 0 check(theme between 0 and 2),
  automatic boolean not null default true,
  display_picture uuid,
  foreign key(owner_id,display_picture) references hunny.memories(owner_id,picture) on delete set null (display_picture)
);
-- Existing players retain their keys until they explicitly change them.
alter table hunny.preferences add column if not exists controls jsonb not null default '{}';
-- One independently versioned outfit per player. This migration leaves
-- earlier controls, pictures, shared towns and wallet entries untouched.
alter table hunny.preferences add column if not exists outfit jsonb not null
  default '[0,0,0,0,0,0,0,0,0,0,0]'::jsonb;
alter table hunny.preferences add column if not exists outfit_revision integer not null default 0;
alter table hunny.memories enable row level security;
alter table hunny.preferences enable row level security;
revoke all on hunny.memories,hunny.preferences from public,anon,authenticated;

create or replace function public.ch_album(p_token text, p_action text, p_id uuid default null,
  p_info jsonb default '{}', p_version int default null, p_image text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
  who uuid:=hunny.player(p_token); pref hunny.preferences;
  pic hunny.memories; bytes0 bytea; photo_list jsonb; total bigint; ver int;
begin
  if who is null then return '{"error":"session"}'; end if;
  insert into hunny.preferences(owner_id) values(who) on conflict(owner_id) do nothing;
  if p_action='index' then
    select * into pref from hunny.preferences where owner_id=who;
    select coalesce(jsonb_agg(picture order by captured desc),'[]'),coalesce(sum(octet_length(source_image)),0)
      into photo_list,total from hunny.memories where owner_id=who;
    return jsonb_build_object('ids',photo_list,'theme',pref.theme,'automatic',pref.automatic,
      'picture',pref.display_picture,'used',total,'controls',pref.controls,
      'outfit',pref.outfit,'outfit_revision',pref.outfit_revision);
  end if;
  if p_action='outfit' then
    -- Five catalog positions, their five dye IDs and the hood colour.
    -- No seat number, owner ID, price, file name or user-supplied labels.
    if p_version is null or p_version<0 or jsonb_typeof(p_info) is distinct from 'array'
        or octet_length(p_info::text)>64 then return '{"error":"invalid"}'; end if;
    if jsonb_array_length(p_info)<>11 or exists(
      select 1 from jsonb_array_elements(p_info) with ordinality v(val,slot)
      where jsonb_typeof(v.val)<>'number' or v.val::text !~ '^(0|[1-9]|1[0-2])$'
        or v.val>to_jsonb(case when slot in (1,3) then 11 when slot<=5 then 7 else 12 end)
    ) then return '{"error":"invalid"}'; end if;
    update hunny.preferences set outfit=p_info,outfit_revision=outfit_revision+1
      where owner_id=who and outfit_revision=p_version returning * into pref;
    if not found then
      select * into pref from hunny.preferences where owner_id=who;
      return jsonb_build_object('error','conflict','outfit',pref.outfit,'outfit_revision',pref.outfit_revision);
    end if;
    return jsonb_build_object('ok',true,'outfit',pref.outfit,'outfit_revision',pref.outfit_revision);
  end if;
  if p_action='controls' then
    -- Only sparse overrides. Never accept labels, paths or input scripts.
    if jsonb_typeof(p_info) is distinct from 'object' or octet_length(p_info::text)>1400 then
      return '{"error":"invalid"}';
    end if;
    if exists(select 1 from jsonb_each(p_info) v
      where v.key not in ('forward','backward','left','right','sprint','jump','view','center',
        'use','ride','strap','punch','pull','pet','liftpet','pose','map','town','route',
        'build','book','recover','photo','album','sound','wardrobe')
        or jsonb_typeof(v.value)<>'number' or v.value::text !~ '^[1-9][0-9]{0,6}$')
      or (select count(*)<>count(distinct value) from jsonb_each(p_info)) then
      return '{"error":"invalid"}';
    end if;
    update hunny.preferences set controls=p_info where owner_id=who;
    return '{"ok":true}';
  end if;
  if p_action='options' then
    if (p_info->'theme')::int not between 0 and 2 or jsonb_typeof(p_info->'automatic') is distinct from 'boolean'
        or not p_info?'theme' then return '{"error":"invalid"}'; end if;
    update hunny.preferences set theme=(p_info->'theme')::int, automatic=(p_info->'automatic')::boolean where owner_id=who;
    return '{"ok":true}';
  end if;
  if p_id is null then return '{"error":"invalid"}'; end if;
  if p_action='fetch' then
    select * into pic from hunny.memories where owner_id=who and picture=p_id;
    if not found then return '{"error":"missing"}'; end if;
    return jsonb_build_object('info',pic.info,'version',pic.revision,
      'image',replace(encode(pic.source_image,'base64'),chr(10),''));
  end if;
  if p_action='display' then
    if not exists(select 1 from hunny.memories where owner_id=who and picture=p_id) then return '{"error":"missing"}'; end if;
    update hunny.preferences set display_picture=p_id where owner_id=who;
    return '{"ok":true}';
  end if;
  if p_action='remove' then
    delete from hunny.memories where owner_id=who and picture=p_id and revision=p_version;
    if not found then return '{"error":"changed"}'; end if;
    return '{"ok":true}';
  end if;
  if p_action not in ('capture','edit') or p_action is null or p_info is null
      or jsonb_typeof(p_info)<>'object' or octet_length(p_info::text)>1800
      or not p_info ?& array['date','unix','memo','frame','job','captured_at','captured_unix']
      or jsonb_typeof(p_info->'memo')<>'string' or jsonb_typeof(p_info->'job')<>'string'
      or char_length(p_info->>'memo')>40 or char_length(p_info->>'job')>64
      or jsonb_typeof(p_info->'frame')<>'string' or jsonb_typeof(p_info->'date')<>'string'
      or (p_info->>'date')!~'^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
      or jsonb_typeof(p_info->'unix')<>'number' then return '{"error":"invalid"}'; end if;
  if p_action='capture' then
    if p_image is null or octet_length(p_image)>2796210 then return '{"error":"size"}'; end if;
    perform 1 from hunny.preferences where owner_id=who for update;
    select revision into ver from hunny.memories where owner_id=who and picture=p_id;
    if found then return jsonb_build_object('version',ver); end if;
    if hunny.limited('photo:'||who,36,interval '1 minute') then return '{"error":"rate"}'; end if;
    bytes0:=decode(p_image,'base64');
    if substring(bytes0 from 1 for 4)<>decode('52494646','hex')
      or substring(bytes0 from 9 for 4)<>decode('57454250','hex') then return '{"error":"image"}'; end if;
    select coalesce(sum(octet_length(source_image)),0) into total from hunny.memories where owner_id=who;
    if total+octet_length(bytes0)>67108864 then return '{"error":"space"}'; end if;
    insert into hunny.memories(owner_id,picture,info,source_image)
      values(who,p_id,p_info,bytes0) returning revision into ver;
  else
    update hunny.memories set info=info||jsonb_build_object('date',p_info->'date',
      'unix',p_info->'unix','memo',p_info->'memo'), revision=revision+1
      where owner_id=who and picture=p_id and revision=p_version returning revision into ver;
    if not found then return '{"error":"changed"}'; end if;
  end if;
  return jsonb_build_object('version',ver);
exception when data_exception or integrity_constraint_violation then return '{"error":"invalid"}';
end $$;
revoke all on function public.ch_album(text,text,uuid,jsonb,int,text) from public,anon,authenticated;
grant execute on function public.ch_album(text,text,uuid,jsonb,int,text) to anon;
notify pgrst,'reload schema';
