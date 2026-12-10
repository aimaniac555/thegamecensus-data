#!/usr/bin/env bash
#
# fetch-data.sh - downloads the 4 open CSV files from the live Game Census site into data/,
# checks each one's header row, and writes data/manifest.json.
#
# Run it by hand before tagging a release:
#
#   bash scripts/fetch-data.sh
#
# Needs: curl, python3. No secrets are read or stored. Nothing is uploaded anywhere; this script
# only sends GET requests to the site and writes into this repository's data/ folder.
#
# Licence: CC BY 4.0, the same licence as the rest of this repository's own files (see LICENSE.md).
#
# The four files are served from separate 24-hour caches, so they are not guaranteed to reflect the
# same moment: a few tiers, empty tiers, ids or release dates can differ between files. "fetched_at"
# in data/manifest.json is when this script downloaded each file, not when the site built it.
#
# Every file is downloaded to a temporary directory first. data/ is only touched once all four
# downloads returned HTTP 200 and all four header rows match, so a failed download or a changed
# header leaves data/ exactly as it was. The final moves are not atomic as a set: if one fails (for
# example on a full disk), data/ can hold a mix of old and new files and a stale manifest.json, so
# re-run the script.
#
# Env vars (optional, defaults shown):
#   SITE   https://thegamecensus.com

set -euo pipefail

SITE="${SITE:-https://thegamecensus.com}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DATA_DIR="$ROOT/data"
UA="thegamecensus-data-fetch/1.0 (+https://thegamecensus.com/data)"

FILES="ccu-daily-top2000.csv games-index.csv health-tiers.csv sales-calibration.csv"

fail() {
  echo "FETCH FAILED: $1" >&2
  exit "${2:-1}"
}

command -v curl >/dev/null 2>&1 || fail "curl not found"
command -v python3 >/dev/null 2>&1 || fail "python3 not found"

# Expected header rows, exactly as the live site publishes them. If a file's first line differs
# (after stripping a trailing \r), the site's schema has changed: stop rather than ingest it.
expected_header() {
  case "$1" in
    ccu-daily-top2000.csv) echo "app_id,date,max_players" ;;
    games-index.csv) echo "app_id,name,slug,release_date,is_free,total_positive,total_negative,health_tier" ;;
    health-tiers.csv) echo "app_id,slug,tier,current_players" ;;
    sales-calibration.csv) echo "app_id,name,slug,release_date,era,pc_only,units,units_sold_at,ref_url,reviews,review_source,snap_date,rescale_factor,ratio,position" ;;
    *) return 1 ;;
  esac
}

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
: > "$TMP/fetched_at.tsv"

# --- 1. download each file; fail on anything but HTTP 200 ----------------------------------------
# The site allows 20 requests per 10 seconds per IP and answers 503 "busy" when its export slots
# are full; curl --retry covers 429/503 and honours Retry-After.

for f in $FILES; do
  echo "Fetching $SITE/data/$f"
  code="$(curl -sS --compressed --retry 3 --retry-delay 10 -A "$UA" \
    -o "$TMP/$f" -w '%{http_code}' "$SITE/data/$f")" \
    || fail "curl failed for $f"
  [ "$code" = "200" ] || fail "$f returned HTTP $code, expected 200"
  printf '%s\t%s\n' "$f" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$TMP/fetched_at.tsv"
  sleep 1
done

# --- 2. header check -------------------------------------------------------------------------------

for f in $FILES; do
  want="$(expected_header "$f")"
  got="$(head -n 1 "$TMP/$f" | tr -d '\r')"
  if [ "$got" != "$want" ]; then
    echo "DRIFT $f" >&2
    echo "  expected: $want" >&2
    echo "  got:      $got" >&2
    fail "header drift in $f; data/ was not touched" 3
  fi
done

# --- 3. build manifest.json in the temporary directory ---------------------------------------------
# "rows" is the number of CSV records minus the header, counted with a real CSV parser, so a field
# that contains a line break is not counted as an extra row. The manifest is built from the
# downloaded files before data/ is touched, and moved into data/ last.

python3 - "$TMP" "$TMP/fetched_at.tsv" <<'PYEOF'
import csv
import hashlib
import json
import os
import sys

data_dir, tsv_path = sys.argv[1], sys.argv[2]

files = []
with open(tsv_path, encoding="utf-8") as fh:
    for line in fh:
        name, fetched_at = line.rstrip("\n").split("\t")
        files.append((name, fetched_at))

entries = []
for name, fetched_at in sorted(files):
    path = os.path.join(data_dir, name)
    with open(path, "rb") as fh:
        raw = fh.read()
    with open(path, newline="", encoding="utf-8") as fh:
        rows = sum(1 for _ in csv.reader(fh)) - 1
    entries.append(
        {
            "file": name,
            "bytes": len(raw),
            "rows": max(rows, 0),
            "sha256": hashlib.sha256(raw).hexdigest(),
            "fetched_at": fetched_at,
        }
    )

with open(os.path.join(data_dir, "manifest.json"), "w", encoding="utf-8", newline="\n") as fh:
    json.dump({"files": entries}, fh, indent=2)
    fh.write("\n")
PYEOF

# --- 4. promote to data/ (manifest last) -----------------------------------------------------------

mkdir -p "$DATA_DIR"
for f in $FILES manifest.json; do
  mv "$TMP/$f" "$DATA_DIR/$f" || fail "could not move $f into $DATA_DIR; data/ may hold a mix of old and new files, re-run the script"
done

echo "Wrote $DATA_DIR/manifest.json"
