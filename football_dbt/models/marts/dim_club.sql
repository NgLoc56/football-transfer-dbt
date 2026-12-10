-- Dimension: one row per club id that appears anywhere in the data
-- (clubs.csv, transfers, club seasons, the name dictionary), including reserve and youth teams.
--
-- club_name                   name from clubs.csv if the club is there, otherwise the name used most often in transfers,
--                             otherwise a name from the club name dictionary
-- club_kind                   club, or one of the special ids: 515 without_club, 123 retired, 75 unknown
-- competition_id_in_clubs_csv the single league clubs.csv gives for the club (NULL if the club is not in clubs.csv);
--                             for the league in a given season use int_club_season_league
-- is_likely_youth_or_reserve  guess from the club name (B, II, U19, Castilla, Primavera ...), not a source field

with club_ids as (
    select club_id from {{ ref('stg_clubs') }}
    union
    select from_club_id from {{ ref('stg_transfers') }} where from_club_id is not null
    union
    select to_club_id from {{ ref('stg_transfers') }} where to_club_id is not null
    union
    select club_id from {{ ref('int_club_season_league') }}
    union
    select club_id from {{ ref('int_club_name_dict') }}
),

transfer_names as (
    select from_club_id as club_id, from_club_name as club_name
    from {{ ref('stg_transfers') }}
    where from_club_id is not null and from_club_name is not null
    union all
    select to_club_id, to_club_name
    from {{ ref('stg_transfers') }}
    where to_club_id is not null and to_club_name is not null
),

name_counts as (
    select club_id, club_name, count(*) as n
    from transfer_names
    group by club_id, club_name
),

best_name as (
    select club_id, club_name
    from (
        select
            nc.*,
            row_number() over (partition by club_id order by n desc, club_name) as rn
        from name_counts nc
    ) s
    where rn = 1
),

dict_name as (
    select club_id, min(name) as club_name
    from {{ ref('int_club_name_dict') }}
    group by club_id
)

select
    i.club_id,
    coalesce(c.name, b.club_name, d.club_name) as club_name,
    case
        when i.club_id = 515 then 'without_club'
        when i.club_id = 123 then 'retired'
        when i.club_id = 75  then 'unknown'
        else 'club'
    end as club_kind,
    c.domestic_competition_id as competition_id_in_clubs_csv,
    (c.club_id is not null) as in_clubs_csv,
    coalesce(
        coalesce(c.name, b.club_name, d.club_name) ~* '( B$| II$| U[0-9]{2}|youth|jong |castilla|reserve|amateure| yth|primavera)',
        false
    ) as is_likely_youth_or_reserve
from club_ids i
left join {{ ref('stg_clubs') }} c on c.club_id = i.club_id
left join best_name b on b.club_id = i.club_id
left join dict_name d on d.club_id = i.club_id
