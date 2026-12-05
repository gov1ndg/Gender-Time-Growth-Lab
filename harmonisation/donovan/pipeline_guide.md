# Donovan-Lu-Schoellman LFS Harmonisation: Pipeline Guide

Source: Donovan, Lu & Schoellman (forthcoming, QJE),
"Labor Market Dynamics and Development."
Replication package: `/Users/govind/Desktop/Replication/Donovan/DLS/`
Data documentation: `DLS_dataexplaination_appendix.pdf` (40 pp.)

---

## What this paper does

It harmonises rotating-panel Labour Force Surveys from ~50 countries to study
how workers move between employment states across countries at different income
levels. The key output is a quarterly transition matrix between four states:
Self-employment (B), Wage work (W), Unemployment (U), Inactivity (N).

The harmonisation pipeline is the most reusable part for our project: it shows
exactly how to take a raw national LFS and produce a clean, comparable panel
with standardised variables for employment, hours, education, occupation, and
sector — plus household-level variables that matter for female labour supply.

---

## The four employment states

```
  B  Self-employed
     Proprietors, own-account workers, and unpaid family workers
     who work ≥ 15 hours/week. Includes employers (self-emp who
     hire others) and own-account workers (self-emp who do not).

  W  Wage worker
     Works for someone else for pay.

  U  Unemployed
     Three-part ILO test: (1) no job; (2) actively looked for
     work in the last 4 weeks/month; (3) available to start now.
     Temporarily absent from a job (sick, holiday) → stays in B or W.
     Laid off → U.

  N  Not in labour force (Inactive)
     Everyone else: students, homemakers, retired, discouraged workers.
```

Employment transitions are written as two-letter codes — the state at t=0
followed by the state at t=1 — giving 16 possible transitions:

```
BB  BW  BU  BN
WB  WW  WU  WN
UB  UW  UU  UN
NB  NW  NU  NN
```

The paper focuses on **EU** (employment → unemployment), **EN** (employment →
inactivity), **UE** (unemployment → employment) and **NE** (inactivity →
employment) as the four key flows. For female labour supply, **NW** and **NB**
(entries into wage or self-employment from inactivity) and **WN** / **BN**
(exits) are of primary interest.

---

## Five-step pipeline

### Step 1 — Read and harmonise raw LFS → cross-section

**What:** Ingest the raw survey file(s) for a country. Harmonise variables to
a common schema. Save `CrossSection_[Country].dta`.

**Key design decisions:**

- **Age range:** Keep ages 16–65 only. Drop outside this window early.
- **Education → 7 Barro-Lee bins:**
  `1=No primary | 2=Some primary | 3=Primary complete |
   4=Some secondary | 5=Secondary complete | 6=Some tertiary | 7=Tertiary complete`
  Most countries need bespoke recoding from their national scheme.
- **Occupation → ISCO-08:** Use the crosswalk file `occupation.dta`
  (in `Donovan/DLS/Country cleaning codes/`) which maps national codes → 2-digit
  ISCO (`isco2`) and 1-digit ISCO (`occisco`).
- **Industry → IPUMS indgen:** Use `sector.dta` to map national ISIC codes to
  the 15-category IPUMS industry scheme, then collapse to `sector_ams`
  (1=Agriculture, 2=Manufacturing, 3=Services).
- **Urban:** Keep as a flag but results are urban-only by default.
- **Formal:** 1 if the firm pays into social benefits on the worker's behalf.
  Set to missing if unavailable.

**Output schema (key variables):**

