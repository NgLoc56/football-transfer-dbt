-- 15_club_name_dict.sql
-- Dictionary: club name -> club_id, used to give an id to valuation rows that have only a club name.
-- Run after 10_staging.sql, before 20_club_periods.sql.
--
-- Sources, in order of priority:
--   alias      pairs checked by hand (table staging.club_name_alias below)
--   clubs      names in clubs.csv (only ~800 clubs, official-style names)
--   transfers  (club id, club name) pairs seen in transfers.csv; this also contains
--              reserve and youth teams that are missing from clubs.csv
-- Names from clubs and transfers are only kept if they point to exactly ONE club id.
-- A name that exists in clubs.csv is never taken from transfers.
-- (U&'\00C9' is the letter E with acute accent; escapes keep this file pure ASCII)
-- Fuzzy matching was used only to suggest alias candidates. Each pair was reviewed by hand,
-- because look-alike names (youth teams, other clubs with a similar name) gave many false matches.
\set ON_ERROR_STOP on

DROP TABLE IF EXISTS staging.club_name_alias;
CREATE TABLE staging.club_name_alias AS
WITH a(name, club_id, note) AS (
    VALUES
        ('SS Lazio',        398,  'Lazio'),
        ('Bologna FC 1909', 1025, 'Bologna'),
        ('Calcio Catania',  1627, 'Catania'),
        ('Parma FC',        130,  'Parma'),
        ('AC Cesena',       1429, 'Cesena'),
        ('Carpi FC 1909',   4102, 'Carpi'),
        ('AC Pisa 1909',    4172, 'Pisa'),
        (U&'FC \00C9vian Thonon Gaillard', 14171, 'Evian')
)
SELECT name, club_id, note FROM a;

DROP TABLE IF EXISTS staging.club_name_dict;
CREATE TABLE staging.club_name_dict AS
WITH from_clubs AS (
    SELECT name, MIN(club_id) AS club_id
    FROM staging.clubs
    GROUP BY name
    HAVING COUNT(*) = 1
),
transfer_pairs AS (
    SELECT from_club_id AS club_id, from_club_name AS name
    FROM staging.transfers
    WHERE from_club_id IS NOT NULL
    UNION
    SELECT to_club_id, to_club_name
    FROM staging.transfers
    WHERE to_club_id IS NOT NULL
),
from_transfers AS (
    SELECT name, MIN(club_id) AS club_id
    FROM transfer_pairs
    WHERE name IS NOT NULL
    GROUP BY name
    HAVING COUNT(DISTINCT club_id) = 1
)
SELECT name, club_id, 'alias' AS src
FROM staging.club_name_alias
UNION ALL
SELECT f.name, f.club_id, 'clubs' AS src
FROM from_clubs f
WHERE NOT EXISTS (SELECT 1 FROM staging.club_name_alias a WHERE a.name = f.name)
UNION ALL
SELECT t.name, t.club_id, 'transfers' AS src
FROM from_transfers t
WHERE NOT EXISTS (SELECT 1 FROM staging.clubs c WHERE c.name = t.name)
  AND NOT EXISTS (SELECT 1 FROM staging.club_name_alias a WHERE a.name = t.name);

ALTER TABLE staging.club_name_dict ADD PRIMARY KEY (name);
ANALYZE staging.club_name_dict;

-- quick look: how many names come from each source
SELECT src, COUNT(*) AS n FROM staging.club_name_dict GROUP BY src ORDER BY src;
