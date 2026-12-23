# Notes on every choice

ECLAC analysis in the style of the Growth Lab deck of 11 December 2026 ("Time use and development",
prepared for Ricardo Hausmann), following his guidance of 17 December: prices and quantities of
women's work, one country at a time. Page: https://gov1ndg.github.io/Gender-Time-Growth-Lab/eclac/analysis/

## Layout
- `PREREG.md`: reading rules for exhibits 2 and 6, committed before any result (commit 8f6e976).
- `R/prep.R`: builds `data/eN_*.csv` from `eclac/data/clean/timeuse_long.csv` and `labour_long.csv`.
- `R/eN_*.R`: one chart per script, reading only its prepared CSV, saving to `plots/`.
- `R/_setup.R`: shared style. The deck used the Growth Lab `gl_graph.R`, which was not available;
  this is a close copy (no title or source inside the image, neutral greys, one highlight colour).
- `report/index.qmd`: the page; every number in its text is computed from `data/`.
- `run_analysis.R`: runs prep, every chart and the page. `Rscript eclac/analysis/run_analysis.R`.

## Data
- Time use: CEPALSTAT 2503 (total working time; weekly hours averaged over people 15+ who did any
  work), 3201 (SDG 5.4.1; share of the day over everyone 15+), 3830 (UN SDG database version),
  2591 and 2506 (by income quintile and area), 2648 (by children, ages 20 to 44).
- Labour market: ECLAC household-survey series (BADEHOG), tidied by `eclac/R/02_tidy.R` into
  `labour_long.csv`: 120 participation, 2287 labour income of the employed in multiples of the poverty
  line, 2296 women-to-men income ratio, 119 urban unemployment, 252 urban low-productivity jobs,
  136 employment by category, 2679 by sector productivity, 2323 women's main-job hours by children,
  2677 and 5531 people outside the labour force for domestic and care work.
- Everything is ECLAC's published aggregate. No microdata; no new download.

## Choices, exhibit by exhibit
1. **Pairs.** For each country, the most recent group of 2503 rounds sharing survey and coverage notes
   (the like-for-like rule of the main ECLAC page); first and last round of the group. SDG pairs apply
   the same rule within 3201. ECLAC's source tags in 3201 cite Mexico's ENUT (1329) for Brazil 2019 and
   Guatemala 2019 and 2022, which is not credible; the 2503 pairs use the corrected survey ids.
   Guatemala 2022 is flagged † (unverified against INE's ENEI 2022 report).
2. **Absorption.** Rule in PREREG.md. Participation (120, national, 15+) and main-job hours (2323,
   national, all households) taken at the nearest survey year within one year of each round.
3. **Within country.** Latest round of 2591 and 2506 per country; women only on the chart.
4. **Checks.** 3201 against 3830 at all areas, ages 15+, same country, year and sex. Instrument read
   from the survey's name ("module", "chapter", household or living-conditions survey, PNAD, multiple
   purpose, gender equality survey = module; otherwise a dedicated time-use survey). The microdata
   cross-check against the project's LatAm aggregates was not run: `latam_summary.csv` was not available.
5. **Coverage.** Time-use rounds are years with 2503 or 3201; labour years have both 120 (national)
   and 2287 for women.
6. **Prices and quantities.** Rule in PREREG.md. 17 countries with national series in both 120 and
   2287 (Argentina's series are urban only, Cuba has none). Income is published to one decimal of a
   poverty line, so changes under about 5 percent sit within rounding; the rule's threshold is 5 percent.
   Survey changes inside these series (for example Brazil's move from PNAD to PNAD Continua in 2012)
   are not adjusted for. Venezuela and Nicaragua end in 2014.
7. **Slack.** 252 "Total employed in low-productivity" and 119 "Total" schooling, women and men, urban.
   No NAIRU: ECLAC publishes none, and a trend estimate on these short series would add little.
8. **Where women work.** 136, national; first and latest year per country.
9. **Children.** 2323 "No children" against "One or more children" (aged 0 to 5), national, latest year;
   2648 women, households without children against with children under 5, latest round.

## Limits
- ECLAC's time-use hours are weekly averages over people who work; the deck's are per adult per day.
  Levels are not comparable with the deck; changes within a country are.
- Seven time-use pairs: counts, no slopes or tests.
- 2287 is monthly income per employed person, not an hourly wage.
- 252, 119 and 149 are urban only.
- ECLAC advises against comparing or averaging countries; every reading is within one country.

## Open
- Cross-check ECLAC against the project's LatAm microdata aggregates (Colombia, Peru, Uruguay, Argentina).
- Add GDP per person (CEPALSTAT or WDI) to place countries on the deck's income axis.
- Use 2677 and 5531 for the participation margin behind exhibit 9.
- Check Guatemala 2022 against INE Guatemala's ENEI 2022 report.
