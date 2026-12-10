-- Fails if any player has two club spells that overlap in time.
select
    a.player_id,
    a.valid_from,
    a.valid_to,
    b.valid_from as other_from,
    b.valid_to   as other_to
from {{ ref('int_player_club_period') }} a
join {{ ref('int_player_club_period') }} b
  on a.player_id = b.player_id
 and a.valid_from < b.valid_from
 and b.valid_from < a.valid_to
