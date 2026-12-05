#!/usr/bin/env python3
"""
parse_bridgman.py
-----------------
Parses all 68 Bridgman et al. (2018) MATLAB time-use harmonisation scripts
and produces two CSV files:

  activity_crosswalk.csv   flat mapping: (country, year, raw_code) → bridgman_category
  country_coverage.csv     one row per country-year with code counts and category inventory

Paper: Bridgman, Duernecker & Herrendorf (2018), "Structural Transformation,
Marketization, and Household Production around the World,"
Journal of Development Economics 133, 102–126.
Replication package: 1-s2.0-S0304387817301281-mmc2

Usage
-----
Point MATLAB_DIR at the mmc2 folder and run:
    python parse_bridgman.py

The script reads every TimeUse*.m file, extracts the ac_* = [...] arrays,
and flattens them to rows. No MATLAB installation needed.
"""

import re
import csv
from pathlib import Path

# ── Configure ──────────────────────────────────────────────────────────────────
MATLAB_DIR = Path("/Users/govind/Desktop/Replication/Bridgman/1-s2.0-S0304387817301281-mmc2")
OUT_CROSSWALK = Path(__file__).parent / "activity_crosswalk.csv"
OUT_COVERAGE  = Path(__file__).parent / "country_coverage.csv"

# ── Bridgman category labels ───────────────────────────────────────────────────
# Nine distinct ac_* array names appear across the 68 scripts.
CATEGORY_LABELS = {
    "market_work":        "Market Work",
    "home_work":          "Home Work",
    "personal_care":      "Personal Care",
    "leisure":            "Leisure",
    "education":          "Education",
    # context-dependent: split at episode level (India 1998: withinHH flag; Bangladesh 2012: location code loc2)
    "market_or_home_work": "Market or Home Work (context-dependent)",
    "market_home_work":    "Market or Home Work (context-dependent)",
    # residual / dropped from final hours calculations
    "nnspec":    "Not Specified / Missing",
    "other":     "Other / Dropped",
    "unclass":   "Unclassified / Dropped",
}

AMBIGUOUS_KEYS = {"market_or_home_work", "market_home_work"}
AMBIGUOUS_NOTES = {
    "market_or_home_work": "Split per episode by the withinHH flag (withinHH=1 -> Home Work; otherwise Market Work). The paid flag is read but not used",
    "market_home_work": "Split per episode by location code loc2 (loc2=1 -> Home Work; otherwise Market Work)",
}

# ── Helpers ────────────────────────────────────────────────────────────────────

def extract_country_year(stem: str) -> tuple[str, str]:
    """
    'TimeUseUSA1965'              → ('USA', '1965')
    'TimeUseIndia1998'            → ('India', '1998')
    'TimeUseCanada1992'           → ('Canada', '1992')
    'TimeUseBasqueCountry1992to2008' → ('Basque Country', '1992–2008')
    'TimeUseUSA2003to2012'        → ('USA', '2003–2012')
    'TimeUseRussia1994to1998'     → ('Russia', '1994–1998')
    """
    rest = stem[len("TimeUse"):]                          # strip prefix
    m = re.search(r"(\d{4})(?:to(\d{4}))?$", rest)
    if m:
        y0, y1 = m.group(1), m.group(2) or m.group(1)
        country_raw = rest[: m.start()]
        year = f"{y0}–{y1}" if y1 != y0 else y0
    else:
        country_raw, year = rest, "unknown"

    # CamelCase → spaced words  (e.g. "BasqueCountry" → "Basque Country")
    country = re.sub(r"(?<=[a-z])(?=[A-Z])", " ", country_raw)
    return country, year


def extract_arrays(content: str) -> dict[str, list[int]]:
    """
    Pull every  ac_<name> = [...];  block.
    Returns {name: [codes]}.
    Handles multi-line brackets and mixed whitespace/tab separators.
    """
    # Grab content between [ and ] for each ac_* assignment
    pat = re.compile(r"ac_(\w+)\s*=\s*\[([^\]]*)\]", re.MULTILINE | re.DOTALL)
    arrays: dict[str, list[int]] = {}
    for m in pat.finditer(content):
        name   = m.group(1)
        codes  = [int(x) for x in re.findall(r"-?\d+", m.group(2))]
        arrays[name] = codes
    return arrays


# ── Main ───────────────────────────────────────────────────────────────────────

def main():
    if not MATLAB_DIR.exists():
        raise FileNotFoundError(
            f"MATLAB directory not found: {MATLAB_DIR}\n"
            "Update MATLAB_DIR at the top of this script."
        )

    crosswalk_rows = []
    coverage_rows  = []

    for fpath in sorted(MATLAB_DIR.glob("*.m")):
        country, year = extract_country_year(fpath.stem)
        content       = fpath.read_text(encoding="utf-8", errors="replace")
        arrays        = extract_arrays(content)

        total_codes = 0
        for array_name, codes in arrays.items():
            label = CATEGORY_LABELS.get(array_name, f"other:{array_name}")
            note  = AMBIGUOUS_NOTES.get(array_name, "")
            for code in codes:
                crosswalk_rows.append(
                    {
                        "source_file":        fpath.name,
                        "country":            country,
                        "survey_year":        year,
                        "raw_code":           code,
                        "bridgman_category":  label,
                        "note":               note,
                    }
                )
            total_codes += len(codes)

        coverage_rows.append(
            {
                "source_file":         fpath.name,
                "country":             country,
                "survey_year":         year,
                "total_codes_mapped":  total_codes,
                "categories_present":  ", ".join(sorted(arrays.keys())),
                "has_ambiguous_codes": bool(AMBIGUOUS_KEYS & set(arrays.keys())),
            }
        )

    # Write crosswalk
    with open(OUT_CROSSWALK, "w", newline="") as f:
        w = csv.DictWriter(
            f,
            fieldnames=["source_file", "country", "survey_year",
                        "raw_code", "bridgman_category", "note"],
        )
        w.writeheader()
        w.writerows(crosswalk_rows)

    # Write coverage
    with open(OUT_COVERAGE, "w", newline="") as f:
        w = csv.DictWriter(
            f,
            fieldnames=["source_file", "country", "survey_year",
                        "total_codes_mapped", "categories_present",
                        "has_ambiguous_codes"],
        )
        w.writeheader()
        w.writerows(coverage_rows)

    print(f"Crosswalk: {len(crosswalk_rows):,} rows  →  {OUT_CROSSWALK}")
    print(f"Coverage:  {len(coverage_rows):,} country-years  →  {OUT_COVERAGE}")


if __name__ == "__main__":
    main()
