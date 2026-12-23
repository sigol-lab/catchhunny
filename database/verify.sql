-- Read-only post-deploy check. Run as the schema owner in the SQL editor.
-- No user identifiers, session proofs, save documents or images are returned.
with secured as (
  select relkind,relrowsecurity,
    has_table_privilege('anon',oid,'select,insert,update,delete') or
    has_table_privilege('authenticated',oid,'select,insert,update,delete') as direct_access
  from pg_class where relnamespace='hunny'::regnamespace and relkind in ('r','v')
), history as (
  select town,entry,balance, sum(change) over(partition by town order by entry) as expected
  from hunny.ledger
), drift as (
  select w.town
  from hunny.wallets w left join (
    select town,count(*) n,max(entry) last_n,sum(change) total from hunny.ledger group by town
  ) r on r.town=w.town
  where w.entries<>coalesce(r.n,0) or w.entries<>coalesce(r.last_n,0) or w.coins<>coalesce(r.total,0)
)
select
  (select count(*) from secured where relkind='r' and relrowsecurity) as rls_tables,
  (select count(*) from secured where relkind='v') as private_views,
  (select count(*) from secured where direct_access) as exposed_relations,
  (select count(*) from pg_proc where pronamespace='hunny'::regnamespace and
    (has_function_privilege('anon',oid,'execute') or has_function_privilege('authenticated',oid,'execute'))) as exposed_helpers,
  (select count(*) from pg_proc where pronamespace='public'::regnamespace and left(proname,3)='ch_'
    and prosecdef and has_function_privilege('anon',oid,'execute')) as game_rpc,
  (select count(*) from hunny.prices) as prices,
  (select count(*) from history where balance<>expected) as incorrect_ledger_rows,
  (select count(*) from drift) as unbalanced_wallets,
  (select count(*) from hunny.towns t where not exists(select 1 from hunny.wallets w where w.town=t.id)) as missing_wallets;
