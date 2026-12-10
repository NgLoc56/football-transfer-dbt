{{ config(indexes=[{'columns': ['player_id', 'transfer_date']}]) }}

-- Staging model for transfers: cast the raw TEXT columns to real types.
-- One row per transfer, same rows as raw.transfers.
-- The index above speeds up the same-day lookups in int_player_club_period.
select
    nullif(player_id, '')::int                      as player_id,
    nullif(transfer_date, '')::date                 as transfer_date,
    transfer_season,
    nullif(from_club_id, '')::int                   as from_club_id,
    nullif(to_club_id, '')::int                     as to_club_id,
    from_club_name,
    to_club_name,
    nullif(transfer_fee, '')::numeric(14, 2)        as transfer_fee,
    nullif(market_value_in_eur, '')::numeric(14, 2) as market_value_eur,
    player_name
from {{ source('raw', 'transfers') }}
