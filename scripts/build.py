"""Build the atlas site into dist/.

    python scripts/build.py                          # from data/atlas/*.csv (default)
    python scripts/build.py --source atlas_data.xlsx # from an Excel workbook
    python scripts/build.py --source gsheet:<id>     # from a Google Sheet (see README)

Writes dist/index.html (the atlas), dist/countries-50m.json, dist/page_data.json and the extra
pages from build_pages.py (country table, heat map, Bridgman, Donovan, plan).
"""
import argparse
import json
import shutil
from pathlib import Path

from atlas_data import ROOT, page_json, read_tables, to_page_data
from build_pages import build_pages

SITE = ROOT / "site"
DIST = ROOT / "dist"
PLACEHOLDER = "{{ATLAS_DATA}}"


def render(page_data, template_path=SITE / "template.html"):
    t = template_path.read_text(encoding="utf-8")
    if t.count(PLACEHOLDER) != 1:
        raise SystemExit(f"{template_path} must contain {PLACEHOLDER} exactly once")
    return t.replace(PLACEHOLDER, page_json(page_data))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--source", help="xlsx path or gsheet:<spreadsheet id>; default data/atlas CSVs")
    ap.add_argument("--out", default=str(DIST))
    a = ap.parse_args()
    data = to_page_data(read_tables(a.source))
    out = Path(a.out) if Path(a.out).is_absolute() else ROOT / a.out
    out.mkdir(parents=True, exist_ok=True)
    (out / "index.html").write_text(render(data), encoding="utf-8")
    shutil.copyfile(SITE / "countries-50m.json", out / "countries-50m.json")
    (out / "page_data.json").write_text(json.dumps(data, ensure_ascii=False, indent=1), encoding="utf-8")
    n_rounds = sum(len(c["ds"]) for c in data.values())
    extra = build_pages(data, out)
    print(f"Built {out}/index.html: {len(data)} countries, {n_rounds} rounds; extra pages: {', '.join(extra)}")


if __name__ == "__main__":
    main()
