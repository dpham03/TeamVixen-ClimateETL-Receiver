-- Zero rows = pass.
-- Check that the highest hail count in each state has rank 1.

WITH seasonal AS (
    SELECT
        state_fips,
        CASE
            WHEN EXTRACT(MONTH FROM begin_ts) IN (12, 1, 2)
                THEN 'Winter'
            WHEN EXTRACT(MONTH FROM begin_ts) IN (3, 4, 5)
                THEN 'Spring'
            WHEN EXTRACT(MONTH FROM begin_ts) IN (6, 7, 8)
                THEN 'Summer'
            ELSE 'Fall'
        END AS season,
        COUNT(*) AS hail_events
    FROM prancer.storm_events
    WHERE event_type = 'Hail'
      AND state_fips IN ('48', '22', '12', '13', '45', '37')
      AND begin_ts >= DATE '2015-01-01'
      AND begin_ts < DATE '2026-01-01'
    GROUP BY state_fips, season
),
ranked AS (
    SELECT *,
        RANK() OVER (
            PARTITION BY state_fips
            ORDER BY hail_events DESC
        ) AS season_rank
    FROM seasonal
)
SELECT *
FROM ranked r
WHERE (season_rank = 1) IS DISTINCT FROM (
    hail_events = (
        SELECT MAX(s.hail_events)
        FROM seasonal s
        WHERE s.state_fips = r.state_fips
    )
);