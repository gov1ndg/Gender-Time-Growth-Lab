# Notes on every choice

Scripts behind the labour market and comparable-pair charts on the ECLAC page,
https://gov1ndg.github.io/Gender-Time-Growth-Lab/eclac/ (sections 5 to 11). The page itself is
`eclac/report/index.qmd`; each chart there has a note on how it is built.

## Layout
- `R/prep.R`: builds `data/eN_*.csv` from `eclac/data/clean/timeuse_long.csv` and `labour_long.csv`.
- `R/eN_*.R`: one chart per script, reading only its prepared CSV, saving to `plots/`.
- `R/_setup.R`: shared style (no title or source inside the image, neutral greys, one highlight colour).
- `run_analysis.R`: runs prep and every chart. `eclac/run_all.R` calls it before rendering the page.
- `site/index.html`: a redirect from the old address, /eclac/analysis/, to /eclac/.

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

## Choices, chart by chart
- **e1 data, pairs.** For each country, the most recent group of 2503 rounds sharing survey and coverage
  notes (the like-for-like rule of the page); first and last round of the group. SDG pairs apply the same
  rule within 3201, converted to hours a day (share x 24). Guatemala 2022 is flagged † (unverified
  against INE's ENEI 2022 report). The pairs feed e2; e1 has no chart of its own.
- **e2, change in paid and unpaid hours.** The same pairs. Participation (120, national, 15+) and
  main-job hours (2323, national, all households) taken at the nearest survey year within one year of
  each round.
- **e3, within country.** Latest round of 2591 and 2506 per country; women only on the chart.
- **e4, checks.** 3201 against 3830 at all areas, ages 15+, same country, year and sex. Instrument read
  from the survey's name ("module", "chapter", household or living-conditions survey, PNAD, multiple
  purpose, gender equality survey = module; otherwise a stand-alone time-use survey).
- **e5, coverage.** Time-use rounds are years with 2503 or 3201; labour years have both 120 (national)
  and 2287 for women.
- **e6, participation and income.** 17 countries with national series in both 120 and 2287 (Argentina's
  series are urban only, Cuba has none). The chart's line joins 3-year centred averages; grey points are
  single years. `e6_periods.csv` gives two changes per country and period: first to last year, and the
  change implied by an OLS line through every year (participation in points, log income), with whether
  each slope's 95% interval excludes zero. The page treats changes under 1 point or 5% as little change:
  income is published to one decimal of a poverty line, so 5% is about the rounding at 2 to 3 lines.
  Survey changes inside these series (for example Brazil's move from PNAD to PNAD Continua in 2012)
  are not adjusted for. Venezuela and Nicaragua end in 2014.
- **e7, informality and unemployment.** 252 "Total employed in low-productivity" and 119 "Total"
  schooling, women and men, urban.
- **e8, where women work.** 136, national; first and latest year per country.
- **e9, children.** 2323 "No children" against "One or more children" (aged 0 to 5), national, latest
  year; 2648 women, households without children against with children under 5, latest round.

## Limits
- Seven time-use pairs: counts, no slopes or tests.
- 2287 is monthly income per employed person, not an hourly wage.
- 252 and 119 are urban only.
- ECLAC advises against comparing or averaging countries; every reading is within one country.

## Open
- Use 2677 and 5531 for women outside the labour force for care.
- Check Guatemala 2022 against INE Guatemala's ENEI 2022 report.
