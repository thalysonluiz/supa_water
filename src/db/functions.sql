create
or replace function epoch_to_timestamp(epoch text) returns timestamp with time zone as $ $ begin return timestamp with time zone 'epoch' + ((epoch :: bigint) / 1000) * interval '1 second';

end;

$ $ language plpgsql;

create
or replace function timestamp_to_epoch(ts timestamp with time zone) returns bigint as $ $ begin return (
  extract(
    epoch
    from
      ts
  ) * 1000
) :: bigint;

end;

$ $ language plpgsql;

create
or replace function create_account(
  id uuid,
  user_id uuid,
  name text,
  cap float4,
  tap float4,
  created_at timestamp with time zone,
  updated_at timestamp with time zone
) returns uuid as $ $ declare new_id uuid;

begin
insert into
  accounts (
    id,
    name,
    user_id,
    cap,
    tap,
    created_at,
    updated_at
  )
values
  (
    id,
    name,
    user_id,
    cap,
    tap,
    created_at,
    updated_at
  ) returning id into new_id;

return new_id;

end;

$ $ language plpgsql;

create
or replace function push(changes jsonb) returns void as $ $ declare new_account jsonb;

declare updated_account jsonb;

begin -- create accounts
for new_account in
select
  jsonb_array_elements((changes -> 'accounts' -> 'created')) loop perform create_account(
    (new_account ->> 'id') :: uuid,
    (new_account ->> 'user_id') :: uuid,
    (new_account ->> 'name'),
    (new_account ->> 'cap') :: float4,
    (new_account ->> 'tap') :: float4,
    epoch_to_timestamp(new_account ->> 'created_at'),
    epoch_to_timestamp(new_account ->> 'updated_at')
  );

end loop;

-- delete profiles
with changes_data as (
  select
    jsonb_array_elements_text(changes -> 'profiles' -> 'deleted') :: uuid as deleted
) -- update profiles
update
  profiles
set
  deleted_at = now(),
  last_modified_at = now()
from
  changes_data
where
  profiles.id = changes_data.deleted;

end;

$ $ language plpgsql;

create
or replace function pull(last_pulled_at bigint default 0) returns jsonb as $ $ declare _ts timestamp with time zone;

_accounts jsonb;

_profiles jsonb;

begin -- timestamp
_ts := to_timestamp(last_pulled_at / 1000);

--- accounts
select
  jsonb_build_object(
    'created',
    '[]' :: jsonb,
    'updated',
    coalesce(
      jsonb_agg(
        jsonb_build_object(
          'id',
          t.id,
          'user_id',
          t.user_id,
          'name',
          t.name,
          'cap',
          t.cap,
          'tap',
          t.tap,
          'created_at',
          timestamp_to_epoch(t.created_at),
          'updated_at',
          timestamp_to_epoch(t.updated_at)
        )
      ) filter (
        where
          t.deleted_at is null
          and t.last_modified_at > _ts
      ),
      '[]' :: jsonb
    ),
    'deleted',
    coalesce(
      jsonb_agg(to_jsonb(t.id)) filter (
        where
          t.deleted_at is not null
          and t.last_modified_at > _ts
      ),
      '[]' :: jsonb
    )
  ) into _accounts
from
  accounts as t
where
  t.user_id = auth.uid();

--- profiles
select
  jsonb_build_object(
    'created',
    '[]' :: jsonb,
    'updated',
    coalesce(
      jsonb_agg(
        jsonb_build_object(
          'id',
          t.id,
          'name',
          t.name,
          'website',
          t.website,
          'created_at',
          timestamp_to_epoch(t.created_at),
          'updated_at',
          timestamp_to_epoch(t.updated_at)
        )
      ) filter (
        where
          t.deleted_at is null
          and t.last_modified_at > _ts
      ),
      '[]' :: jsonb
    ),
    'deleted',
    coalesce(
      jsonb_agg(to_jsonb(t.id)) filter (
        where
          t.deleted_at is not null
          and t.last_modified_at > _ts
      ),
      '[]' :: jsonb
    )
  ) into _profiles
from
  sync_profiles_view t;

return jsonb_build_object(
  'changes',
  jsonb_build_object('accounts', _accounts, 'profiles', _profiles),
  'timestamp',
  timestamp_to_epoch(now())
);

end;

$ $ language plpgsql;

---- CREATE VIEW
create view accounts_view as
select
  accounts.id,
  accounts.created_at,
  accounts.updated_at,
  accounts.user_id,
  accounts.name,
  accounts.cap,
  accounts.tap
from
  accounts
group by
  accounts.id;

---- Sync View
create view sync_accounts_view as -- user's own accounts
select
  *
from
  accounts_view
where
  user_id = auth.uid() -- recently updated accounts