-- Question: Which storm types consistently have low reported property damage
--           relative to fatalities?
-- Client use: Identify hazards whose human impacts may be understated
--             when assessing risk using property damage alone.
-- Row unit: One storm type with at least three comparable years.
-- Excludes: Other states, years outside 2015-2025, type-years with no deaths
--           or entirely missing property damage, and storm types with
--           fewer than three comparable years.
-- Test: sql/tests/tr04-fatality-damage-persistence.sql

WITH annual AS (
    SELECT
        event_type,
        EXTRACT(YEAR FROM begin_ts AT TIME ZONE 'UTC') AS year,
        SUM(deaths_direct + deaths_indirect) AS deaths,
        SUM(damage_property_usd) AS damage
    FROM prancer.storm_events
    WHERE state_fips IN ('48', '22', '12', '13', '45', '37')
      AND begin_ts >= TIMESTAMPTZ '2015-01-01 00:00:00+00'
      AND begin_ts < TIMESTAMPTZ '2026-01-01 00:00:00+00'
    GROUP BY event_type, year
),
benchmark AS (
    SELECT *,
        damage / deaths AS damage_per_death,
        SUM(damage) OVER (PARTITION BY year) /
        SUM(deaths) OVER (PARTITION BY year) AS annual_benchmark
    FROM annual
    WHERE deaths > 0 AND damage IS NOT NULL
)
SELECT
    event_type,
    COUNT(*) AS comparable_years,
    COUNT(*) FILTER (
        WHERE damage_per_death < annual_benchmark
    ) AS below_benchmark_years,
    ROUND(100.0 * COUNT(*) FILTER (
        WHERE damage_per_death < annual_benchmark
    ) / COUNT(*), 2) AS below_benchmark_pct,
    SUM(deaths) AS fatalities,
    ROUND(SUM(damage) / SUM(deaths), 2) AS damage_per_fatality
FROM benchmark
GROUP BY event_type
HAVING COUNT(*) >= 3
ORDER BY below_benchmark_pct DESC, comparable_years DESC, event_type;