-- Staging model for players: one row per player (current information only).
select
    nullif(player_id, '')::int           as player_id,
    name,
    "position",
    nullif(current_club_id, '')::int     as current_club_id,
    current_club_name,
    current_club_domestic_competition_id as current_competition_id,
    last_season
from {{ source('raw', 'players') }}
