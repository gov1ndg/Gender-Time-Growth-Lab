"""Data for the extra pages (country table, heat map, Bridgman, Donovan, plan).

Everything is computed from the atlas page data plus files already in the repo:
  harmonisation/bridgman/*.csv, harmonisation/donovan/variable_dictionary.csv,
  data/sources/tracker-with-literature/02 Time-use data.csv (Grace's tracker).
Nothing here touches the atlas data or the reference test.
"""
import csv
from collections import Counter, defaultdict

from atlas_data import ACCESS_RANKS, INSTRUMENT_RANKS, ROOT

HARM = ROOT / "harmonisation"
TRACKER = ROOT / "data" / "sources" / "tracker-with-literature" / "02 Time-use data.csv"

# Families used for filtering and colouring. Order = display order.
FAMILIES = ["IPUMS MTUS", "IPUMS ATUS", "Eurostat HETUS", "World Bank EHCVM", "National TUS"]

# Bridgman / tracker country names that differ from the atlas
NAME_ALIAS = {"USA": "United States", "Czech Republic": "Czechia", "Basque Country": "Spain"}

# Countries named in harmonisation/donovan/pipeline_guide.md as having a DLS rotating-panel LFS
DLS_COUNTRIES = {
    "free": ["Albania", "Bolivia", "Chile", "Costa Rica", "Dominican Republic", "Ecuador", "Georgia", "Guyana", "India",
             "Mexico", "Mongolia", "Nicaragua", "Palestine", "Paraguay", "Peru", "South Africa", "United Kingdom", "United States"],
    "eu": ["Austria", "Bulgaria", "Croatia", "Cyprus", "Czechia", "Denmark", "Estonia", "France", "Greece", "Hungary",
           "Iceland", "Ireland", "Italy", "Latvia", "Lithuania", "Luxembourg", "Malta", "Netherlands", "Poland", "Portugal",
           "Romania", "Slovakia", "Slovenia", "Spain", "Sweden"],
    "corr": ["Argentina", "Botswana", "Brazil", "Switzerland"],
}
DLS_ALL = {n for v in DLS_COUNTRIES.values() for n in v}

PUBLISHED_TABLE_PAPERS = {"Charmes 2019 (ILO)", "Charmes et al. 2025", "UN Women 2026"}
DIARY_SETS = {"IPUMS MTUS", "IPUMS ATUS", "Eurostat HETUS"}
# Best harmonisation level a country has, in this order.
TIERS = [("diary", "Harmonised diary set (IPUMS / HETUS)"),
         ("bridgman", "Bridgman crosswalk (5 buckets)"),
         ("paper", "Paper-specific recode"),
         ("published", "Published tables only (Charmes, UN Women)"),
         ("none", "Nothing yet")]


def tier_of(fams, bridgman_years, papers):
    tu = [p["p"] for p in papers if p["tu"]]
    if DIARY_SETS & set(fams):
        return "diary"
    if bridgman_years:
        return "bridgman"
    if any(p not in PUBLISHED_TABLE_PAPERS and p != "Bridgman et al. 2018" for p in tu):
        return "paper"
    if tu:
        return "published"
    return "none"


BRIDGMAN_CATS = {
    "Market Work": "market", "Home Work": "home", "Personal Care": "personal", "Leisure": "leisure",
    "Education": "education", "Market or Home Work (context-dependent)": "ambiguous",
    "Not Specified / Missing": "nnspec", "Other / Dropped": "dropped", "Unclassified / Dropped": "dropped",
}


def families_of(dataset):
    d = dataset.lower()
    out = []
    if "mtus" in d:
        out.append("IPUMS MTUS")
    if "atus" in d or "american time use" in d:
        out.append("IPUMS ATUS")
    if "hetus" in d:
        out.append("Eurostat HETUS")
    if "ehcvm" in d:
        out.append("World Bank EHCVM")
    if not out:
        out.append("National TUS")
    return out


def is_time_use_paper(classification):
    return not classification.startswith("No time-use data")


