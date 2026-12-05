"""Shared helpers: the atlas dataset as four tables, and how they turn into the page's data.

The four tables (data/atlas/*.csv, or sheets of the same names in an Excel workbook
or Google Sheet):

  countries       one row per country on the map
  rounds          one row per survey round (a survey in one fieldwork period)
  papers          one row per paper, with how it classifies time use
  country_papers  which papers use which country's own data

Row order matters in two places only: countries keep their file order in the page
data, and rounds are sorted by start year then end year within each country (ties
keep file order). Everything else is computed.
"""
import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data" / "atlas"

SCHEME_SEP = " | "

COLUMNS = {
    "countries": ["iso3", "name", "region", "income_group", "un_numeric", "extra_scheme_labels"],
    "rounds": ["iso3", "year_label", "start_year", "end_year", "dataset", "instrument_rank",
               "access_rank", "access_detail", "scheme_labels", "legacy_flag"],
    "papers": ["paper", "classification"],
    "country_papers": ["iso3", "paper"],
}

INSTRUMENT_RANKS = {6: "Stand-alone diary", 5: "Diary", 4: "Diary or list (not checked)",
                    3: "Light diary", 2: "Recall questions"}
ACCESS_RANKS = {6: "Open download", 5: "Free account", 4: "Licensed", 3: "On request",
                2: "Not public", 1: "Not checked"}


def _s(v):
    """Cell value as text ('' for empty)."""
    if v is None:
        return ""
    if isinstance(v, float) and v.is_integer():
        return str(int(v))
    return str(v)


# ---------- reading ----------

def read_csv_tables(folder=DATA):
    out = {}
    for name in COLUMNS:
        with open(Path(folder) / f"{name}.csv", newline="", encoding="utf-8") as f:
            out[name] = [{k: _s(v) for k, v in row.items()} for row in csv.DictReader(f)]
    return out


def read_xlsx_tables(path):
    import openpyxl
    wb = openpyxl.load_workbook(path, data_only=True, read_only=True)
    out = {}
    for name, cols in COLUMNS.items():
        if name not in wb.sheetnames:
            raise SystemExit(f"{path}: no sheet named '{name}' (need: {', '.join(COLUMNS)})")
        rows = list(wb[name].iter_rows(values_only=True))
        header = [_s(h).strip() for h in rows[0]]
        missing = [c for c in cols if c not in header]
        if missing:
            raise SystemExit(f"{path}: sheet '{name}' lacks columns {missing}")
        idx = {c: header.index(c) for c in cols}
        table = []
        for r in rows[1:]:
            if not any(_s(v).strip() for v in r):
                continue
            table.append({c: _s(r[idx[c]] if idx[c] < len(r) else None) for c in cols})
        out[name] = table
    return out


def read_tables(source=None):
    """source: None (data/atlas CSVs), a path to .xlsx, or 'gsheet:<spreadsheet id>'."""
    if source is None:
        return read_csv_tables()
    if source.startswith("gsheet:"):
        from fetch_sources import download_gsheet_xlsx
        tmp = ROOT / ".cache" / "atlas_data_from_gsheet.xlsx"
        download_gsheet_xlsx(source.split(":", 1)[1], tmp)
        return read_xlsx_tables(tmp)
    if source.endswith(".xlsx"):
        return read_xlsx_tables(source)
    return read_csv_tables(source)


# ---------- writing ----------

def write_csv_tables(tables, folder=DATA):
    Path(folder).mkdir(parents=True, exist_ok=True)
    for name, cols in COLUMNS.items():
        with open(Path(folder) / f"{name}.csv", "w", newline="", encoding="utf-8") as f:
            w = csv.DictWriter(f, fieldnames=cols, lineterminator="\n")
            w.writeheader()
            for row in tables[name]:
                w.writerow({c: row.get(c, "") for c in cols})


