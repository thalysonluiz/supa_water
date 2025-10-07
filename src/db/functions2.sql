-- Utilitários para conversão de epoch
CREATE
OR REPLACE FUNCTION epoch_to_timestamp(epoch TEXT) RETURNS TIMESTAMP WITH TIME ZONE AS $ $ BEGIN RETURN TIMESTAMP WITH TIME ZONE 'epoch' + ((epoch :: BIGINT) / 1000) * INTERVAL '1 second';

END;

$ $ LANGUAGE plpgsql;

CREATE
OR REPLACE FUNCTION timestamp_to_epoch(ts TIMESTAMP WITH TIME ZONE) RETURNS BIGINT AS $ $ BEGIN RETURN (
  EXTRACT(
    EPOCH
    FROM
      ts
  ) * 1000
) :: BIGINT;

END;

$ $ LANGUAGE plpgsql;

-- Função para criar uma conta
CREATE
OR REPLACE FUNCTION create_account(
  _id UUID,
  _user_id UUID,
  _name TEXT,
  _cap FLOAT4,
  _tap FLOAT4,
  _created_at TIMESTAMP WITH TIME ZONE,
  _updated_at TIMESTAMP WITH TIME ZONE
) RETURNS UUID AS $ $ DECLARE new_id UUID;

BEGIN
INSERT INTO
  accounts (
    id,
    user_id,
    name,
    cap,
    tap,
    created_at,
    updated_at
  )
VALUES
  (
    _id,
    _user_id,
    _name,
    _cap,
    _tap,
    _created_at,
    _updated_at
  ) RETURNING id INTO new_id;

RETURN new_id;

END;

$ $ LANGUAGE plpgsql;

create
or replace function update_account(
  _id UUID,
  _user_id UUID,
  _name TEXT,
  _cap FLOAT4,
  _tap FLOAT4,
  _updated_at TIMESTAMP WITH TIME ZONE
) RETURNS UUID AS $ $ DECLARE updated_id UUID;

BEGIN
UPDATE
  accounts
SET
  user_id = _user_id,
  name = _name,
  cap = _cap,
  tap = _tap,
  updated_at = _updated_at
WHERE
  id = _id RETURNING id INTO updated_id;

RETURN updated_id;

END;

$ $ LANGUAGE plpgsql;

-- Função para criar uma alocação
CREATE
OR REPLACE FUNCTION create_allocation(
  _id UUID,
  _user_id UUID,
  _income FLOAT4,
  _created_at TIMESTAMP WITH TIME ZONE,
  _updated_at TIMESTAMP WITH TIME ZONE
) RETURNS UUID AS $ $ DECLARE new_id UUID;

BEGIN
INSERT INTO
  allocations (id, user_id, income, created_at, updated_at)
VALUES
  (_id, _user_id, _income, _created_at, _updated_at) RETURNING id INTO new_id;

RETURN new_id;

END;

$ $ LANGUAGE plpgsql;

-- Função para criar uma alocação de conta
CREATE
OR REPLACE FUNCTION create_account_allocation(
  _id UUID,
  _user_id UUID,
  _account_id UUID,
  _allocation_id UUID,
  _cap FLOAT4,
  _amount FLOAT4,
  _created_at TIMESTAMP WITH TIME ZONE,
  _updated_at TIMESTAMP WITH TIME ZONE
) RETURNS UUID AS $ $ DECLARE new_id UUID;

BEGIN
INSERT INTO
  account_allocations (
    id,
    user_id,
    account_id,
    allocation_id,
    cap,
    amount,
    created_at,
    updated_at
  )
VALUES
  (
    _id,
    _user_id,
    _account_id,
    _allocation_id,
    _cap,
    _amount,
    _created_at,
    _updated_at
  ) RETURNING id INTO new_id;

RETURN new_id;

END;

$ $ LANGUAGE plpgsql;

-- Função push genérica para todas as tabelas
CREATE
OR REPLACE FUNCTION push(changes JSONB) RETURNS VOID AS $ $ DECLARE new_account JSONB;

new_allocation JSONB;

new_account_allocation JSONB;

updated_account JSONB;

updated_allocation JSONB;

updated_account_allocation JSONB;

BEGIN -- Criar accounts
FOR new_account IN
SELECT
  jsonb_array_elements((changes -> 'accounts' -> 'created')) LOOP PERFORM create_account(
    (new_account ->> 'id') :: UUID,
    (new_account ->> 'user_id') :: UUID,
    (new_account ->> 'name'),
    (new_account ->> 'cap') :: FLOAT4,
    (new_account ->> 'tap') :: FLOAT4,
    epoch_to_timestamp(new_account ->> 'created_at'),
    epoch_to_timestamp(new_account ->> 'updated_at')
  );

END LOOP;

-- Criar allocations
FOR new_allocation IN
SELECT
  jsonb_array_elements((changes -> 'allocations' -> 'created')) LOOP PERFORM create_allocation(
    (new_allocation ->> 'id') :: UUID,
    (new_allocation ->> 'user_id') :: UUID,
    (new_allocation ->> 'income') :: FLOAT4,
    epoch_to_timestamp(new_allocation ->> 'created_at'),
    epoch_to_timestamp(new_allocation ->> 'updated_at')
  );

END LOOP;