def _read(path):
    with open(path, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def bridgman_surveys():
    """One record per Bridgman script: raw codes grouped by the category they map to."""
    cov = {r["source_file"]: r for r in _read(HARM / "bridgman" / "country_coverage.csv")}
    codes = defaultdict(lambda: defaultdict(list))
    for r in _read(HARM / "bridgman" / "activity_crosswalk.csv"):
        codes[r["source_file"]][BRIDGMAN_CATS[r["bridgman_category"]]].append(int(r["raw_code"]))
    out = []
    for f, c in cov.items():
        out.append({
            "f": f, "c": c["country"], "y": c["survey_year"],
            "amb": c["has_ambiguous_codes"] == "True",
            "codes": {k: sorted(v) for k, v in codes[f].items()},
        })
    out.sort(key=lambda s: (s["c"], s["y"]))
    return out


def bridgman_disagreement(min_surveys=10):
    """Share of (code, survey) pairs, for codes present in >= min_surveys surveys, that disagree with the majority bucket."""
    seen = defaultdict(Counter)
    for sv in bridgman_surveys():
        for cat, codes in sv["codes"].items():
            for c in codes:
                seen[c][cat] += 1
    used = agree = 0
    for cnt in seen.values():
        t = sum(cnt.values())
        if t >= min_surveys:
            used += t
            agree += max(cnt.values())
    return round(100 * (1 - agree / used))


def donovan_variables():
    return _read(HARM / "donovan" / "variable_dictionary.csv")


def tracker_by_country():
    """Grace's tab 02: source family, priority, access route and next action per country."""
    with open(TRACKER, encoding="utf-8", newline="") as f:
        rows = list(csv.reader(f))
    hdr = rows[2]
    out = defaultdict(list)
    for r in rows[3:]:
        if len(r) < len(hdr) or not r[0]:
            continue
        d = dict(zip(hdr, r))
        out[NAME_ALIAS.get(d["Country / coverage"], d["Country / coverage"])].append({
            "family": d["Source family"], "survey": d["Survey or dataset"], "years": d["Year(s)"],
            "method": d["Collection method"], "priority": d["Priority"][:2],
            "route": d["Access route"], "next": d["Next action"], "url": d["Source / request URL"],
        })
    return out


def country_rows(page_data):
    """One row per atlas country for the table and heat map."""
    trk = tracker_by_country()
    bsurv = defaultdict(list)
    for s in bridgman_surveys():
        bsurv[NAME_ALIAS.get(s["c"], s["c"])].append(s["y"])
    rows = []
    for iso, c in page_data.items():
        rounds = []
        for label, y0, y1, dataset, instr, acc, acc_detail, _schemes, _legacy in c["ds"]:
            rounds.append({"l": label, "a": y0, "b": y1, "d": dataset, "fam": families_of(dataset),
                           "ins": instr, "acc": acc, "ad": acc_detail,
                           "br": "Bridgman" in dataset})
        fams = [f for f in FAMILIES if any(f in r["fam"] for r in rounds)]
        papers = [{"p": p, "c": cls, "tu": is_time_use_paper(cls)} for p, cls in c["papers"]]
        t = trk.get(c["n"], [])
        rows.append({
            "iso": iso, "n": c["n"], "r": c["r"], "i": c["i"],
            "k": len(rounds),
            "first": min((r["a"] for r in rounds), default=None),
            "last": max((r["b"] for r in rounds), default=None),
            "years": [r["l"] for r in rounds],
            "rounds": rounds, "fams": fams,
            "ins": max((r["ins"] for r in rounds), default=0),
            "acc": max((r["acc"] for r in rounds), default=0),
            "papers": papers,
            "bridgman": sorted(set(bsurv.get(c["n"], []))),
            "trk": t,
            "dls": c["n"] in DLS_ALL,
            "pri": min((x["priority"] for x in t), default=""),
        })
        rows[-1]["tier"] = tier_of(fams, rows[-1]["bridgman"], papers)
    return rows


def plan_numbers(rows):
    """Counts quoted on the plan page. Same definitions as the country table."""
    tiers = Counter(r["tier"] for r in rows)
    by_fam = {f: sum(1 for r in rows if f in r["fams"]) for f in FAMILIES}
    national = [r for r in rows if r["fams"] == ["National TUS"]]
    need = [r for r in rows if r["tier"] in ("none", "published")]
    need_recent = [r for r in need if r["last"] and r["last"] >= 2015]
    ehcvm_only = [r for r in rows if r["fams"] == ["World Bank EHCVM"]]
    first_wave = [r for r in need_recent if r["acc"] >= 5 and r not in ehcvm_only]
    return {
        "countries": len(rows),
        "un_women_countries": sum(1 for r in rows if any(p["p"] == "UN Women 2026" for p in r["papers"])),
        "dls_with_tus": sum(1 for r in rows if r["dls"]),
        "dls_total": len(DLS_ALL),
        "rounds": sum(r["k"] for r in rows),
        "by_family": by_fam,
        "tiers": {k: tiers.get(k, 0) for k, _ in TIERS},
        "national_only": len(national),
        "bridgman_surveys": len(bridgman_surveys()),
        "bridgman_countries": sum(1 for r in rows if r["bridgman"]),
        "need_work": len(need),
        "need_work_recent": len(need_recent),
        "need_work_recent_names": sorted(r["n"] for r in need_recent),
        "ehcvm_names": sorted(r["n"] for r in ehcvm_only),
        "first_wave_names": sorted(r["n"] for r in first_wave),
        "access_best": {ACCESS_RANKS[k]: sum(1 for r in rows if r["acc"] == k) for k in sorted(ACCESS_RANKS, reverse=True)},
        "instrument_best": {INSTRUMENT_RANKS[k]: sum(1 for r in rows if r["ins"] == k) for k in sorted(INSTRUMENT_RANKS, reverse=True)},
    }
