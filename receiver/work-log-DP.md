# DP — Receiver handoff

## For Sukwoo (receiver log)

**Q05 reproduction:** I reran the builders' fatalities-versus-damage query and rewrote it using window functions instead of GROUP BY. The original returned 29 storm types. Rip Current had 512 events, 351 fatalities and $0 reported property damage. The six-state input contains 120,938 events, from 2015-01-01 02:28 UTC to 2025-12-31 10:00 UTC. I also wrote a bidirectional EXCEPT test to check for differences. Final reproduction row count and test result still need confirmation; no archived builder output was available for comparison.

- Reproduction: `receiver/queries/q05-reproduction.sql`
- Comparison test: `receiver/queries/tests/q05-reproduction-test.sql`

**AI extension:** R04 extends Q05 by comparing annual damage per fatality against annual benchmarks, retaining storm types with at least three comparable years. TR04 checks the calculation using GROUP BY and JOIN instead of window functions. Low property damage does not necessarily imply underreporting. See the receiving extension in `ai/AI-LOG.md` (ensure the paragraph is filled in).

**Builder AI check:** I tested the November 15 Gemini-assisted `transform_storms()` implementation using synthetic records. Damage conversion, invalid coordinate removal and county FIPS construction all passed. Forecast-zone geocoding was not tested. Link the builder-check section of `ai/AI-LOG.md` and evidence in `ai/evidence/check_storm_transform.py` and `ai/evidence/storm-transform-output.txt`.

## For Brendan (video)

You can use these queries for the demonstration:

- Builder: `sql/queries/q05-fatalities-vs-damage.sql`
- Receiver: `receiver/queries/r04-fatality-damage-persistence.sql`
- Test: `sql/tests/tr04-fatality-damage-persistence.sql` (expected zero rows; move here from `receiver/queries/tests/` if not already moved).

After refresh, confirm the final query/test results and let Sukwoo know if the reproduction counts or values change.
