"""
Rebuild data/manufacturing_employment.csv directly from FRED.

    python code/fetch_data.py            # rebuild the CSV from source
    python code/fetch_data.py --check    # rebuild in memory and diff against
                                         # the committed CSV, changing nothing

Downloads two Bureau of Labor Statistics series through FRED's public CSV
endpoint, which needs no API key, keeps the January observation for each
year, and writes them to data/manufacturing_employment.csv.

Both series are the SEASONALLY ADJUSTED versions. The non-seasonally-adjusted
variants have IDs ending in MFGN and are not interchangeable with these; the
paper compares the two metros, so they must be on the same basis.

Standard library only.
"""

import argparse
import csv
import io
import os
import sys
import urllib.request

SERIES = {
    "cleveland_elyria_msa_thousands": "CLEV439MFG",
    "detroit_warren_dearborn_msa_thousands": "DETR826MFG",
}
FIRST_YEAR, LAST_YEAR = 1990, 2024
URL = "https://fred.stlouisfed.org/graph/fredgraph.csv?id={}"

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CSV_PATH = os.path.join(ROOT, "data", "manufacturing_employment.csv")


def fetch_series(series_id):
    """Return {year: january_value} for one FRED series."""
    request = urllib.request.Request(
        URL.format(series_id),
        headers={"User-Agent": "capstone-replication/1.0"},
    )
    with urllib.request.urlopen(request, timeout=60) as response:
        text = response.read().decode("utf-8")

    reader = csv.DictReader(io.StringIO(text))
    # FRED has used both "DATE" and "observation_date" as the first column.
    date_col = reader.fieldnames[0]
    value_col = next(c for c in reader.fieldnames if c != date_col)

    january = {}
    for row in reader:
        date = row[date_col]
        raw = row[value_col]
        if not date.endswith("-01-01") or raw in (".", ""):
            continue  # not a January observation, or a FRED missing value
        january[int(date[:4])] = float(raw)
    return january


def build():
    """Return (header, rows) for the output CSV."""
    columns = list(SERIES)
    data = {col: fetch_series(sid) for col, sid in SERIES.items()}

    rows = []
    for year in range(FIRST_YEAR, LAST_YEAR + 1):
        missing = [c for c in columns if year not in data[c]]
        if missing:
            raise SystemExit(
                f"No January {year} observation for: {', '.join(missing)}. "
                "FRED may have revised the series; check before using."
            )
        rows.append([year] + [round(data[c][year], 2) for c in columns])
    return ["year"] + columns, rows


def write(header, rows):
    with open(CSV_PATH, "w", newline="") as fh:
        writer = csv.writer(fh)
        writer.writerow(header)
        writer.writerows(rows)
    print(f"wrote {os.path.relpath(CSV_PATH, ROOT)} ({len(rows)} rows)")


def check(header, rows):
    """Diff freshly downloaded values against the committed CSV."""
    if not os.path.exists(CSV_PATH):
        raise SystemExit(f"{CSV_PATH} does not exist; run without --check first.")

    with open(CSV_PATH, newline="") as fh:
        committed = list(csv.reader(fh))

    fresh = [[str(c) for c in row] for row in rows]
    stored = [[c.strip() for c in row] for row in committed[1:]]

    differences = []
    for new_row, old_row in zip(fresh, stored):
        for col, new_val, old_val in zip(header, new_row, old_row):
            if abs(float(new_val) - float(old_val)) > 0.005:
                differences.append(f"  {new_row[0]} {col}: committed {old_val}, FRED now {new_val}")

    if len(fresh) != len(stored):
        differences.append(f"  row count: committed {len(stored)}, FRED now {len(fresh)}")

    if differences:
        print("DIFFERENCES FOUND (BLS revises these series, so this is not "
              "necessarily an error):")
        print("\n".join(differences))
        return 1

    print(f"OK: all {len(fresh)} rows match the committed CSV.")
    return 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true",
                        help="compare against the committed CSV without writing")
    args = parser.parse_args()

    header, rows = build()
    sys.exit(check(header, rows) if args.check else (write(header, rows) or 0))
