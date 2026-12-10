-- 20_club_periods.sql
-- Marts layer: which club was a player at on a given date, and how reliable is that.
-- Run after 10_staging.sql, 15_club_name_dict.sql and 18_club_season_league.sql.
--
-- marts.player_club_period : one row per spell of a player at a club, built from transfers
--                            valid_from inclusive, valid_to exclusive
-- marts.fact_valuation     : one row per valuation, with the club at that date and club_source
--
-- Special club ids in the source: 515 = Without Club, 123 = Retired, 75 = Unknown
\set ON_ERROR_STOP on

CREATE SCHEMA IF NOT EXISTS marts;

-- 1) player_club_period ----------------------------------------------------
-- Rule for several transfers of one player on the same day:
--   the club the player ends the day at is the to-club that is NOT the from-club of
--   another transfer on that day (is_final); the club he starts the day at is the from-club
--   that is NOT the to-club of another transfer on that day (is_initial).
DROP TABLE IF EXISTS marts.player_club_period;
CREATE TABLE marts.player_club_period AS
WITH day_rows AS (
    SELECT
        t.player_id, t.transfer_date,
        t.from_club_id, t.from_club_name,
        t.to_club_id, t.to_club_name,
        NOT EXISTS (
            SELECT 1 FROM staging.transfers x
            WHERE x.player_id = t.player_id
              AND x.transfer_date = t.transfer_date
              AND x.from_club_id = t.to_club_id
              AND x.to_club_id IS DISTINCT FROM t.to_club_id
        ) AS is_final,
        NOT EXISTS (
            SELECT 1 FROM staging.transfers x
            WHERE x.player_id = t.player_id
              AND x.transfer_date = t.transfer_date
              AND x.to_club_id = t.from_club_id
              AND x.from_club_id IS DISTINCT FROM t.from_club_id
        ) AS is_initial
    FROM staging.transfers t
),
last_of_day AS (
    SELECT * FROM (
        SELECT d.*,
               ROW_NUMBER() OVER (
                   PARTITION BY player_id, transfer_date
                   ORDER BY is_final DESC, to_club_id
               ) AS rn
        FROM day_rows d
    ) s
    WHERE rn = 1
),
first_day AS (
    SELECT * FROM (
        SELECT d.*,
               ROW_NUMBER() OVER (
                   PARTITION BY player_id
                   ORDER BY transfer_date, is_initial DESC, from_club_id
               ) AS rn
        FROM day_rows d
    ) s
    WHERE rn = 1
),
spells AS (
    -- club after each transfer day, until the next transfer day
    SELECT
        player_id,
        to_club_id   AS club_id,
        to_club_name AS club_name,
        transfer_date AS valid_from,
        COALESCE(
            LEAD(transfer_date) OVER (PARTITION BY player_id ORDER BY transfer_date),
            DATE '9999-12-31'
        ) AS valid_to,
        'transfers' AS period_source
    FROM last_of_day
    UNION ALL
    -- club before the first transfer in the data
    SELECT
        player_id,
        from_club_id,
        from_club_name,
        DATE '1900-01-01',
        transfer_date,
        'first_from_club'
    FROM first_day
)
SELECT
    player_id,
    club_id,
    club_name,
    CASE
        WHEN club_id IS NULL THEN 'unknown'
        WHEN club_id = 515   THEN 'without_club'
        WHEN club_id = 123   THEN 'retired'
        WHEN club_id = 75    THEN 'unknown'
        ELSE 'club'
    END AS club_kind,
    valid_from,
    valid_to,
    period_source
FROM spells;

CREATE INDEX ix_pcp_player_from ON marts.player_club_period (player_id, valid_from);

