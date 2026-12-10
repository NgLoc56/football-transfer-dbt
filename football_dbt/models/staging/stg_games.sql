-- Staging model for games: one row per game. Only the columns needed so far;
-- more columns (goals, attendance, ...) can be added when a model needs them.
select
    nullif(game_id, '')::int       as game_id,
    competition_id,
    competition_type,
    nullif(season, '')::int        as season,
    nullif("date", '')::date       as game_date,
    nullif(home_club_id, '')::int  as home_club_id,
    nullif(away_club_id, '')::int  as away_club_id
from {{ source('raw', 'games') }}
