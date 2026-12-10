-- Which domestic league each club played in, per season, taken from games.
-- One row per club and season: the league the club played most games in.
-- season = start year of the season (2024 means 2024/25), same as in the source data.

with scope as (
    select competition_id
    from {{ ref('scope_competition') }}
),

league_games as (
    -- a game counts for both clubs; leagues in scope are included even if competition_type is blank
    select season, competition_id, home_club_id as club_id
    from {{ ref('stg_games') }}
    where competition_type = 'domestic_league'
       or competition_id in (select competition_id from scope)

    union all

    select season, competition_id, away_club_id as club_id
    from {{ ref('stg_games') }}
    where competition_type = 'domestic_league'
       or competition_id in (select competition_id from scope)
),

per_competition as (
    select club_id, season, competition_id, count(*) as games_played
    from league_games
    where club_id is not null and season is not null
    group by club_id, season, competition_id
),

ranked as (
    select
        p.*,
        row_number() over (
            partition by club_id, season
            order by games_played desc, competition_id
        ) as rn,
        count(*) over (partition by club_id, season) as n_competitions
    from per_competition p
)

select club_id, season, competition_id, games_played, n_competitions
from ranked
where rn = 1
