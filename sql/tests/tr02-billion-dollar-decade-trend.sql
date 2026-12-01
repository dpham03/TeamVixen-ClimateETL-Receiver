-- Test for r02; zero rows = pass.
-- Check that each decade's change in episodes per year equals its rate minus the previous decade's rate.

WITH episodes AS (
    SELECT episode_id,
        MIN(EXTRACT(YEAR FROM begin_ts))::int AS start_year,
        SUM(damage_property_usd) AS damage_usd
    FROM prancer.storm_events
    WHERE state_fips IN ('48', '22', '12', '13', '45', '37')
        AND begin_ts >= DATE '1996-01-01'
        AND begin_ts < DATE '2026-01-01'
        AND episode_id IS NOT NULL
        AND damage_property_usd IS NOT NULL
    GROUP BY episode_id
),

rates AS (
    SELECT
        (start_year / 10) * 10 AS decade,
        ROUND(COUNT(*) FILTER (WHERE damage_usd >= 1000000000)::numeric / (LEAST((start_year / 10) * 10 + 9, 2025)
                - GREATEST((start_year / 10) * 10, 1996) + 1), 2) AS episodes_per_year
    FROM episodes
    GROUP BY (start_year / 10) * 10
),

changed AS (
    SELECT *,
        episodes_per_year - LAG(episodes_per_year) OVER (ORDER BY decade) AS change_per_year
    FROM rates
)

SELECT *
FROM changed AS c
WHERE c.change_per_year IS DISTINCT FROM (
    c.episodes_per_year - (
        SELECT p.episodes_per_year
        FROM rates p
        WHERE p.decade = c.decade - 10
    )
);