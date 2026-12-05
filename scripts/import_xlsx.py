"""Bring edits made in Excel or Google Sheets back into data/atlas/*.csv.

    python scripts/import_xlsx.py atlas_data.xlsx
    python scripts/import_xlsx.py gsheet:<spreadsheet id>

Checks the data first and stops, changing nothing, if a row is broken.
"""
import sys

from atlas_data import read_tables, validate, write_csv_tables

if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    tables = read_tables(sys.argv[1])
    errors = validate(tables)
    if errors:
        sys.exit("Not imported. Fix these first:\n  " + "\n  ".join(errors))
    write_csv_tables(tables)
    print("Updated data/atlas/*.csv. Run scripts/build.py, then review the diff with git diff.")
