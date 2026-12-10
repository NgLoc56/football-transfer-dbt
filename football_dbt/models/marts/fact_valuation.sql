{{ config(indexes=[{'columns': ['player_id', 'valuation_date']}]) }}

-- One row per player valuation, with the club at that date and how reliable that club is.
--
-- club_source tells how the club of each row was found:
--   transfers        club from the player's transfer history (id and name)
--   first_from_club  valuation before the first transfer in the data, club = from-club of that transfer
--   name_mapped      no transfer history; club name found in int_club_name_dict
--                    (name_map_src says where the id came from: alias, clubs or transfers)
--   name_only        no transfer history and no unique match; only the name label is available
-- The id and league columns of the source valuation table are not used on purpose.
--
-- season         football season of the valuation date (July to June, named by start year)
-- league_at_date league of the club in that season, from games; NULL if unknown
-- in_scope       TRUE / FALSE if the league is known, NULL if it is unknown

with joined as (
    select
        v.player_id,
        v.valuation_date,
        v.market_value_eur,
        v.club_name as club_name_label,
        cast(extract(year from v.valuation_date) as int)
            - case when extract(month from v.valuation_date) < 7 then 1 else 0 end as season,
        p.club_id as period_club_id,
        p.club_kind as period_kind,
        p.period_source,
        n.club_id as name_club_id,
        n.src as name_map_src
    from {{ ref('stg_player_valuations') }} v
    left join {{ ref('int_player_club_period') }} p
           on p.player_id = v.player_id
          and v.valuation_date >= p.valid_from
          and v.valuation_date <  p.valid_to
    left join {{ ref('int_club_name_dict') }} n
           on n.name = v.club_name
)

select
    j.player_id,
    j.valuation_date,
    j.market_value_eur,
    j.club_name_label,
    coalesce(j.period_club_id, j.name_club_id) as club_id,
    case
        when j.period_source is not null then j.period_source
        when j.name_club_id  is not null then 'name_mapped'
        else 'name_only'
    end as club_source,
    case when j.period_source is null then j.name_map_src end as name_map_src,
    case
        when j.period_kind is not null           then j.period_kind
        when j.club_name_label = 'Without Club'  then 'without_club'
        when j.club_name_label = 'Retired'       then 'retired'
        when j.club_name_label = 'Unknown'       then 'unknown'
        else 'club'
    end as club_kind,
    j.season,
    l.competition_id as league_at_date,
    case
        when l.competition_id is null then null
        else exists (
            select 1 from {{ ref('scope_competition') }} sc
            where sc.competition_id = l.competition_id
        )
    end as in_scope
from joined j
left join {{ ref('int_club_season_league') }} l
       on l.club_id = coalesce(j.period_club_id, j.name_club_id)
      and l.season  = j.season
