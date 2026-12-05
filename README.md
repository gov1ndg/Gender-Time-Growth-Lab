# Gender, Time and Growth Lab: Time-Use Data Atlas

A world map of time-use survey data: where it exists, how recent it is, how many
rounds each country has, how it is classified and how to get it.

**Live atlas:** https://gov1ndg.github.io/Gender-Time-Growth-Lab/

Pages on the same site: `countries.html` (filterable country table), `heatmap.html`
(country x year coverage), `bridgman.html` and `donovan.html` (how the two
harmonisations map raw data to categories) and `plan.html` (one-pager: what to do
for each source). See `docs/GUIDE.md`, "The other pages".

## What builds what

| This | builds this | with |
|---|---|---|
| `data/sources/gl-gates-govind/` (GL Gates Govind Google Sheet: Survey Rounds, Gap Table, Papers Data Map, Country Coverage) | the list of survey rounds, instruments and harmonised sets in `data/atlas/` | compiled by hand; `scripts/check_sources.py` flags what differs |
| `data/sources/tracker-with-literature/` (merged data tracker, tab 02 with the literature columns) | dataset names, access levels and the papers using each country in `data/atlas/` | same |
| `data/atlas/` (four tables: countries, rounds, papers, country_papers) | the atlas's data | `scripts/build.py` |
| `site/template.html` + `site/countries-50m.json` (page and world map shapes) | the atlas page `dist/index.html` | `scripts/build.py` |
| `site/pages/` + `harmonisation/` + the atlas tables | the other five pages | `scripts/build_pages.py` (called by `build.py`) |
| `dist/` | the live site | GitHub Actions (`.github/workflows/build.yml`) on every push to `main` |

`data/atlas/` is the source of truth for the page. The source sheets are kept beside
it so every figure can be traced back, and refreshed with `scripts/fetch_sources.py`.

## Run it

```bash
pip install -r requirements.txt
python scripts/build.py                  # build dist/index.html from data/atlas/
cd dist && python -m http.server 8000    # open http://localhost:8000
python -m pytest -q                      # check the data still rebuilds the reference atlas
```

## Folders

```
data/atlas/      the atlas data (edit these, or their Excel copy)
data/sources/    snapshots of the source sheets: .xlsx plus one CSV per tab
site/            page template and map shapes
scripts/         build, fetch sources, check sources, Excel export and import
tests/           rebuild checks against the 5 Dec 2026 reference
reports/         source_check.md: where the sheets and the atlas disagree
docs/GUIDE.md    full guide: editing in Excel or Google Sheets, adding rounds and layers
```

## Update the atlas

1. Edit `data/atlas/rounds.csv` (or run `scripts/export_xlsx.py`, edit `atlas_data.xlsx`
   in Excel or Google Sheets, then `scripts/import_xlsx.py`).
2. `python scripts/build.py` and look at the page.
3. `python tests/test_rebuild.py --update-reference`, then commit and push. The live
   site updates in a minute or two.

Details, column meanings and how to add a new map layer: [docs/GUIDE.md](docs/GUIDE.md).
