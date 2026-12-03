-- Test: Verify annual damage-per-fatality comparisons and aggregation.
-- Checks: Below-benchmark counts, percentages, fatality totals,
--         damage per fatality, and minimum three comparable years.
-- Expected: Zero rows.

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

comparable AS (
    SELECT *
    FROM annual
    WHERE deaths > 0 AND damage IS NOT NULL
),

-- Calculate annual benchmarks without window functions
annual_benchmark AS (
    SELECT
        year,
        SUM(damage) / SUM(deaths) AS benchmark
    FROM comparable
    GROUP BY year
),

expected AS (
    SELECT
        c.event_type,
        COUNT(*) AS comparable_years,
        SUM(CASE WHEN c.damage / c.deaths < b.benchmark
                 THEN 1 ELSE 0 END) AS below_benchmark_years,
        ROUND(100.0 * AVG(
            CASE WHEN c.damage / c.deaths < b.benchmark
                 THEN 1 ELSE 0 END
        ), 2) AS below_benchmark_pct,
        SUM(c.deaths) AS fatalities,
        ROUND(SUM(c.damage) / SUM(c.deaths), 2) AS damage_per_fatality
    FROM comparable c
    JOIN annual_benchmark b ON c.year = b.year
    GROUP BY c.event_type
    HAVING COUNT(*) >= 3
),

-- Reproduce R04 using window functions
benchmark AS (
    SELECT *,
        damage / deaths AS damage_per_death,
        SUM(damage) OVER (PARTITION BY year) /
        SUM(deaths) OVER (PARTITION BY year) AS annual_benchmark
    FROM comparable
),

actual AS (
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
)

-- Return any discrepancies
(SELECT * FROM expected EXCEPT SELECT * FROM actual)
UNION ALL
(SELECT * FROM actual EXCEPT SELECT * FROM expected);