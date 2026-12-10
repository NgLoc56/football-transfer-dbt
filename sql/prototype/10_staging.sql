-- 10_staging.sql
-- Staging layer: cast raw TEXT columns to real types, rename a few columns.
-- Run after 01_create_tables.sql and 02_load_raw.sql.
-- Re-runnable: every table is dropped and rebuilt from raw.
\set ON_ERROR_STOP on

CREATE SCHEMA IF NOT EXISTS staging;

-- transfers --------------------------------------------------------------
DROP TABLE IF EXISTS staging.transfers;
CREATE TABLE staging.transfers AS
SELECT
    NULLIF(player_id, '')::int                  AS player_id,
    NULLIF(transfer_date, '')::date             AS transfer_date,
    transfer_season,
    NULLIF(from_club_id, '')::int               AS from_club_id,
    NULLIF(to_club_id, '')::int                 AS to_club_id,
    from_club_name,
    to_club_name,
    NULLIF(transfer_fee, '')::numeric(14, 2)    AS transfer_fee,
    NULLIF(market_value_in_eur, '')::numeric(14, 2) AS market_value_eur,
    player_name
FROM raw.transfers;

-- the club-period query looks up other transfers of the same player on the same day,
-- so this index matters (without it the query is very slow)
CREATE INDEX ix_stg_transfers_player_date
    ON staging.transfers (player_id, transfer_date);

-- player_valuations ------------------------------------------------------
-- club_name is treated as the historical club label.
-- club_id_raw / competition_id_raw are kept only for comparison: for players without
-- transfer history they hold the CURRENT club, so do not use them for analysis.
DROP TABLE IF EXISTS staging.player_valuations;
CREATE TABLE staging.player_valuations AS
SELECT
    NULLIF(player_id, '')::int                  AS player_id,
    NULLIF("date", '')::date                    AS valuation_date,
    NULLIF(market_value_in_eur, '')::numeric(14, 2) AS market_value_eur,
    current_club_name                           AS club_name,
    NULLIF(current_club_id, '')::int            AS club_id_raw,
    player_club_domestic_competition_id         AS competition_id_raw
FROM raw.player_valuations;

-- players ----------------------------------------------------------------
DROP TABLE IF EXISTS staging.players;
CREATE TABLE staging.players AS
SELECT
    NULLIF(player_id, '')::int                  AS player_id,
    name,
    "position",
    NULLIF(current_club_id, '')::int            AS current_club_id,
    current_club_name,
    current_club_domestic_competition_id        AS current_competition_id,
    last_season
FROM raw.players;

-- clubs ------------------------------------------------------------------
DROP TABLE IF EXISTS staging.clubs;
CREATE TABLE staging.clubs AS
SELECT
    NULLIF(club_id, '')::int                    AS club_id,
    name,
    domestic_competition_id,
    last_season
FROM raw.clubs;

-- key checks -------------------------------------------------------------
-- If one of these fails, the table has duplicate keys. Send the error message back.
ALTER TABLE staging.clubs ADD PRIMARY KEY (club_id);
ALTER TABLE staging.players ADD PRIMARY KEY (player_id);
ALTER TABLE staging.player_valuations ADD PRIMARY KEY (player_id, valuation_date);

ANALYZE staging.transfers;
ANALYZE staging.player_valuations;
