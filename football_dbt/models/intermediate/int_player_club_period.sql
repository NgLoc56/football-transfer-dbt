{{ config(indexes=[{'columns': ['player_id', 'valid_from']}]) }}

-- Which club a player was at, as spells built from transfers.
-- valid_from is inclusive, valid_to is exclusive.
-- Special club ids in the source: 515 = Without Club, 123 = Retired, 75 = Unknown.
--
-- Rule for several transfers of one player on the same day:
--   the club the player ends the day at is the to-club that is NOT the from-club of
--   another transfer that day (is_final); the club he starts the day at is the from-club
--   that is NOT the to-club of another transfer that day (is_initial).

with day_rows as (
    select
        t.player_id,
        t.transfer_date,
        t.from_club_id,
        t.from_club_name,
        t.to_club_id,
        t.to_club_name,
        not exists (
            select 1 from {{ ref('stg_transfers') }} x
            where x.player_id = t.player_id
              and x.transfer_date = t.transfer_date
              and x.from_club_id = t.to_club_id
              and x.to_club_id is distinct from t.to_club_id
        ) as is_final,
        not exists (
            select 1 from {{ ref('stg_transfers') }} x
            where x.player_id = t.player_id
              and x.transfer_date = t.transfer_date
              and x.to_club_id = t.from_club_id
              and x.from_club_id is distinct from t.from_club_id
        ) as is_initial
    from {{ ref('stg_transfers') }} t
),

last_of_day as (
    select * from (
        select
            d.*,
            row_number() over (
                partition by player_id, transfer_date
                order by is_final desc, to_club_id
            ) as rn
        from day_rows d
    ) s
    where rn = 1
),

first_day as (
    select * from (
        select
            d.*,
            row_number() over (
                partition by player_id
                order by transfer_date, is_initial desc, from_club_id
            ) as rn
        from day_rows d
    ) s
    where rn = 1
),

spells as (
    -- club after each transfer day, until the next transfer day
    select
        player_id,
        to_club_id   as club_id,
        to_club_name as club_name,
        transfer_date as valid_from,
        coalesce(
            lead(transfer_date) over (partition by player_id order by transfer_date),
            date '9999-12-31'
        ) as valid_to,
        'transfers' as period_source
    from last_of_day

    union all

    -- club before the first transfer in the data
    select
        player_id,
        from_club_id,
        from_club_name,
        date '1900-01-01',
        transfer_date,
        'first_from_club'
    from first_day
)

select
    player_id,
    club_id,
    club_name,
    case
        when club_id is null then 'unknown'
        when club_id = 515   then 'without_club'
        when club_id = 123   then 'retired'
        when club_id = 75    then 'unknown'
        else 'club'
    end as club_kind,
    valid_from,
    valid_to,
    period_source
from spells