-- Criar account_allocations
FOR new_account_allocation IN
SELECT
  jsonb_array_elements((changes -> 'account_allocations' -> 'created')) LOOP PERFORM create_account_allocation(
    (new_account_allocation ->> 'id') :: UUID,
    (new_account_allocation ->> 'user_id') :: UUID,
    (new_account_allocation ->> 'account_id') :: UUID,
    (new_account_allocation ->> 'allocation_id') :: UUID,
    (new_account_allocation ->> 'cap') :: FLOAT4,
    (new_account_allocation ->> 'amount') :: FLOAT4,
    epoch_to_timestamp(new_account_allocation ->> 'created_at'),
    epoch_to_timestamp(new_account_allocation ->> 'updated_at')
  );

END LOOP;

-- Exemplo de deleção para accounts
WITH changes_data AS (
  SELECT
    jsonb_array_elements_text(changes -> 'accounts' -> 'deleted') :: UUID AS deleted
)
UPDATE
  accounts
SET
  deleted_at = NOW(),
  last_modified_at = NOW()
FROM
  changes_data
WHERE
  accounts.id = changes_data.deleted;

-- update accounts
for updated_account in
select
  jsonb_array_elements((changes -> 'accounts' -> 'updated')) loop perform update_account(
    (updated_account ->> 'id') :: uuid,
    (updated_account ->> 'name'),
    (updated_account ->> 'cap') :: float4,
    (updated_account ->> 'tap') :: float4,
    epoch_to_timestamp(updated_account ->> 'updated_at')
  );

end loop;

-- Repita para outras tabelas conforme necessário...
END;

$ $ LANGUAGE plpgsql;

-- Função pull genérica para todas as tabelas
CREATE
OR REPLACE FUNCTION pull(last_pulled_at, schemaVersion, migration JSONB) RETURNS JSONB AS $ $ DECLARE _ts TIMESTAMP WITH TIME ZONE;

_accounts JSONB;

_allocations JSONB;

_account_allocations JSONB;

BEGIN _ts := to_timestamp(last_pulled_at / 1000);

-- Accounts
SELECT
  jsonb_build_object(
    'created',
    '[]' :: JSONB,
    'updated',
    COALESCE(
      jsonb_agg(
        jsonb_build_object(
          'id',
          t.id,
          'user_id',
          t.user_id,
          'name',
          t.name,
          'cap',
          t.cap
        ),
        'deleted',
        COALESCE(
          jsonb_agg(to_jsonb(t.id)) FILTER (
            WHERE
              t.updated_at > _ts
          ),
          '[]' :: JSONB
        )
      ) INTO _accounts
      FROM
        accounts t;

,
'tap',
t.tap,
'created_at',
timestamp_to_epoch(t.created_at),
'updated_at',
timestamp_to_epoch(t.updated_at)
)
) FILTER (
  WHERE
    t.updated_at > _ts
),
'[]' :: JSONB
),
'deleted',
COALESCE(
  jsonb_agg(to_jsonb(t.id)) FILTER (
    WHERE
      t.updated_at > _ts
  ),
  '[]' :: JSONB
)
) INTO _accounts
FROM
  accounts t;

-- Allocations
SELECT
  jsonb_build_object(
    'created',
    '[]' :: JSONB,
    'updated',
    COALESCE(
      jsonb_agg(
        jsonb_build_object(
          'id',
          t.id,
          'user_id',
          t.user_id,
          'income',
          t.income,
          'created_at',
          timestamp_to_epoch(t.created_at),
          'updated_at',
          timestamp_to_epoch(t.updated_at)
        )
      ) FILTER (
        WHERE
          t.updated_at > _ts
      ),
      '[]' :: JSONB
    ),
    'deleted',
    COALESCE(
      jsonb_agg(to_jsonb(t.id)) FILTER (
        WHERE
          t.deleted_at IS NOT NULL
          AND t.updated_at > _ts
      ),
      '[]' :: JSONB
    )
  ) INTO _allocations
FROM
  allocations t;

-- Account Allocations
SELECT
  jsonb_build_object(
    'created',
    '[]' :: JSONB,
    'updated',
    COALESCE(
      jsonb_agg(
        jsonb_build_object(
          'id',
          t.id,
          'user_id',
          t.user_id,
          'account_id',
          t.account_id,
          'allocation_id',
          t.allocation_id,
          'cap',
          t.cap,
          'amount',
          t.amount,
          'created_at',
          timestamp_to_epoch(t.created_at),
          'updated_at',
          timestamp_to_epoch(t.updated_at)
        )
      ) FILTER (
        WHERE
          t.updated_at > _ts
      ),
      '[]' :: JSONB
    ),
    'deleted',
    COALESCE(
      jsonb_agg(to_jsonb(t.id)) FILTER (
        WHERE
          t.deleted_at IS NOT NULL
          AND t.updated_at > _ts
      ),
      '[]' :: JSONB
    )
  ) INTO _account_allocations
FROM
  account_allocations t;

-- Profiles
SELECT
  jsonb_build_object(
    'created',
    '[]' :: JSONB,
    'updated',
    COALESCE(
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
      ) FILTER (
        WHERE
          t.updated_at > _ts
      ),
      '[]' :: JSONB
    ),
    'deleted',
    COALESCE(
      jsonb_agg(to_jsonb(t.id)) FILTER (
        WHERE
          t.deleted_at IS NOT NULL
          AND t.updated_at > _ts
      ),
      '[]' :: JSONB
    )
  ) INTO _profiles
FROM
  profiles t;

RETURN jsonb_build_object(
  'changes',
  jsonb_build_object(
    'accounts',
    _accounts,
    'allocations',
    _allocations,
    'account_allocations',
    _account_allocations,
    'profiles',
    _profiles
  ),
  'timestamp',
  timestamp_to_epoch(NOW())
);

END;

$ $ LANGUAGE plpgsql;