# Time-Use Data Atlas

Where time-use survey data exists, how recent it is, how many rounds each country has,
how it is classified and how it can be accessed. Built for the Growth Lab project on
female labour supply and time use.

The page shows a world map with two views (recency of the latest round; depth, the
number of rounds), a diaries-only toggle, a country panel listing every round, a
classification-schemes tab and CSV/JSON downloads.

## What is in this repo

```
data/atlas/            THE ATLAS DATA. Four tables; edit these (or their Excel/Sheets copy).
  countries.csv        one row per country on the map
  rounds.csv           one row per survey round
  papers.csv           papers and how each classifies time use
  country_papers.csv   which papers use which country's own data
data/sources/          snapshots of the sheets the data was compiled from (xlsx + one CSV per tab)
  gl-gates-govind/           GL Gates Govind (Google Sheet): Survey Rounds, Country Coverage, Gap Table...
  tracker-with-literature/   the merged data tracker with the literature columns (2 Dec 2026)
site/template.html     the page; its data is injected at {{ATLAS_DATA}}
site/countries-50m.json  world map shapes (Natural Earth 1:50m, TopoJSON)
scripts/               build, fetch, check, Excel export/import
tests/                 checks that the data still rebuilds the reference atlas
sources.json           where each source sheet lives
.github/workflows/     builds and tests on every push; can deploy to GitHub Pages
```

## Quick start

```bash
pip install -r requirements.txt
python scripts/build.py          # writes dist/index.html
cd dist && python -m http.server 8000   # open http://localhost:8000
```

Open it through the little server, not by double-clicking: the page loads the map
file with `fetch`, which browsers block for local files.

## How the data flows

```
source sheets (Google Sheets / Excel)
   │  scripts/fetch_sources.py      refresh snapshots in data/sources/
   ▼
data/sources/  ──  scripts/check_sources.py  ──►  reports/source_check.md
                   (what the sheets have that the atlas lacks, and disagreements)
   │  you decide what to add or fix
   ▼
data/atlas/*.csv   (or atlas_data.xlsx / a Google Sheet with the same four tabs)
   │  scripts/build.py
   ▼
dist/index.html  ──►  GitHub Pages (or wherever you host it)
```

**Why there is a curated layer between the sheets and the page.** The atlas is not a
mechanical copy of one tab. It merges the Survey Rounds tab (Charmes et al. 2025
Table 1, IPUMS MTUS samples, the Gap Table), the tracker's tab 02 (dataset names,
access, literature columns) and the survey years in Bridgman et al. 2018, with
judgement calls on duplicates and access. The scripts that did that merge for the
claude.ai version were not kept, so `data/atlas/` was recovered from the published
page (`scripts/extract_from_page.py`) and is now the source of truth. The test suite
proves it rebuilds that page's data exactly (and, before the Pages download fix
below, the page byte for byte).

## Common jobs

### Edit the data in Excel or Google Sheets

```bash
python scripts/export_xlsx.py            # writes atlas_data.xlsx (four sheets)
# edit in Excel, or upload to Google Drive and open as a Google Sheet
python scripts/import_xlsx.py atlas_data.xlsx      # or: gsheet:<spreadsheet id>
python scripts/build.py
git diff data/atlas                       # review, then commit
```

You can also build straight from the sheet without importing:
`python scripts/build.py --source gsheet:<spreadsheet id>` (credentials: see below).

### Add a survey round

Add a line to `data/atlas/rounds.csv`:

| column | meaning |
|---|---|
| iso3 | country code; must exist in countries.csv |
| year_label | as shown, e.g. `2021` or `2005-06` |
| start_year, end_year | fieldwork years (numbers) |
| dataset | survey name |
| instrument_rank | 6 stand-alone diary, 5 diary, 4 diary or list (not checked), 3 light diary, 2 recall questions |
| access_rank | 6 open download, 5 free account, 4 licensed, 3 on request, 2 not public, 1 not checked |
| access_detail | free text shown in brackets, e.g. `KeNADA login` |
| scheme_labels | classification schemes the round is coded to, separated by ` \| `. Reuse existing labels exactly: the schemes tab counts rounds by label (see FAM in template.html) |
| legacy_flag | carried over from the original build (0, 1 or 2); the page does not read it. Use 1 if unsure |