| Variable | Type | Description |
|---|---|---|
| `country` / `ccode` | str | Country name and ISO3 code |
| `year` / `qtr` / `date` | num | Stata quarterly date (`%tq`) |
| `age` / `agebin` | num | Age in years; floor(age/10) for bins |
| `sex` | 0/1 | 1=male, 0=female |
| `edu` | 1–7 | Barro-Lee education bin |
| `urban` | 0/1 | Urban=1 |
| `emp` | 1–4 | Employment state B/W/U/N as 1/2/3/4 |
| `hours` | num | Weekly hours worked (emp=1 or 2 only) |
| `earnings` | num | Monthly labour earnings (emp=1 or 2 only) |
| `years_employed` | num | Tenure at current job (years) |
| `sector` / `indgen` / `sector_ams` | num | Industry at original / IPUMS / AMS level |
| `occ` / `isco2` / `occisco` | num | Occupation at original / 2-digit / 1-digit level |
| `firmcheck` | 1–5 | Firm size: 1=solo, 2=2–5, 3=6–10, 4=11–49, 5=50+ |
| `formal` | 0/1 | Formal sector |
| `state_run` | 0/1 | Public employer |
| `search_length` | num | Unemployment duration (weeks) |
| `temp` | 0/1 | Temporary/fixed-term job |
| `employer` | 0/1 | Self-employed who employs others (vs. own-account) |
| `weight` | num | Cross-sectional survey weight |

**India-only extras** (key for female labour supply research):

| Variable | Description |
|---|---|
| `married` | Marital status (0=never, 1=currently, 2=widowed/divorced) |
| `kids4` | Number of household members aged ≤ 4 |
| `kids14` | Number of household members aged ≤ 14 |
| `fwork` | 1 if unpaid family worker |
| `stathh` | Position in household (1=head, 2=spouse) |
| `part_emp` / `part_hours` / `part_earnings` | Partner's employment, hours, earnings |
| `part_edu` / `part_occisco` / `part_indgen` | Partner's education, occupation, industry |

### Step 2 — Split into "old" and "new" quarterly panels

**What:** For rotation-panel surveys (where the same person appears in multiple
quarters), split the cross-section into two overlapping panels: the "old"
observations (quarters 1 to T-1) and the "new" observations (quarters 2 to T).
Then shift the "new" dates back by one quarter and rename all outcome variables
with a `_t1` suffix. Save `RawPanel_[Country].dta`.

**Why:** The goal is to match each person at t=0 to their own observation at
t=1 (one quarter later). Rotation schemes vary — some countries keep people for
2 consecutive quarters, others for 4+2 (in and out). If rotation group details
are known (`qis`), use them to restrict matching; otherwise fall back to
person-ID matching.

```stata
* "Old" data: quarter 1 through T-1
use cross_section, clear
keep if qis == 1          /* first appearance */
save cross_section_old

* "New" data: quarter 2 through T
use cross_section, clear
keep if qis == 2          /* second appearance */
replace date = date - 1   /* shift back so matching is on same date */
rename emp emp_t1
rename hours hours_t1
/* ... all time-varying variables ... */
save cross_section_new
```

### Step 3 — Match and validate

**What:** Merge old to new on `pid × date`. Validate matches on age (≤2 year
difference allowed) and sex (must be identical). Flag and drop bad matches and
unmatched observations.

**Key check:** After dropping bad matches, tabulate `badmatch` by year. If the
bad-match rate is > 10–15%, the rotation scheme is not being handled correctly —
revisit Step 2.

```stata
joinby pid date using cross_section_new, unmatched(master)

gen badage = (age_t1 - age > 2) | (age_t1 - age < -1)
gen badsex = sex_t1 != sex
gen badmatch = max(badage, badsex)

/* flag non-unique matches */
duplicates tag pid date if !badmatch & !nomatch, gen(indicator)
replace badmatch = 1 if indicator > 1

drop if badmatch | nomatch
```

### Step 4 — Post-stratify (rake) weights

**What:** The matched panel is a subset of the original survey — people who
happen to be observed in two consecutive quarters. This sample is not
necessarily representative of the cross-section. Raking re-weights it to match
the cross-sectional age×sex and education×employment cell counts.