def write_xlsx_tables(tables, path):
    import openpyxl
    from openpyxl.styles import Font
    wb = openpyxl.Workbook()
    wb.remove(wb.active)
    for name, cols in COLUMNS.items():
        ws = wb.create_sheet(name)
        ws.append(cols)
        for c in ws[1]:
            c.font = Font(bold=True)
        for row in tables[name]:
            # Text everywhere, so codes like '004' and labels like '2005-06' survive.
            ws.append([row.get(c, "") for c in cols])
        for cell in ws[1]:
            ws.column_dimensions[cell.column_letter].width = 18
        ws.freeze_panes = "A2"
    wb.save(path)


# ---------- validation ----------

def validate(tables):
    errors = []
    isos = [r["iso3"] for r in tables["countries"]]
    if len(isos) != len(set(isos)):
        errors.append("countries: duplicate iso3")
    known = set(isos)
    papers = {r["paper"] for r in tables["papers"]}
    for i, r in enumerate(tables["rounds"], start=2):
        where = f"rounds.csv line {i} ({r['iso3']} {r['year_label']})"
        if r["iso3"] not in known:
            errors.append(f"{where}: iso3 not in countries")
        for k in ("start_year", "end_year", "instrument_rank", "access_rank", "legacy_flag"):
            if not r[k].lstrip("-").isdigit():
                errors.append(f"{where}: {k} must be a whole number, got '{r[k]}'")
        if r["instrument_rank"].isdigit() and int(r["instrument_rank"]) not in INSTRUMENT_RANKS:
            errors.append(f"{where}: instrument_rank must be one of {sorted(INSTRUMENT_RANKS)}")
        if r["access_rank"].isdigit() and int(r["access_rank"]) not in ACCESS_RANKS:
            errors.append(f"{where}: access_rank must be one of {sorted(ACCESS_RANKS)}")
        if r["start_year"].isdigit() and r["end_year"].isdigit() and int(r["end_year"]) < int(r["start_year"]):
            errors.append(f"{where}: end_year before start_year")
    for i, r in enumerate(tables["country_papers"], start=2):
        if r["iso3"] not in known:
            errors.append(f"country_papers.csv line {i}: {r['iso3']} not in countries")
        if r["paper"] not in papers:
            errors.append(f"country_papers.csv line {i}: paper '{r['paper']}' not in papers")
    return errors


# ---------- tables -> page data ----------

def split_schemes(s):
    return [x for x in s.split(SCHEME_SEP) if x] if s else []


def to_page_data(tables):
    errors = validate(tables)
    if errors:
        raise SystemExit("Data problems:\n  " + "\n  ".join(errors))
    papers = {r["paper"]: r["classification"] for r in tables["papers"]}
    rounds_by = {}
    for r in tables["rounds"]:
        rounds_by.setdefault(r["iso3"], []).append(r)
    cp_by = {}
    for r in tables["country_papers"]:
        cp_by.setdefault(r["iso3"], []).append(r["paper"])
    out = {}
    for c in tables["countries"]:
        iso = c["iso3"]
        rs = sorted(rounds_by.get(iso, []), key=lambda r: (int(r["start_year"]), int(r["end_year"])))
        ds = [[r["year_label"], int(r["start_year"]), int(r["end_year"]), r["dataset"],
               int(r["instrument_rank"]), int(r["access_rank"]), r["access_detail"],
               split_schemes(r["scheme_labels"]), int(r["legacy_flag"])] for r in rs]
        sets = set(split_schemes(c["extra_scheme_labels"]))
        for d in ds:
            sets.update(d[7])
        out[iso] = {
            "n": c["name"], "r": c["region"], "i": c["income_group"],
            "num": c["un_numeric"] or None,
            "ds": ds,
            "sets": sorted(sets),
            "papers": [[p, papers[p]] for p in sorted(set(cp_by.get(iso, [])))],
        }
    return out


def page_json(page_data):
    """Exactly how the published page embeds its data: compact, UTF-8, no escaping."""
    s = json.dumps(page_data, ensure_ascii=False, separators=(",", ":"))
    return s.replace("</", "<\\/")  # never close the script tag early
