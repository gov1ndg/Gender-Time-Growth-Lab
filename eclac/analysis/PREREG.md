# Reading rules, written before the results

Written 23 Dec 2026, before any exhibit in this folder was computed. Committed on its own so
the history shows it came first. The exhibits report what these rules say, whichever way it
comes out. Anything not set here is labelled exploratory.

## Exhibit 2: does freed time go into paid work?

**Pairs.** Every country with two rounds of indicator 2503 from the same survey with the same
coverage notes (like for like, as on the ECLAC page); if a country has more than one such pair,
the first and last round of its most recent like-for-like group. Expected: about 7 pairs.

**Measures, women aged 15+.** Change in unpaid hours a week and in paid hours a week between
the two rounds (2503; averages over people who did any work). Change in participation (120,
national, 15+) and in main-job hours of employed women (2323, national, all households) between
the same two years, taking the nearest household-survey year within one year of each round.

**Reading rule.** A pair counts as *absorbed* if unpaid hours fell and paid hours rose by at
least half the fall. *Not absorbed* if unpaid hours fell and paid hours rose by less than half
the fall, or fell. Pairs where unpaid hours rose are reported separately. With fewer than 10
pairs no slope or test is computed: the result is the count of absorbed and not absorbed pairs,
and the median of paid change over unpaid change.

## Exhibit 6: wages and participation, one country at a time

**Measures, per country, every year with both series.** Quantity: women's labour force
participation, national, 15+ (120). Price: average monthly labour income of employed women, all
job types, in multiples of ECLAC's poverty line (2287), which is comparable over time within a
country. Relative version: women's minus men's participation against the women-to-men income
ratio, national, all schooling levels (2296).

**Periods.** For each country, the change from the first to the last year with both series, and
separately the change within each of two halves: up to 2014 and from 2015 (each country's first
and last year inside each half, if a half has two years or more).

**Reading rule** for a period, with participation change dQ in percentage points and income
change dP in percent:
- dQ > +1 and dP > +5: *both up*, read as demand pulling women in;
- dQ > +1 and dP <= +5: *quantity up, price flat or down*, read as supply outrunning demand;
- dQ < -1 and dP > +5: *quantity down, price up*, read as supply pulling back;
- dQ < -1 and dP <= +5: *both down or flat*, read as demand falling;
- |dQ| <= 1: *participation flat*, no reading.

These are readings of a sign pattern, not identification: income per employed woman also moves
with hours, composition and who enters work. Each country is read on its own; no pooled
regression and no cross-country average.

## Not pre-registered (descriptive)

Exhibits 1, 3, 4, 5, 7, 8 and 9 describe published figures and carry no test.
