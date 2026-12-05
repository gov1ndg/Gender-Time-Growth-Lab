"""Guards for the data pipeline. Run: python -m pytest -q  (or python tests/test_rebuild.py)

test_matches_reference   the CSVs rebuild exactly the data published on claude.ai on 5 Dec 2026.
                         When you change the data on purpose, refresh the reference with
                         python tests/test_rebuild.py --update-reference
test_xlsx_round_trip     export to Excel and back changes nothing.
test_template            the page template has exactly one data placeholder.
"""
import json
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
from atlas_data import page_json, read_csv_tables, read_xlsx_tables, to_page_data, write_xlsx_tables  # noqa: E402

HERE = Path(__file__).resolve().parent
REF = HERE / "reference" / "page_data_2026-12-05.json"


def test_matches_reference():
    built = to_page_data(read_csv_tables())
    ref = json.loads(REF.read_text(encoding="utf-8"))
    assert list(built) == list(ref), "country order changed"
    for iso in ref:
        assert built.get(iso) == ref[iso], f"{iso} differs from the reference"
    assert page_json(built) == REF.read_text(encoding="utf-8")


def test_xlsx_round_trip():
    t = read_csv_tables()
    with tempfile.TemporaryDirectory() as d:
        p = Path(d) / "atlas_data.xlsx"
        write_xlsx_tables(t, p)
        assert read_xlsx_tables(p) == t


def test_template():
    t = (HERE.parent / "site" / "template.html").read_text(encoding="utf-8")
    assert t.count("{{ATLAS_DATA}}") == 1


if __name__ == "__main__":
    if "--update-reference" in sys.argv:
        REF.write_text(page_json(to_page_data(read_csv_tables())), encoding="utf-8")
        print(f"Updated {REF.name}")
    else:
        for name, fn in list(globals().items()):
            if name.startswith("test_"):
                fn()
                print("ok", name)