**Why this matters:** Employment transitions are heterogeneous by age, sex, and
education. If the matched sample over-represents young educated males (who are
easier to match), transition rates will be biased. Raking corrects this.

```stata
/* rake on two dimensions simultaneously */
survwgt rake weight, ///
  by(bin1 bin2) ///       bin1 = agebin×sex, bin2 = edu×emp
  totvar(nbin1 nbin2) ///  target cell counts from cross-section
  gen(adj_weight) ///
  maxrep(100)
```

If the raking does not converge, it usually means a cell is empty in the
matched panel (e.g., very few unemployed tertiary-educated women). The fix is
to aggregate sparse education bins: the code collapses bins 1–3 → 3,
4 → 5, 6 → 7 before raking.

### Step 5 — Label and save AdjPanel

**What:** Final bookkeeping. Construct the `trans` variable (e.g., "BW"),
keep only the variables needed for analysis, label everything, and save
`AdjPanel_[Country].dta`.

```stata
gen trans = "B" if emp == 1
replace trans = "W" if emp == 2
replace trans = "U" if emp == 3
replace trans = "N" if emp == 4
replace trans = trans + "B" if emp_t1 == 1
/* ... etc ... */
```

---

## Occupation crosswalk

`occupation.dta` maps national occupational codes to ISCO-08 via a `std` key
that encodes the source scheme. Example:

```stata
gen std = "ISCO88-2_occisco_isco2"      /* India uses ISCO-88 2-digit */
merge m:1 std occ_temp using occupation.dta
```

The `std` string pattern is `[source_scheme]_[target1]_[target2]`. Supported
source schemes include ISCO-88 (1-digit and 2-digit), ISCO-08, and several
national schemes with custom crosswalks.

## Industry crosswalk

`sector.dta` maps ISIC codes to `indgen` (IPUMS 15-category scheme):

```
10  Agriculture   20  Mining   30  Food mfg   40  Textile mfg
50  Other mfg    60  Utilities  70  Construction  80  Trade
90  Transport   100  Communications  110  Finance  120  Services
```

Then `sector_ams` collapses this to:
- 1 = Agriculture (`indgen == 10`)
- 2 = Manufacturing (`indgen` 20–50)
- 3 = Services (`indgen` 60–120)

---

## Countries in the DLS dataset

~50 countries with rotating-panel LFS data, mostly 2000s–2020s. Grouped by
how data were obtained:

**Freely available online:** Albania, Bolivia, Chile (back to 1986), Costa Rica,
Dominican Republic, Ecuador, Georgia, Guyana, India (PLFS), Mexico (back to 1995),
Mongolia, Nicaragua, Palestine, Paraguay, Peru, South Africa, UK, USA (back to 1976).

**EU application required:** Most Eurostat countries (Austria, Bulgaria, Croatia,
Cyprus, Czech Republic, Denmark, Estonia, France, Greece, Hungary, Iceland,
Ireland, Italy, Latvia, Lithuania, Luxembourg, Malta, Netherlands, Poland,
Portugal, Romania, Slovak Republic, Slovenia, Spain, Sweden).

**Personal correspondence:** Argentina, Botswana, Brazil, Switzerland.

For India, only 2017–2018 PLFS data are used (the first wave with a rotating
panel design). The India script is the richest template for female labour
supply because it also captures marital status, children, and partner variables.

---

## What to reuse for the Gates project

| Component | How to reuse |
|---|---|
| `0_conceptual.do` | Template for any new country's LFS cleaning — copy and fill in the blanks |
| `occupation.dta` | Direct reuse — merge on `std` + national occupation code |
| `sector.dta` | Direct reuse — merge on `std` + national ISIC code |
| `0_ExPost_Weighting.do` | Direct reuse for raking matched-panel weights |
| India's partner/children variables | Copy the `preserve/restore` merge block to add household correlates to other countries |
| Employment state definitions | Adopt B/W/U/N as the standard for any new LFS harmonisation — consistent with ILO definitions |
