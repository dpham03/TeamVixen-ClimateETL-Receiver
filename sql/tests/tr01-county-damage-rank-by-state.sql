WITH r01 AS (
  SELECT county_fips, state_rank
  FROM (
    SELECT d.county_fips,
           RANK() OVER (PARTITION BY e.state_fips
                        ORDER BY SUM(e.damage_property_usd) / d.population DESC) AS state_rank
    FROM prancer.storm_events AS e
    JOIN prancer.county_demographics AS d USING (county_fips)
    WHERE e.state_fips IN ('48', '22', '01', '13', '12', '45', '37', '51')
      AND e.begin_ts >= DATE '2015-01-01'
      AND e.begin_ts <  DATE '2026-01-01'
      AND d.population > 0
    GROUP BY e.state_fips, d.county_fips, d.population
    HAVING SUM(e.damage_property_usd) > 0
  ) AS ranked
  WHERE state_rank <= 3
),
per_person AS (
  SELECT LEFT(t.county_fips, 2) AS state_fips, t.county_fips, t.damage / d.population AS dpp
  FROM (
    SELECT county_fips, SUM(damage_property_usd) AS damage
    FROM prancer.storm_events
    WHERE state_fips IN ('48', '22', '01', '13', '12', '45', '37', '51')
      AND begin_ts >= DATE '2015-01-01'
      AND begin_ts <  DATE '2026-01-01'
    GROUP BY county_fips
  ) AS t
  JOIN prancer.county_demographics AS d USING (county_fips)
  WHERE d.population > 0 AND t.damage > 0
),
counted AS (
  SELECT a.county_fips, 1 + COUNT(b.county_fips) AS counted_rank
  FROM per_person AS a
  LEFT JOIN per_person AS b ON b.state_fips = a.state_fips AND b.dpp > a.dpp
  GROUP BY a.county_fips
)
SELECT *
FROM r01
FULL JOIN (SELECT * FROM counted WHERE counted_rank <= 3) AS c USING (county_fips)
WHERE r01.state_rank IS DISTINCT FROM c.counted_rank;
