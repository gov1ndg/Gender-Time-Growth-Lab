"""Compare the atlas data with the source-sheet snapshots and list what differs.

    python scripts/check_sources.py

Run it after fetch_sources.py. It changes no data: it writes reports/source_check.md
listing (1) survey rounds in the Survey Rounds tab that the atlas lacks, (2) tracker
rows (tab 02) with no matching atlas round, and (3) rounds where the Survey Rounds tab
and the atlas give a different access level. Use the list to decide what to add or
fix in data/atlas/rounds.csv.
"""
import csv
import re
from pathlib import Path

from atlas_data import ACCESS_RANKS, ROOT, read_csv_tables

SR = ROOT / "data" / "sources" / "gl-gates-govind" / "Survey Rounds.csv"
TRACKER = ROOT / "data" / "sources" / "tracker-with-literature" / "02 Time-use data.csv"
REPORT = ROOT / "reports" / "source_check.md"

# Survey Rounds "Microdata access" wording -> atlas access rank
SR_ACCESS = {"Open download": 6, "Free account or registration": 5, "Licensed or application": 4,
             "On request": 3, "Not public or not yet released": 2, "Not checked": 1}


def _rows_after_header(path, first_col):
    rows = list(csv.reader(open(path, encoding="utf-8")))
    for i, r in enumerate(rows):
        if r and r[0].strip() == first_col:
            return r, rows[i + 1:]
    raise SystemExit(f"{path}: header row starting '{first_col}' not found")


def main():
    t = read_csv_tables()
    names = {c["name"].lower(): c["iso3"] for c in t["countries"]}
    atlas = {}
    for r in t["rounds"]:
        atlas.setdefault((r["iso3"], int(r["start_year"]), int(r["end_year"])), r)
    starts = {(k[0], k[1]) for k in atlas}
    out = ["# Source check", "", "Atlas data compared with the source-sheet snapshots in data/sources/.", ""]

    # 1. Survey Rounds rows missing from the atlas
    h, rows = _rows_after_header(SR, "ISO3")
    ix = {c: h.index(c) for c in h}
    missing, access = [], []
    for r in rows:
        if not r or not r[0].strip():
            continue
        try:
            key = (r[0], int(float(r[ix["Start year"]])), int(float(r[ix["End year"]])))
        except ValueError:
            continue
        a = atlas.get(key)
        if a is None:
            missing.append(f"- {r[0]} {r[ix['Year(s)']]}: {r[ix['Survey']] or 'national survey'} "
                           f"(national rule: {r[ix['National time-use survey (Charmes rule)']]}, source: {r[ix['Source']]})")
            continue
        sr_rank = SR_ACCESS.get(r[ix["Microdata access"]].strip())
        if sr_rank and sr_rank != 1 and sr_rank != int(a["access_rank"]):
            access.append(f"- {r[0]} {r[ix['Year(s)']]}: Survey Rounds says {r[ix['Microdata access']]}, "
                          f"atlas says {ACCESS_RANKS[int(a['access_rank'])]}"
                          + (f" ({a['access_detail']})" if a["access_detail"] else ""))
    out += [f"## 1. In Survey Rounds, not in the atlas ({len(missing)})", ""] + (missing or ["None."]) + [""]

    # 2. Tracker rows with no atlas round
    h, rows = _rows_after_header(TRACKER, "Source family")
    ci, yi, di = h.index("Country / coverage"), h.index("Year(s)"), h.index("Survey or dataset")
    loose = []
    for r in rows:
        if len(r) <= yi or not r[ci].strip():
            continue
        iso = names.get(r[ci].strip().lower())
        years = re.findall(r"(?:19|20)\d\d", r[yi])
        if not iso or not years:
            loose.append(f"- {r[ci]} {r[yi]}: {r[di]} (country or year not matched to the atlas)")
        elif (iso, int(years[0])) not in starts:
            loose.append(f"- {r[ci]} {r[yi]}: {r[di]}")
    out += [f"## 2. Tracker rows with no matching atlas round ({len(loose)})", "",
            "Matched on country name and first year. Multi-country rows (HETUS, EHCVM) won't match by name.", ""]
    out += (loose or ["None."]) + [""]

    out += [f"## 3. Access differs: Survey Rounds vs atlas ({len(access)})", "",
            "Survey Rounds was last edited on 28 Nov; the atlas took newer access notes from the tracker on 2 Dec, "
            "so a difference is not necessarily an error.", ""] + (access or ["None."]) + [""]

    REPORT.parent.mkdir(exist_ok=True)
    REPORT.write_text("\n".join(out), encoding="utf-8")
    print(f"Wrote {REPORT.relative_to(ROOT)}: {len(missing)} missing rounds, "
          f"{len(loose)} unmatched tracker rows, {len(access)} access differences")


if __name__ == "__main__":
    main()
