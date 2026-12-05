"""One-off: turn a published atlas page back into the four data tables.

This is how data/atlas/ was first created (from the claude.ai page as of 5 Dec 2026),
because the scripts that built that page were not kept. You only need it again if
someone edits the published page directly and you want those edits back in the tables.

    python scripts/extract_from_page.py path/to/index.html
"""
import json
import re
import sys

from atlas_data import SCHEME_SEP, write_csv_tables


def tables_from_page_data(d):
    countries, rounds, papers, cps = [], [], {}, []
    for iso, c in d.items():
        round_sets = {s for r in c["ds"] for s in r[7]}
        extra = [s for s in c["sets"] if s not in round_sets]
        countries.append({"iso3": iso, "name": c["n"], "region": c["r"], "income_group": c["i"],
                          "un_numeric": c["num"] or "", "extra_scheme_labels": SCHEME_SEP.join(extra)})
        for r in c["ds"]:
            rounds.append({"iso3": iso, "year_label": r[0], "start_year": r[1], "end_year": r[2],
                           "dataset": r[3], "instrument_rank": r[4], "access_rank": r[5],
                           "access_detail": r[6], "scheme_labels": SCHEME_SEP.join(r[7]),
                           "legacy_flag": r[8]})
        for p, desc in c["papers"]:
            if papers.setdefault(p, desc) != desc:
                raise SystemExit(f"Paper '{p}' has two different descriptions")
            cps.append({"iso3": iso, "paper": p})
    return {"countries": countries, "rounds": rounds,
            "papers": [{"paper": p, "classification": s} for p, s in sorted(papers.items())],
            "country_papers": cps}


def main(path):
    html = open(path, encoding="utf-8").read()
    m = re.search(r'<script type="application/json" id="atlas-data">(.*?)</script>', html, re.S)
    if not m:
        raise SystemExit("No atlas-data block found in that page")
    write_csv_tables(tables_from_page_data(json.loads(m.group(1))))
    print("Wrote data/atlas/*.csv")


if __name__ == "__main__":
    main(sys.argv[1])
