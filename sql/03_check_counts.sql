\set ON_ERROR_STOP on
SELECT 'appearances' AS table_name, count(*) AS n FROM raw.appearances
UNION ALL
SELECT 'club_games' AS table_name, count(*) AS n FROM raw.club_games
UNION ALL
SELECT 'clubs' AS table_name, count(*) AS n FROM raw.clubs
UNION ALL
SELECT 'competitions' AS table_name, count(*) AS n FROM raw.competitions
UNION ALL
SELECT 'countries' AS table_name, count(*) AS n FROM raw.countries
UNION ALL
SELECT 'game_events' AS table_name, count(*) AS n FROM raw.game_events
UNION ALL
SELECT 'game_lineups' AS table_name, count(*) AS n FROM raw.game_lineups
UNION ALL
SELECT 'games' AS table_name, count(*) AS n FROM raw.games
UNION ALL
SELECT 'national_teams' AS table_name, count(*) AS n FROM raw.national_teams
UNION ALL
SELECT 'player_valuations' AS table_name, count(*) AS n FROM raw.player_valuations
UNION ALL
SELECT 'players' AS table_name, count(*) AS n FROM raw.players
UNION ALL
SELECT 'transfers' AS table_name, count(*) AS n FROM raw.transfers
ORDER BY table_name;
