# Analytic lens: ECLAC time-use descriptives

## What the data are
Country-level averages that ECLAC compiles from national time-use surveys in Latin America
and the Caribbean. Two doors to the same statistics:

- **CEPALSTAT** (statistics.cepal.org), with a public API. Indicator 2503, *total working
  time by type of work and sex*: average hours per week, population aged 15+, split into paid
  work, unpaid work and their total, for women and men.
- **Gender Equality Observatory (OIG)** (oig.cepal.org). Its time-use indicators are *total
  work time* (OIG 2286, hours per week) and *time spent on unpaid domestic and care work*
  (OIG 2287, share of the day, the SDG 5.4.1 measure).

These are descriptive aggregates. They cannot identify causes and they carry no microdata.

## The questions
1. **The unpaid gap.** Women's minus men's weekly hours of unpaid domestic and care work;
   the ratio of the two; women's share of combined unpaid hours.
2. **The total burden.** Women's minus men's total working time, and how paid and unpaid
   hours make it up.
3. **The trade-off.** Women's unpaid hours against their paid hours across country-rounds.
   The descriptive face of the female labour supply question this project is about.
4. **Change over time.** The gap in countries with two or more survey rounds.
5. **Heterogeneity.** Income quintile, area, age or household type, wherever ECLAC's
   indicators carry those breakdowns.

## Rules for reading the numbers (from ECLAC's own metadata)
- **Do not compare countries or average them.** Surveys differ in instrument (stand-alone
  survey or module), activity list, reference period and age floor. ECLAC states the series
  is not comparable across countries and should not feed regional averages. Charts sort
  countries for legibility only.
- **Averages among participants.** Hours are divided by people aged 15+ who did any paid or
  unpaid work, not by the whole population.
- **Rounds within a country can differ.** Survey redesigns show up as breaks. Footnote ids
  are kept with every value (`notes_ids`) so a break can be checked.
- **Ratios travel better than gaps.** A ratio partly nets out how fully a survey counts
  unpaid work; gaps in hours are reported but read with that in mind.
- **Known quirk.** ECLAC attributes Guatemala 2022 to the source id of Mexico's ENUT. Kept
  as published and flagged.

## Checks the scripts run
- Paid + unpaid = total for each sex and country-round, to within rounding (warning if not).
- Each value keeps its source id and footnote ids from the API response.
