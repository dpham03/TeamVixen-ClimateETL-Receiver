-- Question: How does hail exposure vary by season across target regions?
-- Client use: Help underwriters identify high-risk seasons for pricing.
-- Row unit: One state and season.
-- Excludes: Non-hail events, states outside the six target states,
--           and events outside 2015-2025.
-- Test: sql/tests/tr01-hail-season-ranking.sql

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
)
SELECT
    state_fips,
    CASE state_fips
        WHEN '48' THEN 'Texas'
        WHEN '22' THEN 'Louisiana'
        WHEN '12' THEN 'Florida'
        WHEN '13' THEN 'Georgia'
        WHEN '45' THEN 'South Carolina'
        WHEN '37' THEN 'North Carolina'
    END AS state_name,
    season,
    hail_events,
    RANK() OVER (
        PARTITION BY state_fips
        ORDER BY hail_events DESC
    ) AS season_rank
FROM seasonal
ORDER BY state_name, season_rank;