"""Write the atlas data tables to one Excel workbook (sheets: countries, rounds, papers,
country_papers), for editing in Excel or for uploading to Google Sheets.

    python scripts/export_xlsx.py                 # writes atlas_data.xlsx
    python scripts/import_xlsx.py atlas_data.xlsx # (see import_xlsx.py) brings edits back

Or skip the CSVs and build straight from the workbook or sheet:
    python scripts/build.py --source atlas_data.xlsx
    python scripts/build.py --source gsheet:<spreadsheet id>
"""
import sys

from atlas_data import ROOT, read_csv_tables, write_xlsx_tables

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else str(ROOT / "atlas_data.xlsx")
    write_xlsx_tables(read_csv_tables(), out)
    print(f"Wrote {out}")
