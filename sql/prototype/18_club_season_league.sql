-- 18_club_season_league.sql
-- Which domestic league each club played in, per season, taken from games.
-- Run after 15_club_name_dict.sql, before 20_club_periods.sql.
--
-- marts.scope_competition   leagues that are in scope (configurable, default Big 5)
-- marts.club_season_league  one row per club and season: the league the club played most games in
--
-- season = start year of the season (2024 means 2024/25), same as in the source data.
\set ON_ERROR_STOP on

CREATE SCHEMA IF NOT EXISTS marts;

CREATE TABLE IF NOT EXISTS marts.scope_competition (competition_id text PRIMARY KEY);
INSERT INTO marts.scope_competition
VALUES ('GB1'), ('ES1'), ('IT1'), ('L1'), ('FR1')
ON CONFLICT DO NOTHING;

DROP TABLE IF EXISTS marts.club_season_league;
CREATE TABLE marts.club_season_league AS
WITH league_games AS (
    -- a game counts for both clubs; leagues in scope are included even if competition_type is blank
    SELECT NULLIF(season, '')::int AS season, competition_id, NULLIF(home_club_id, '')::int AS club_id
    FROM raw.games
    WHERE competition_type = 'domestic_league'
       OR competition_id IN (SELECT competition_id FROM marts.scope_competition)
    UNION ALL
    SELECT NULLIF(season, '')::int, competition_id, NULLIF(away_club_id, '')::int
    FROM raw.games
    WHERE competition_type = 'domestic_league'
       OR competition_id IN (SELECT competition_id FROM marts.scope_competition)
),
per_competition AS (
    SELECT club_id, season, competition_id, COUNT(*) AS games_played
    FROM league_games
    WHERE club_id IS NOT NULL AND season IS NOT NULL
    GROUP BY club_id, season, competition_id
),
ranked AS (
    SELECT p.*,
           ROW_NUMBER() OVER (PARTITION BY club_id, season
                              ORDER BY games_played DESC, competition_id) AS rn,
           COUNT(*) OVER (PARTITION BY club_id, season) AS n_competitions
    FROM per_competition p
)
SELECT club_id, season, competition_id, games_played, n_competitions
FROM ranked
WHERE rn = 1;

ALTER TABLE marts.club_season_league ADD PRIMARY KEY (club_id, season);
ANALYZE marts.club_season_league;

-- checks -------------------------------------------------------------------
-- a) size, and how many club-seasons appear in more than one league competition
SELECT COUNT(*) AS club_seasons,
       COUNT(*) FILTER (WHERE n_competitions > 1) AS with_several_competitions,
       MIN(season) AS first_season,
       MAX(season) AS last_season
FROM marts.club_season_league;

-- b) per season: clubs in total and clubs in scope (Big 5 should give roughly 96 per season)
SELECT c.season, COUNT(*) AS clubs_all, COUNT(s.competition_id) AS clubs_in_scope
FROM marts.club_season_league c
LEFT JOIN marts.scope_competition s ON s.competition_id = c.competition_id
GROUP BY c.season
ORDER BY c.season;
