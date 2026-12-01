-- Question: Is there a trend in billion-dollar storm events per decade?
-- Client use: The underwriting team checks whether catastrophe-level storms are becoming more 
--             common and can use the results to review catastrophe loadings and reinsurance coverage.
-- Row unit: One decade, with its count of storm episodes of $1 billion or more
--           in reported property damage, episodes per year, and the change in
--           that rate from the decade before.
-- Excludes: Events outside the six target states, events without episode IDs
--           or property damage, and events outside 1996-2025.
-- Test: sql/tests/tr02-billion-dollar-decade-trend.sql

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

by_decade AS (
    SELECT (start_year / 10) * 10 AS decade,
        COUNT(*) FILTER (WHERE damage_usd >= 1000000000) AS billion_episodes,
        LEAST((start_year / 10) * 10 + 9, 2025) - GREATEST((start_year / 10) * 10, 1996) + 1 AS years_covered
    FROM episodes
    GROUP BY (start_year / 10) * 10
),

rates AS (
    SELECT *,
        ROUND(billion_episodes::numeric / years_covered, 2) AS episodes_per_year
    FROM by_decade
)

SELECT decade, billion_episodes, episodes_per_year,
    episodes_per_year - LAG(episodes_per_year) OVER (ORDER BY decade) AS change_per_year
FROM rates
ORDER BY decade;