Order doesn't matter: rounds are sorted by year within each country at build time.
A new country needs a row in countries.csv (un_numeric is the ISO 3166 numeric code,
which links it to the map shape). Then run the tests: they will fail because the data
changed on purpose, so refresh the reference with
`python tests/test_rebuild.py --update-reference` and commit both.

### Refresh the source snapshots

```bash
python scripts/fetch_sources.py                     # downloads both sources
python scripts/fetch_sources.py --only gl-gates-govind --xlsx path/to/download.xlsx
python scripts/check_sources.py                     # then read reports/source_check.md
```

Downloading needs one of: `GOOGLE_SERVICE_ACCOUNT_JSON` (a service account's key,
with the sheet shared to its email; `pip install google-auth requests`), or
`GOOGLE_OAUTH_TOKEN` (e.g. `gcloud auth print-access-token`), or a sheet shared as
"anyone with the link". Without any, download the workbook by hand
(File > Download > xlsx) and pass it with `--xlsx`. If a download fails, the committed
snapshot is kept.

### Add a new layer or view

The page logic is plain JavaScript in `site/template.html`:

- `RB` and `DB` set the colour bins for the recency and depth views; `bin()` picks one.
- A new map view is a new `<button class="tab" data-view="...">` plus a branch in
  `bin()`/`render()` that colours countries from `C[iso].ds` (the rounds).
- New per-round fields: add a column to rounds.csv, append it to the `ds` list in
  `to_page_data()` in `scripts/atlas_data.py` (index 9 onward, so existing indexes
  keep working), then read it in the template.
- New per-country fields: add a column to countries.csv and a key in `to_page_data()`.
- Scheme families for the schemes tab live in `FAM` and `TAG` in the template.

Larger additions (a second dataset, e.g. labour-force indicators for Lucila's
diagnostic tree) fit best as a new table in `data/atlas/` and a new key in the page
data, so the time-use tables stay untouched.

## Hosting

The workflow builds and tests on every push and attaches the built site to each run
(Actions tab > run > Artifacts > atlas-site), even while the repo is private.

To serve it on GitHub Pages:
1. Pages from a **private** repo needs a paid GitHub plan (Pro, Team or Enterprise).
   On the free plan the repo has to be **public**, and then every file here is public,
   including `data/sources/` (see below).
2. Settings > Pages > Source: **GitHub Actions**.
3. Settings > Secrets and variables > Actions > Variables: add `DEPLOY_PAGES` = `true`.
4. Push to main (or re-run the workflow). The site appears at
   `https://<user>.github.io/time-use-atlas/`.

### Before anything here goes public

- `data/sources/` holds team working files: the GL Gates Govind tabs (including the
  Papers & Data Tracker and Data Inventory) and the merged tracker, whose tabs include
  Grace's access and outreach plan. Agree with the team before publishing them, or
  publish only `dist/` from a separate public repo.
- The page's notes link to the tracker's Google Drive file, which is shared as
  "anyone with the link"; a public page would make that link public too.
- The atlas content itself is compiled from published sources (Charmes et al. 2025,
  UN Women 2026, IPUMS, Eurostat, national offices), with access notes from the team
  tracker.

## Known gaps (from the 5 Dec 2026 version)

- SDG 5.4.1, Bick et al. and Gethin and Saez country lists are not mapped.
- Gottlieb et al. 2024 is mapped for only a few countries (their list is in an appendix).
- Instrument type is unchecked for most Charmes rows; access is unchecked for many rounds.
- HETUS 2010 rounds read "Free account" (from the tracker's "access through form
  submission"), while the Survey Rounds tab says "Licensed or application"; Eurostat
  HETUS microdata needs an institutional application. See reports/source_check.md.
- Réunion has no map shape.