-- 2) fact_valuation --------------------------------------------------------
-- club_source tells how the club of each row was found:
--   transfers        club from the player's transfer history (id and name)
--   first_from_club  valuation before the first transfer in the data, club = from-club of that transfer
--   name_mapped      no transfer history; club_name found in staging.club_name_dict
--                    (name_map_src says whether the id came from clubs or from transfers names)
--   name_only        no transfer history and no unique match; only the name label is available
-- The id and league columns of the source valuation table are not used on purpose.
-- The league at the valuation date comes from games (marts.club_season_league), per season:
--   season         football season of the valuation date (July to June, named by start year)
--   league_at_date league of the club in that season, NULL if unknown (no games for that club or season)
--   in_scope       TRUE / FALSE if the league is known, NULL if it is unknown
DROP TABLE IF EXISTS marts.fact_valuation;
CREATE TABLE marts.fact_valuation AS
WITH joined AS (
    SELECT
        v.player_id,
        v.valuation_date,
        v.market_value_eur,
        v.club_name       AS club_name_label,
        CAST(EXTRACT(year FROM v.valuation_date) AS int)
            - CASE WHEN EXTRACT(month FROM v.valuation_date) < 7 THEN 1 ELSE 0 END AS season,
        p.club_id         AS period_club_id,
        p.club_kind       AS period_kind,
        p.period_source,
        n.club_id         AS name_club_id,
        n.src             AS name_map_src
    FROM staging.player_valuations v
    LEFT JOIN marts.player_club_period p
           ON p.player_id = v.player_id
          AND v.valuation_date >= p.valid_from
          AND v.valuation_date <  p.valid_to
    LEFT JOIN staging.club_name_dict n
           ON n.name = v.club_name
)
SELECT
    j.player_id,
    j.valuation_date,
    j.market_value_eur,
    j.club_name_label,
    COALESCE(j.period_club_id, j.name_club_id) AS club_id,
    CASE
        WHEN j.period_source IS NOT NULL THEN j.period_source
        WHEN j.name_club_id  IS NOT NULL THEN 'name_mapped'
        ELSE 'name_only'
    END AS club_source,
    CASE WHEN j.period_source IS NULL THEN j.name_map_src END AS name_map_src,
    CASE
        WHEN j.period_kind IS NOT NULL            THEN j.period_kind
        WHEN j.club_name_label = 'Without Club'   THEN 'without_club'
        WHEN j.club_name_label = 'Retired'        THEN 'retired'
        WHEN j.club_name_label = 'Unknown'        THEN 'unknown'
        ELSE 'club'
    END AS club_kind,
    j.season,
    l.competition_id AS league_at_date,
    CASE
        WHEN l.competition_id IS NULL THEN NULL
        ELSE EXISTS (SELECT 1 FROM marts.scope_competition sc
                     WHERE sc.competition_id = l.competition_id)
    END AS in_scope
FROM joined j
LEFT JOIN marts.club_season_league l
       ON l.club_id = COALESCE(j.period_club_id, j.name_club_id)
      AND l.season  = j.season;

CREATE INDEX ix_fv_player_date ON marts.fact_valuation (player_id, valuation_date);

ANALYZE marts.player_club_period;
ANALYZE marts.fact_valuation;

-- 3) checks ----------------------------------------------------------------
-- 3a) no row duplication: both numbers must be equal
SELECT
    (SELECT COUNT(*) FROM staging.player_valuations) AS valuation_rows,
    (SELECT COUNT(*) FROM marts.fact_valuation)      AS fact_rows;

-- 3b) how the club of each valuation row was found
SELECT club_source, name_map_src, COUNT(*) AS n
FROM marts.fact_valuation
GROUP BY club_source, name_map_src
ORDER BY n DESC;

-- 3c) for rows from transfers, the club id should agree with the id in the source table
SELECT
    COUNT(*) AS n,
    COUNT(*) FILTER (WHERE f.club_id = v.club_id_raw) AS same_as_source_id
FROM marts.fact_valuation f
JOIN staging.player_valuations v USING (player_id, valuation_date)
WHERE f.club_source = 'transfers';

-- 3e) league and scope flag by how the club was found
SELECT club_source, in_scope, COUNT(*) AS n
FROM marts.fact_valuation
GROUP BY club_source, in_scope
ORDER BY club_source, in_scope;

-- 3d) overlapping spells for the same player (should return 0 rows)
SELECT a.player_id, a.valid_from, a.valid_to, b.valid_from AS other_from, b.valid_to AS other_to
FROM marts.player_club_period a
JOIN marts.player_club_period b
  ON a.player_id = b.player_id
 AND a.valid_from < b.valid_from
 AND b.valid_from < a.valid_to
LIMIT 10;
