-- Staging model for clubs: one row per club in clubs.csv (about 800 clubs).
select
    nullif(club_id, '')::int as club_id,
    name,
    domestic_competition_id,
    last_season
from {{ source('raw', 'clubs') }}
