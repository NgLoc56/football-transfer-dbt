-- Staging model for player_valuations: one row per player and valuation date.
-- club_name is the historical club label.
-- club_id_raw and competition_id_raw are kept only for comparison: for players without
-- transfer history they hold the CURRENT club, so do not use them for analysis.
select
    nullif(player_id, '')::int                      as player_id,
    nullif("date", '')::date                        as valuation_date,
    nullif(market_value_in_eur, '')::numeric(14, 2) as market_value_eur,
    current_club_name                               as club_name,
    nullif(current_club_id, '')::int                as club_id_raw,
    player_club_domestic_competition_id             as competition_id_raw
from {{ source('raw', 'player_valuations') }}
