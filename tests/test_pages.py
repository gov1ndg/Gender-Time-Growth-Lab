"""The extra pages build, resolve every placeholder, and agree with the atlas data."""
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))
from atlas_data import read_csv_tables, to_page_data  # noqa: E402
from build_pages import build_pages  # noqa: E402
from pages_data import country_rows, plan_numbers  # noqa: E402


def test_pages_build():
    data = to_page_data(read_csv_tables())
    with tempfile.TemporaryDirectory() as d:
        out = Path(d)
        stems = build_pages(data, out)
        for s in stems:
            html = (out / f"{s}.html").read_text(encoding="utf-8")
            assert "{{" not in html.split('id="data"')[0], f"{s}: unresolved placeholder"
            assert 'id="data"' in html


def test_plan_numbers_consistent():
    data = to_page_data(read_csv_tables())
    rows = country_rows(data)
    n = plan_numbers(rows)
    assert n["countries"] == len(data)
    assert sum(n["tiers"].values()) == len(data)
    assert n["rounds"] == sum(len(c["ds"]) for c in data.values())
