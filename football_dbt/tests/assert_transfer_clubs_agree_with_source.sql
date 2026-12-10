-- Expectation from profiling: for rows whose club comes from transfers, the club id we derive
-- equals the club id in the source valuation table in 99.98% of the rows.
-- If that drops below 99.9% something changed (new data, or a bug), so the test fails.
with checked as (
    select
        count(*) as n,
        count(*) filter (where f.club_id = v.club_id_raw) as same_id
    from {{ ref('fact_valuation') }} f
    join {{ ref('stg_player_valuations') }} v using (player_id, valuation_date)
    where f.club_source = 'transfers'
)

select * from checked where same_id < 0.999 * n
