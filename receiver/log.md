# Receiver log: [system name]

**Receiving team:** [Team Vixen] · **Builders:** [Team Prancer]  
**Video (5 minutes or less):** [link to CMU Box or Panopto]

> **What goes here:** about one page of evidence that you can run and extend the system
> you received. Write it as you go, not at the end. Delete these notes before you tag
> `receiver`.

## Cold start

> What you ran from the documentation alone, in order, before asking the builders
> anything, and where you got stuck.

| Step | Instruction followed | What happened |
|---|---|---|
| 1 | | |

## Refresh

> The command you ran, and the row counts before and after.

## Reproduction

We reproduced `q05-fatalities-vs-damage.sql` (fatalities and property damage by storm type). We rewrote it with window functions instead of `GROUP BY` ([`receiver/queries/q05-reproduction.sql`](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/receiver/queries/q05-reproduction.sql)). The input is 120938 storm events in the six query states, from 2015/01/01 to 2025/12/31. The builders' query returned 29 storm types, and our version returned 29. For a checked value, Rip Current has 512 events, 351 fatalities and $0 property damage in both. The two-way `EXCEPT` test ([`receiver/queries/tests/q05-reproduction-test.sql`](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/receiver/queries/tests/q05-reproduction-test.sql)) returned 0 rows, so the two results match. Prancer did not save their output, so we compared against their query run on the current data.

## Design Decisions

Prancer's system is a PostgreSQL database (`prancer` schema on `mads_f26`), used to price weather risk, plan claims adjusters for storm season, and review high-loss events. The client scope is eight states: TX, LA, AL, GA, FL, SC, NC and VA. The `prancer` schema is 4865 MB, about 60% of the 8 GB budget.

| Source | Loader | Table(s) | Coverage | Refresh |
|---|---|---|---|---|
| NOAA Storm Events | `refresh_storms.py` | `storm_events` | 1996 onward, nominal USD damage | Monthly |
| NHC HURDAT2 | `refresh_hurricanes.py` | `hurdat_storms`, `hurdat_tracks` | Atlantic storms 1980 onward | Seasonal |
| GHCN-Daily | `refresh_ghcn.py` | `stations`, `observations` | Yearly files, plus up to 14 days of the current year | Daily |
| NWS API | `refresh_nws.py`, `refresh_nws_alerts.py` | `nws_observations`, `nws_alerts` | Last 3 days, one reading per station-hour | Hourly |
| Census ACS 5-year | `refresh_census.py` | `county_demographics` | 2024 county population, income and housing | Annual |

| Decision | How it works and evidence | Would we keep it? |
|---|---|---|
| **1. Eight states are loaded, but the handed-off queries report six.** | Every loader keeps the eight states, but q01–q08 filter to six (no AL or VA). During follow-up discussions, the builders explained that some queries in the `handoff` tag were outdated. | **Change.** We would make the query scope consistent. Our new R03 query includes all eight states, but we did not change the original queries. |
| **2. One transaction per file or source, and only successes are logged.** | Each loader stages rows with `COPY`, validates them, updates only the rows that changed, and logs a success in `ingestion_runs`, all in one transaction. Files that were already loaded are skipped, and a revised NOAA file has a new name, so it is reloaded. Failures are not logged, and API loads commit in batches, so a rerun repeats the whole window. | **Keep the transactions, improve logging.** Reruns are safe because nothing is inserted twice. Would add logging failures and completed API batches to make interrupted refreshes easier to diagnose and resume. |
| **3. One loader per source, each with its own connection and transaction.** | `src/refresh.py --source <name\|all>` runs one loader per source so each feed can be run and debugged separately. | **Keep.** It is easy to rerun one source. Also, it is good to refresh each as NWS uses a three-day lookback, while the other sources have different update schedules.|
| **4. County FIPS connects the sources, but identifiers are left NULL when a county cannot be determined.** | Storm events, stations, demographics and alerts all carry `county_fips`. Unmatched counties are not forced into misleading joins. Storm events only get `county_fips` when they are reported by county, and forecast-zone events stay NULL since a zone is not one county. | **Keep.** Leaving unmatched county identifiers as NULL is better than assigning an incorrect county. |

