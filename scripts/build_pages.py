"""Build the extra site pages into dist/ (country table, heat map, Bridgman, Donovan, plan).

Called by build.py after the atlas page. Templates and scripts live in site/pages/.
"""
import json
import re
from pathlib import Path

from atlas_data import ROOT
from pages_data import (FAMILIES, TIERS, bridgman_disagreement, bridgman_surveys, country_rows,
                        donovan_variables, plan_numbers)

PAGES_DIR = ROOT / "site" / "pages"

# (file stem, nav label, page title). The atlas (index.html) is built separately.
PAGES = [
    ("countries", "Country table", "Country table"),
    ("heatmap", "Coverage heat map", "Coverage heat map"),
    ("bridgman", "Bridgman mapping", "Bridgman activity mapping"),
    ("donovan", "Donovan pipeline", "Donovan LFS pipeline"),
    ("plan", "Plan (one-pager)", "Harmonisation plan"),
]

BRIDGMAN_CAT_META = [
    {"k": "market", "label": "Market Work", "short": "Market", "desc": "Time sorted into paid work by the survey's own code list."},
    {"k": "home", "label": "Home Work", "short": "Home", "desc": "Unpaid household production: the code list's housework and family-care codes."},
    {"k": "personal", "label": "Personal Care", "short": "Personal care", "desc": "Sleep, eating, hygiene and similar."},
    {"k": "leisure", "label": "Leisure", "short": "Leisure", "desc": "Everything not work, care or study; the largest bucket in most surveys."},
    {"k": "education", "label": "Education", "short": "Education", "desc": "Study and school."},
    {"k": "ambiguous", "label": "Market or Home Work (context-dependent)", "short": "Split by flag", "desc": "Codes that cannot be sorted from the number alone (India 1998, Bangladesh 2012). Resolved per episode."},
    {"k": "nnspec", "label": "Not specified / missing", "short": "Not specified", "desc": "Missing or not-specified activity codes. Left out of the five buckets."},
    {"k": "dropped", "label": "Other or unclassified (dropped)", "short": "Dropped", "desc": "Codes the script lists as other or unclassified. Left out of the five buckets."},
]


def nav(current):
    items = ([("index", "Atlas map", "index.html")] + [(s, n, f"{s}.html") for s, n, _ in PAGES]
             + [("eclac", "ECLAC time use", "eclac/")])  # Quarto report, copied in by build.yml
    return "".join(f'<a href="{href}"{" aria-current=page" if stem == current else ""}>{label}</a>'
                   for stem, label, href in items)


def dumps(obj):
    return json.dumps(obj, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")


def page_data(stem, rows):
    if stem in ("countries", "heatmap"):
        return {"rows": rows, "families": FAMILIES, "tiers": TIERS}
    if stem == "bridgman":
        return {"surveys": bridgman_surveys(), "cats": BRIDGMAN_CAT_META}
    if stem == "donovan":
        return {"vars": donovan_variables()}
    if stem == "plan":
        return {"n": plan_numbers(rows), "disagree": bridgman_disagreement()}
    raise KeyError(stem)


def render(stem, title, rows):
    read = lambda name: (PAGES_DIR / name).read_text(encoding="utf-8")
    vals = {
        "TITLE": title,
        "CSS": read("style.css"),
        "NAV": nav(stem),
        "CONTENT": read(f"{stem}.html"),
        "SHARED_JS": read("shared.js"),
        "PAGE_JS": read(f"{stem}.js"),
        "DATA": dumps(page_data(stem, rows)),
    }
    html = re.sub(r"\{\{([A-Z_]+)\}\}", lambda m: vals[m.group(1)], read("layout.html"))
    return html


def build_pages(atlas_page_data, out):
    rows = country_rows(atlas_page_data)
    for stem, _, title in PAGES:
        (out / f"{stem}.html").write_text(render(stem, title, rows), encoding="utf-8")
    return [s for s, _, _ in PAGES]
