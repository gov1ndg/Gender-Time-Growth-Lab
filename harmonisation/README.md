# Harmonisation

Methods and crosswalks for harmonising time-use and labour force survey data
across countries. Built for the Growth Lab Gates project on female labour supply
and time use. Designed to grow as new data sources are added.

---

## Folder structure

```
harmonisation/
├── README.md               this file
├── bridgman/               time-use activity-code crosswalk
│   ├── README.md           full documentation
│   ├── activity_crosswalk.csv   flat mapping: (country, year, raw_code) → category
│   ├── country_coverage.csv     one row per country-year
│   └── parse_bridgman.py   script that generated the CSVs from MATLAB source files
└── donovan/                LFS harmonisation pipeline
    ├── README.md           orientation
    ├── pipeline_guide.md   step-by-step guide with Stata code and design decisions
    └── variable_dictionary.csv  all output variables with definitions
```

---

## Two pillars

### 1. Bridgman — time-use activity codes

Bridgman, Duernecker & Herrendorf (2018) harmonised country-year time-use
surveys (65 MATLAB scripts in the replication package, 1964–2014) into five aggregate categories: **Market Work, Home Work,
Personal Care, Leisure, Education**. Their mapping was encoded in MATLAB scripts.
`bridgman/activity_crosswalk.csv` makes those mappings human-readable and
machine-readable as a flat CSV.

**Use this when:** you have raw TUS diary data and need to decide which activity
codes go into which aggregate bucket. Start from the crosswalk for countries
already in Bridgman; build on the taxonomy for new countries.

### 2. Donovan — labour force survey pipeline

Donovan, Lu & Schoellman (forthcoming, QJE) harmonised rotating-panel LFS data
from ~50 countries to study labour market flows. Their pipeline covers:
employment state harmonisation (B/W/U/N), Barro-Lee education bins, ISCO-08
occupation crosswalk, IPUMS industry crosswalk, and longitudinal weight raking.

**Use this when:** you have raw LFS data and need to harmonise employment status,
hours, earnings, education, occupation, or sector for a new country. The India
cleaning code is the richest template for female labour supply because it also
captures marital status, children, and partner variables.

---

## What to add next

This folder is designed to grow. Candidates for future additions:

| Folder | Contents |
|---|---|
| `icatus/` | ICATUS 2016 (UN standard) activity classification and country mappings |
| `hetus/` | HETUS (Harmonised European TUS) activity classification |
| `ipums-mtus/` | IPUMS Multinational Time Use Study variable dictionary and country coverage |
| `ilo-atlas/` | ILO time-use country coverage and instrument reference |
| `new-countries/` | Hand-built crosswalks for countries not in Bridgman or Donovan |

---

## How the two pillars connect

Bridgman covers **time use** (what people do with their time) but not labour
market dynamics. Donovan covers **labour market flows** (how people move between
employment states) but not time use. For the Gates project, the natural bridge
is to merge at the country × year × age-group × sex level:

- Bridgman → hours in home work and market work by sex and age
- Donovan → employment transitions (NW, NB, WN, BN) by sex and age

Neither dataset has individual-level panel data linking time use to employment
transitions — building that link is the methodological frontier.
