-- Exercise this inside a disposable local database. No deployed data is needed.
begin;
do $exercise$
declare
  alice uuid := gen_random_uuid(); bob uuid := gen_random_uuid();
  a text := hunny.random_key(); b text := hunny.random_key();
  photo uuid := gen_random_uuid(); rev int; tag jsonb; result jsonb; req jsonb;
  legacy jsonb := '{"job":"함께 여행","date":"2028-02-29 13:07:40","unix":1,"memo":"강가","frame":"햇살","captured_at":"2028-02-29 13:07:40","captured_unix":1}';
  img text := 'UklGRiIAAABXRUJQVlA4IBYAAAAwAQCdASoBAAEAAUAmJaQAA3AA/v89WAAAAA==';
begin
  insert into hunny.players(id,handle,verifier) values(alice,'test-'||alice,'offline'),(bob,'test-'||bob,'offline');
  insert into hunny.sessions(proof,player,expires) values
    (hunny.hash(a),alice,now()+interval '1 hour'),(hunny.hash(b),bob,now()+interval '1 hour');
  -- Retry a capture without charging twice or allowing a payload replacement.
  tag := legacy || '{"location":"마을 광장","season":2,"sticker":2,"favorite":false}';
  if public.ch_album(a,'capture',photo,tag,null,img) is distinct from '{"version":1}'::jsonb or
     public.ch_album(a,'capture',photo,legacy,null,img) is distinct from '{"version":1}'::jsonb then
    raise exception 'capture failed';
  end if;
  result := public.ch_album(a,'index');
  if result->'stars' is distinct from '[]'::jsonb or result->'ids' is distinct from jsonb_build_array(photo) then
    raise exception 'list mismatch';
  end if;
  -- Account B cannot see or alter A's photo even with its UUID.
  if public.ch_album(b,'fetch',photo)->>'error' is distinct from 'missing' or
     public.ch_album(b,'edit',photo,legacy,1)->>'error' is distinct from 'changed' then raise exception 'ownership'; end if;
  foreach req in array array['{"favorite":1}'::jsonb,'{"sticker":1.5}','{"sticker":null}','{"sticker":5}','{"sticker":"3"}'] loop
    if public.ch_album(a,'edit',photo,legacy||req,1)->>'error' is distinct from 'invalid' then raise exception 'bad field accepted'; end if;
  end loop;
  result := public.ch_album(a,'edit',photo,legacy||'{"favorite":true,"sticker":4.0,"location":"변경"}',1);
  if result is distinct from '{"version":2}'::jsonb then raise exception 'save'; end if;
  if public.ch_album(a,'edit',photo,legacy,1)->>'error' is distinct from 'changed' then raise exception 'stale update'; end if;
  -- Legacy clients still update the date or memo without wiping the sticker.
  result := public.ch_album(a,'edit',photo,legacy||'{"memo":"비 온 뒤"}',2);
  if result is distinct from '{"version":3}'::jsonb then raise exception 'legacy edit'; end if;
  result := public.ch_album(a,'fetch',photo);
  if result->'info' is distinct from tag||'{"memo":"비 온 뒤","favorite":true,"sticker":4}' or
     result->>'image' is distinct from img or
     public.ch_album(a,'index')->'stars' is distinct from jsonb_build_array(photo) or
     public.ch_album(b,'index')->'stars' is distinct from '[]'::jsonb then raise exception 'photo lost'; end if;
  perform public.ch_album(a,'remove',photo,'{}',3);
  if public.ch_album(a,'index')->'stars' is distinct from '[]'::jsonb then raise exception 'stale star'; end if;
end $exercise$;
rollback;