## Improvement

**Client need:** The original queries provided general comparisons of weather-related risk, but we wanted to give underwriters more specific information about high-risk seasons, catastrophe trends, counties, and storm types.

**What we changed:** We developed four additional SQL queries and corresponding validation tests without modifying the schema or ingestion pipelines.

| Query | Client question | Window function | Test |
|---|---|---|---|
| [`r01-hail-season-ranking.sql`](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/receiver/queries/r01-hail-season-ranking.sql) | How does hail exposure vary by season? Ranks hail seasons within each state to identify periods of higher exposure. | `RANK()` of seasons in each state | [`tr01-hail-season-ranking.sql`](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/sql/tests/tr01-hail-season-ranking.sql): tr01 checks that the season with the highest count receives rank 1. |
| [`r02-billion-dollar-decade-trend.sql`](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/receiver/queries/r02-billion-dollar-decade-trend.sql) | Is there a trend in billion-dollar storm events per decade? Calculates annualized rates of billion-dollar storm episodes and changes between decades. | `LAG()` of episodes per year | [`tr02-billion-dollar-decade-trend.sql`](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/sql/tests/tr02-billion-dollar-decade-trend.sql): tr02 checks the rate differences between decades. |
| [`r03-county-damage-rank-by-state.sql`](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/receiver/queries/r03-county-damage-rank-by-state.sql) | Which counties have the highest damage per resident? Identifies the top three counties per state by reported storm damage per resident. | `RANK()` within each state | [`tr03-county-damage-rank-by-state.sql`](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/sql/tests/tr03-county-damage-rank-by-state.sql): TR03 independently verifies the rankings without window functions. |
| [`r04-fatality-damage-persistence.sql`](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/receiver/queries/r04-fatality-damage-persistence.sql) | Which storm types consistently have low reported property damage relative to fatalities? Compares annual damage per fatality against annual benchmarks to identify recurring patterns. | `SUM() OVER (PARTITION BY year)` benchmark | [`tr04-fatality-damage-persistence.sql`](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/sql/tests/tr04-fatality-damage-persistence.sql): tr04 independently calculates the benchmarks using `GROUP BY` and `JOIN` |

**Before:** The builders' Q01–Q08 did not provide seasonal rankings, annualized catastrophe trends, within-state county rankings, or comparisons of fatality-damage relationships across multiple years.

**After:** Our new queries added these analyses. R03 and R04 were independently verified by their corresponding tests, which returned 0 rows. R03's `EXPLAIN ANALYZE` output also reported an execution time of approximately 154 ms.

## AI

- **Receiver AI extension:** Used AI for two receiver queries [`ai/AI-LOG.md`](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/ai/AI-LOG.md).
  - **r03 and tr03 (Claude, December 1):** Kept the `RANK() OVER (PARTITION BY state_fips)` design, asked for both files to be simplified, and wrote all explanation text ourselves. The test recomputes each county's rank by counting, with no window function, and returns 0 rows ([prompt](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/ai/prompts/2026-12-01-r03.txt), [test output](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/ai/evidence/tr03-test-output.txt), [EXPLAIN ANALYZE, 154 ms](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/ai/evidence/r03-explain-analyze.txt)).
  - **r04 and tr04 (ChatGPT, December 2):** Kept the window-function approach, simplified the query, and removed extra columns. tr04 recalculates the yearly benchmarks with `GROUP BY` and a join and returns 0 rows ([prompt](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/ai/prompts/2026-12-02-r04.txt), [tr04](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/sql/tests/tr04-fatality-damage-persistence.sql)).
- **Check of a builder AI-assisted piece:** Checked Prancer's November 15 Gemini-assisted `transform_storms()`. We made sample NOAA records, worked out the expected values by hand, and ran them through the function. All three checks passed: damage conversion, removing bad coordinates, and building county FIPS. Forecast-zone records were not tested. Evidence: [verification script](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/ai/evidence/check_storm_transform.py), [test output](https://github.com/dpham03/TeamVixen-ClimateETL-Receiver/blob/receiving/ai/evidence/storm-transform-output.txt).