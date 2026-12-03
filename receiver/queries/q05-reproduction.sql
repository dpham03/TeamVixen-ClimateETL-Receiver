-- Reproduce builder Q05 using window functions.

WITH summary AS (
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
)
SELECT DISTINCT *
FROM summary
WHERE fatalities > 0
ORDER BY fatalities DESC, reported_damage_usd ASC NULLS LAST;