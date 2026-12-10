{{ config(indexes=[{'columns': ['player_id', 'transfer_date']}, {'columns': ['season']}]) }}

-- Fact: one row per transfer.
--
-- transfer_key        surrogate key made from player, date, from club and to club (unique)
-- season              football season of the transfer date (July to June, start year).
--                     The source also has a season label (transfer_season, like 21/22), parsed into
--                     season_label. They agree for about 99% of rows; most of the rest are transfers
--                     in June, July and August that the source puts in the neighbouring season.
--                     season_matches_label lets you filter on that.
-- fee_class           positive / zero / missing. A fee of 0 can be a free transfer, a loan or an
--                     undisclosed fee, the source does not say which, so it is NOT called "free".
-- from_league / to_league      league of each club in that season (from games), NULL if unknown
-- from_in_scope / to_in_scope  TRUE / FALSE if the league is known, NULL if it is unknown
--                     (league data starts with season 2012, so earlier transfers are always NULL)
-- touches_scope       TRUE if at least one of the two clubs is in scope, even if the other side is unknown
-- scope_direction     internal  both clubs in scope
--                     into      the buying club is in scope, the selling club is not (outside or unknown)
--                     out_of    the selling club is in scope, the buying club is not (outside or unknown)
--                     outside_or_unknown   no club is known to be in scope

with base as (
    select
        {{ dbt_utils.generate_surrogate_key(['player_id', 'transfer_date', 'from_club_id', 'to_club_id']) }} as transfer_key,
        player_id,
        transfer_date,
        transfer_season,
        case
            when transfer_season ~ '^[0-9]{2}/[0-9]{2}$'
            then (case when cast(substr(transfer_season, 1, 2) as int) > 50 then 1900 else 2000 end)
                 + cast(substr(transfer_season, 1, 2) as int)
        end as season_label,
        {{ football_season('transfer_date') }} as season,
        from_club_id,
        to_club_id,
        from_club_name,
        to_club_name,
        transfer_fee,
        market_value_eur
    from {{ ref('stg_transfers') }}
),

joined as (
    select
        b.transfer_key,
        b.player_id,
        b.transfer_date,
        b.transfer_season,
        b.season_label,
        b.season,
        b.from_club_id,
        b.from_club_name,
        fc.club_kind as from_kind,
        fl.competition_id as from_league,
        case
            when fl.competition_id is null then null
            else exists (select 1 from {{ ref('scope_competition') }} s where s.competition_id = fl.competition_id)
        end as from_in_scope,
        b.to_club_id,
        b.to_club_name,
        tc.club_kind as to_kind,
        tl.competition_id as to_league,
        case
            when tl.competition_id is null then null
            else exists (select 1 from {{ ref('scope_competition') }} s where s.competition_id = tl.competition_id)
        end as to_in_scope,
        b.transfer_fee,
        case
            when b.transfer_fee is null then 'missing'
            when b.transfer_fee = 0     then 'zero'
            else 'positive'
        end as fee_class,
        b.market_value_eur,
        coalesce(fc.club_kind = 'without_club', false) as is_from_without_club,
        coalesce(tc.club_kind = 'retired', false)      as is_retirement
    from base b
    left join {{ ref('dim_club') }} fc on fc.club_id = b.from_club_id
    left join {{ ref('dim_club') }} tc on tc.club_id = b.to_club_id
    left join {{ ref('int_club_season_league') }} fl
           on fl.club_id = b.from_club_id and fl.season = b.season
    left join {{ ref('int_club_season_league') }} tl
           on tl.club_id = b.to_club_id and tl.season = b.season
)

select
    j.*,
    (j.season = j.season_label) as season_matches_label,
    (coalesce(j.from_in_scope, false) or coalesce(j.to_in_scope, false)) as touches_scope,
    case
        when coalesce(j.from_in_scope, false) and coalesce(j.to_in_scope, false) then 'internal'
        when coalesce(j.to_in_scope, false)   then 'into'
        when coalesce(j.from_in_scope, false) then 'out_of'
        else 'outside_or_unknown'
    end as scope_direction
from joined j
