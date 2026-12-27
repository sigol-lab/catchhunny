-- Run in an isolated test database. Every synthetic account is rolled back.
begin;
set local role anon;
do $test$
declare
  owner_token text;
  guest_token text;
  name0 text := 'look_'||left(replace(gen_random_uuid()::text,'-',''),12);
  result jsonb;
  old0 jsonb;
  slot int;
  candidate jsonb;
  v jsonb;
  full0 jsonb := '[11,7,11,7,7,12,12,12,12,12,12]';
  empty0 jsonb := '[0,0,0,0,0,0,0,0,0,0,0]';
begin
  owner_token := public.ch_account(name0,gen_random_uuid()::text,true)->>'token';
  guest_token := public.ch_account(name0||'b',gen_random_uuid()::text,true)->>'token';
  assert public.ch_album(owner_token,'index')->'automatic'='false';
  assert owner_token is not null and guest_token is not null and guest_token<>owner_token;
  assert public.ch_album('bad','outfit',null,full0,0)->>'error'='session';
  assert public.ch_album(owner_token,'controls',null,'{"wardrobe":75}')->>'ok'='true';
  assert public.ch_album(owner_token,'options',null,'{"theme":2,"automatic":false}')->>'ok'='true';
  old0 := public.ch_album(owner_token,'index');
  assert old0->'outfit'=empty0 and old0->>'outfit_revision'='0';
  assert public.ch_album(owner_token,'outfit',null,full0,null)->>'error'='invalid';
  assert public.ch_album(owner_token,'outfit',null,'{}',0)->>'error'='invalid';
  assert public.ch_album(owner_token,'outfit',null,'[]',0)->>'error'='invalid';
  assert public.ch_album(owner_token,'outfit',null,full0||'[0]'::jsonb,0)->>'error'='invalid';
  for slot in 0..10 loop
    for v in select jsonb_array_elements('[-1,0.5,2.00,false,{},[],"1",null,2147483648]') union all
             select to_jsonb(1+(full0->>slot)::int)
    loop
      candidate := jsonb_set(full0,array[slot::text],v);
      assert public.ch_album(owner_token,'outfit',null,candidate,0)->>'error'='invalid';
    end loop;
  end loop;
  result := public.ch_album(owner_token,'outfit',null,full0,0);
  assert result->>'ok'='true' and result->'outfit'=full0 and result->>'outfit_revision'='1';
  result := public.ch_album(owner_token,'outfit',null,empty0,0);
  assert result->>'error'='conflict' and result->'outfit'=full0 and result->>'outfit_revision'='1';
  result := public.ch_album(owner_token,'index');
  assert result->'outfit'=full0 and result->>'outfit_revision'='1';
  assert result-'outfit'-'outfit_revision'=old0-'outfit'-'outfit_revision';
  assert public.ch_album(guest_token,'index')->'outfit'=empty0;
  assert public.ch_album(owner_token,'controls',null,'{"left":66}')->>'ok'='true';
  assert public.ch_album(owner_token,'index')->'outfit'=full0;
  assert public.ch_album(owner_token,'outfit',null,empty0,1)->>'outfit_revision'='2';
  assert public.ch_album(owner_token,'index')->'outfit'=empty0;
  assert public.ch_album(owner_token,'index')->'closet'='[[],[],[],[],[],[]]';
  for slot in 0..5 loop
    result := public.ch_album(owner_token,'closet',null,jsonb_build_object('slot',slot,'look',full0),slot);
    assert result->>'ok'='true' and result->'closet'->slot=full0;
    assert public.ch_album(owner_token,'closet',null,jsonb_build_object('slot',slot,'look',empty0),slot)->>'error'='conflict';
    assert public.ch_album(guest_token,'index')->'closet'->slot='[]';
  end loop;
  for v in select jsonb_array_elements('[-1,0.5,2.00,false,{},[],"1",null,6,2147483648]') loop
    assert public.ch_album(owner_token,'closet',null,jsonb_build_object('slot',v,'look',full0),6)->>'error'='invalid';
    if v<>'6' then
      assert public.ch_album(owner_token,'closet',null,jsonb_build_object('slot',3,'look',jsonb_set(full0,'{1}',v)),6)->>'error'='invalid';
    end if;
  end loop;
  assert public.ch_album(owner_token,'closet',null,'{"slot":3,"look":[],"id":1}',6)->>'error'='invalid';
  assert public.ch_album(owner_token,'closet',null,'{"slot":3,"look":[]}',6)->>'closet_revision'='7';
  result := public.ch_album(owner_token,'index');
  assert result->'closet'->3='[]' and result->'outfit'=empty0 and result->>'outfit_revision'='2';
end $test$;
rollback;
select 'PASS outfit validation, per-account isolation, previous controls, concurrent changes, restore' as result;
