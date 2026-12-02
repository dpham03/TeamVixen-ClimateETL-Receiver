-- Question:   Which counties have the highest reported storm damage per resident, within each state?
-- Client use: Each state's underwriters review pricing first in their state's top three counties.
-- Row unit:   One county in the top three of its state, 2015-2025.
-- Excludes:   Other states, events outside 2015-2025, unmatched counties, and counties with no population or no damage.
-- Test:       sql/tests/tr01-county-damage-rank-by-state.sql

WITH county_damage AS (
  SELECT e.state_fips, d.county_fips, d.county_name,
         SUM(e.damage_property_usd) / d.population AS damage_per_person
  FROM prancer.storm_events AS e
  JOIN prancer.county_demographics AS d USING (county_fips)
  WHERE e.state_fips IN ('48', '22', '01', '13', '12', '45', '37', '51')
    AND e.begin_ts >= DATE '2015-01-01'
    AND e.begin_ts <  DATE '2026-01-01'
    AND d.population > 0
  GROUP BY e.state_fips, d.county_fips, d.county_name, d.population
  HAVING SUM(e.damage_property_usd) > 0
),
ranked AS (
  SELECT *, RANK() OVER (PARTITION BY state_fips ORDER BY damage_per_person DESC) AS state_rank
  FROM county_damage
)
SELECT state_fips, state_rank, county_fips, county_name,
       ROUND(damage_per_person, 2) AS damage_per_person
FROM ranked
WHERE state_rank <= 3
ORDER BY state_fips, state_rank;
