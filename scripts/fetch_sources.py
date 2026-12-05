"""Refresh the source-sheet snapshots in data/sources/.

The sources are listed in sources.json. For each one this script gets the workbook
(from Google Sheets, or from an Excel file you point it at), saves the .xlsx, and
writes every tab as a CSV so changes show up as readable diffs in git.

    python scripts/fetch_sources.py                       # all Google Sheet sources
    python scripts/fetch_sources.py --only grace-tracker --xlsx ~/Downloads/tracker.xlsx

Google Sheets access, in order of preference:
  1. GOOGLE_SERVICE_ACCOUNT_JSON (the key file's contents) with the sheet shared to
     that service account's email. Needs: pip install google-auth requests
  2. GOOGLE_OAUTH_TOKEN (a short-lived access token, e.g. from `gcloud auth print-access-token`).
  3. No credentials: tries the sheet's export link, which works only if the sheet is
     shared as "anyone with the link can view".
If none works, the committed snapshots stay as they are and the build uses them.
"""
import argparse
import csv
import datetime as dt
import json
import os
import shutil
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ROOT / "data" / "sources"
CONFIG = ROOT / "sources.json"
XLSX_MIME = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"


def _token():
    sa = os.environ.get("GOOGLE_SERVICE_ACCOUNT_JSON")
    if sa:
        from google.oauth2 import service_account
        from google.auth.transport.requests import Request
        creds = service_account.Credentials.from_service_account_info(
            json.loads(sa), scopes=["https://www.googleapis.com/auth/drive.readonly"])
        creds.refresh(Request())
        return creds.token
    return os.environ.get("GOOGLE_OAUTH_TOKEN")


def download_gsheet_xlsx(sheet_id, dest):
    dest = Path(dest)
    dest.parent.mkdir(parents=True, exist_ok=True)
    tok = _token()
    if tok:
        url = f"https://www.googleapis.com/drive/v3/files/{sheet_id}/export?mimeType={XLSX_MIME}"
        req = urllib.request.Request(url, headers={"Authorization": f"Bearer {tok}"})
    else:
        url = f"https://docs.google.com/spreadsheets/d/{sheet_id}/export?format=xlsx"
        req = urllib.request.Request(url)
    with urllib.request.urlopen(req, timeout=60) as r:
        body = r.read()
    if not body.startswith(b"PK"):
        raise RuntimeError("Google returned a page, not a workbook (sheet not shared, or no credentials)")
    dest.write_bytes(body)
    return dest


def download_drive_file(file_id, dest):
    tok = _token()
    if not tok:
        raise RuntimeError("A Drive file (not a Google Sheet) needs credentials")
    url = f"https://www.googleapis.com/drive/v3/files/{file_id}?alt=media"
    req = urllib.request.Request(url, headers={"Authorization": f"Bearer {tok}"})
    with urllib.request.urlopen(req, timeout=60) as r:
        Path(dest).write_bytes(r.read())
    return dest


def xlsx_to_csvs(xlsx, folder):
    import openpyxl
    folder = Path(folder)
    for old in folder.glob("*.csv"):
        old.unlink()
    wb = openpyxl.load_workbook(xlsx, data_only=True, read_only=True)
    names = []
    for ws in wb.worksheets:
        rows = [list(r) for r in ws.iter_rows(values_only=True)]
        while rows and not any(v not in (None, "") for v in rows[-1]):
            rows.pop()
        width = max((max((i + 1 for i, v in enumerate(r) if v not in (None, "")), default=0) for r in rows), default=0)
        safe = "".join(ch if ch.isalnum() or ch in " -_&" else "_" for ch in ws.title).strip()
        with open(folder / f"{safe}.csv", "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f, lineterminator="\n")
            for r in rows:
                w.writerow(["" if v is None else (int(v) if isinstance(v, float) and v.is_integer() else v)
                            for v in r[:width]])
        names.append((ws.title, ws.sheet_state, len(rows)))
    return names


def refresh(src, xlsx_path=None):
    folder = SOURCES / src["key"]
    folder.mkdir(parents=True, exist_ok=True)
    dest = folder / src["file"]
    if xlsx_path:
        shutil.copyfile(xlsx_path, dest)
        how = f"copied from {Path(xlsx_path).name}"
    elif src["kind"] == "google_sheet":
        download_gsheet_xlsx(src["id"], dest)
        how = "exported from Google Sheets"
    else:
        download_drive_file(src["id"], dest)
        how = "downloaded from Google Drive"
    tabs = xlsx_to_csvs(dest, folder)
    meta = {"source": src["name"], "how": how,
            "refreshed": dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%d %H:%M UTC"),
            "tabs": [{"tab": t, "state": s, "rows": n} for t, s, n in tabs]}
    (folder / "snapshot.json").write_text(json.dumps(meta, indent=1, ensure_ascii=False), encoding="utf-8")
    print(f"{src['key']}: {how}, {len(tabs)} tabs")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", help="refresh one source (its key in sources.json)")
    ap.add_argument("--xlsx", help="use this Excel file instead of downloading (needs --only)")
    a = ap.parse_args()
    if a.xlsx and not a.only:
        sys.exit("--xlsx needs --only <key>")
    sources = json.loads(CONFIG.read_text(encoding="utf-8"))["sources"]
    failed = 0
    for src in sources:
        if a.only and src["key"] != a.only:
            continue
        try:
            refresh(src, a.xlsx)
        except Exception as e:  # keep the committed snapshot
            failed += 1
            print(f"{src['key']}: not refreshed ({e}); keeping the committed snapshot")
    sys.exit(1 if failed and a.only else 0)


if __name__ == "__main__":
    main()
