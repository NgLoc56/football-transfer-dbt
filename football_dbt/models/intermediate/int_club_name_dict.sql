-- Dictionary: club name -> club_id, used to give an id to valuation rows that have only a club name.
--
-- Sources, in order of priority:
--   alias      pairs checked by hand (seed club_name_alias)
--   clubs      names in clubs.csv (only ~800 clubs, official-style names)
--   transfers  (club id, club name) pairs seen in transfers.csv; this also contains
--              reserve and youth teams that are missing from clubs.csv
-- Names from clubs and transfers are only kept if they point to exactly ONE club id.
-- A name that exists in clubs.csv is never taken from transfers.
-- Fuzzy matching was used only to suggest alias candidates, every alias was reviewed by hand.

with club_alias as (
    select name, club_id
    from {{ ref('club_name_alias') }}
),

from_clubs as (
    select name, min(club_id) as club_id
    from {{ ref('stg_clubs') }}
    group by name
    having count(*) = 1
),

transfer_pairs as (
    select from_club_id as club_id, from_club_name as name
    from {{ ref('stg_transfers') }}
    where from_club_id is not null
    union
    select to_club_id, to_club_name
    from {{ ref('stg_transfers') }}
    where to_club_id is not null
),

from_transfers as (
    select name, min(club_id) as club_id
    from transfer_pairs
    where name is not null
    group by name
    having count(distinct club_id) = 1
)

select name, club_id, 'alias' as src
from club_alias

union all

select f.name, f.club_id, 'clubs' as src
from from_clubs f
where not exists (select 1 from club_alias a where a.name = f.name)

union all

select t.name, t.club_id, 'transfers' as src
from from_transfers t
where not exists (select 1 from {{ ref('stg_clubs') }} c where c.name = t.name)
  and not exists (select 1 from club_alias a where a.name = t.name)
