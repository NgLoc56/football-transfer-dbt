-- Staging model for players: one row per player (current information only).
select
    nullif(player_id, '')::int                           as player_id,
    name,
    "position",
    sub_position,
    country_of_citizenship,
    nullif(left(date_of_birth, 10), '')::date            as date_of_birth,
    nullif(height_in_cm, '')::numeric(5, 1)              as height_cm,
    foot,
    nullif(current_club_id, '')::int                     as current_club_id,
    current_club_name,
    current_club_domestic_competition_id                 as current_competition_id,
    last_season,
    nullif(market_value_in_eur, '')::numeric(14, 2)      as market_value_eur,
    nullif(highest_market_value_in_eur, '')::numeric(14, 2) as highest_market_value_eur
from {{ source('raw', 'players') }}
