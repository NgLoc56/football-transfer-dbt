-- Dimension: one row per player, with the current information from players.csv
-- and a few facts summarised from valuations and transfers.
with valuations as (
    select
        player_id,
        count(*)              as n_valuations,
        min(valuation_date)   as first_valuation_date,
        max(valuation_date)   as last_valuation_date,
        max(market_value_eur) as peak_market_value_eur
    from {{ ref('stg_player_valuations') }}
    group by player_id
),

transfers as (
    select player_id, count(*) as n_transfers
    from {{ ref('stg_transfers') }}
    group by player_id
)

select
    p.player_id,
    p.name as player_name,
    p."position",
    p.sub_position,
    p.country_of_citizenship,
    p.date_of_birth,
    p.height_cm,
    p.foot,
    p.current_club_id,
    p.current_club_name,
    p.market_value_eur         as current_market_value_eur,
    p.highest_market_value_eur,
    coalesce(v.n_valuations, 0) as n_valuations,
    v.first_valuation_date,
    v.last_valuation_date,
    v.peak_market_value_eur,
    coalesce(t.n_transfers, 0)  as n_transfers
from {{ ref('stg_players') }} p
left join valuations v on v.player_id = p.player_id
left join transfers t  on t.player_id = p.player_id
