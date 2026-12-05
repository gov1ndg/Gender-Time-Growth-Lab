# Donovan-Lu-Schoellman LFS Harmonisation

Source: Donovan, Lu & Schoellman (forthcoming, QJE),
"Labor Market Dynamics and Development."
Replication data: `DLS_dataexplaination_appendix.pdf` + country cleaning `.do` files.
Live data and aggregates: https://www.lfsdata.com

---

## Files in this folder

| File | Description |
|---|---|
| `pipeline_guide.md` | Full walkthrough of the 5-step harmonisation pipeline with Stata code snippets, design decisions, and what to reuse |
| `variable_dictionary.csv` | Every variable in the output `AdjPanel_[Country].dta` — type, values, description, and relevance for female labour supply research |

---

## Quick orientation

Donovan et al. take rotating-panel LFS data from ~50 countries and harmonise
them into a common panel dataset where the unit of observation is a person
observed in two consecutive quarters. The key output is an **employment
transition** — did this person move from self-employment → wage work, or from
inactivity → employment, or stay put?

For the Gates project, the most useful things are:

1. **The harmonisation template** (`0_conceptual.do`) — a commented Stata
   shell showing every variable you need to define and how. Use this as a
   starting point for any new country.

2. **The crosswalk files** — `occupation.dta` (national codes → ISCO-08) and
   `sector.dta` (ISIC → IPUMS indgen) — reusable directly.

3. **The India cleaning code** — the richest country template because it also
   captures marital status, children under 4 and 14, unpaid family work, and
   the partner's employment, earnings, education, occupation, and industry.
   These are the variables that matter most for female labour supply analysis.

4. **The weight raking script** (`0_ExPost_Weighting.do`) — post-stratification
   to make a matched panel representative of the cross-section.

---

## Employment states at a glance

```
B  Self-employed    Proprietors, own-account workers,
                   unpaid family workers ≥ 15 hrs/week
W  Wage worker     Employed by someone else for pay
U  Unemployed      No job + actively searching + available (ILO 3-part test)
N  Inactive        Students, homemakers, retired, discouraged workers
```

Transitions are written as two letters — `NW` = moved from inactive to
wage employment. The 16 possible transitions form a 4×4 matrix.
See `pipeline_guide.md` for full detail.

---

## Country coverage

~50 countries, mostly 2000s–2020s. Includes Sub-Saharan Africa (South Africa,
Botswana), South Asia (India PLFS 2017–18), MENA (Palestine, Egypt), Latin
America (Argentina, Bolivia, Brazil, Chile, Colombia, Costa Rica, Dominican
Republic, Ecuador, Guyana, Mexico, Nicaragua, Paraguay, Peru), Europe (most
EU countries plus UK, Switzerland), and selected others (Georgia, Mongolia,
Philippines, USA).
