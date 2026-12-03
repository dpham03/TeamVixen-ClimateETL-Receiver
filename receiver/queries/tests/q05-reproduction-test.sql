-- Test: Verify that the independent reproduction matches builder Q05.
-- Expected: Zero rows.

WITH builder AS (
    SELECT
        event_type,
        COUNT(*) AS events,
        SUM(deaths_direct + deaths_indirect) AS fatalities,
        SUM(damage_property_usd) AS reported_damage_usd
    FROM prancer.storm_events
    WHERE state_fips IN ('48', '22', '12', '13', '45', '37')
      AND begin_ts >= DATE '2015-01-01'
      AND begin_ts < DATE '2026-01-01'
    GROUP BY event_type
    HAVING SUM(deaths_direct + deaths_indirect) > 0
),

summary AS (
    SELECT
        event_type,
        COUNT(*) OVER (PARTITION BY event_type) AS events,
        SUM(deaths_direct + deaths_indirect)
            OVER (PARTITION BY event_type) AS fatalities,
        SUM(damage_property_usd)
            OVER (PARTITION BY event_type) AS reported_damage_usd
    FROM prancer.storm_events
    WHERE state_fips IN ('48', '22', '12', '13', '45', '37')
      AND begin_ts >= DATE '2015-01-01'
      AND begin_ts < DATE '2026-01-01'
),

reproduced AS (
    SELECT DISTINCT *
    FROM summary
    WHERE fatalities > 0
)

(SELECT * FROM builder EXCEPT SELECT * FROM reproduced)
UNION ALL
(SELECT * FROM reproduced EXCEPT SELECT * FROM builder);