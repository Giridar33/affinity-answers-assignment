#!/usr/bin/env bash
#
# companies.sh — Download the S&P 500 constituents CSV from a supplied URL,
# extract company name / location / founding year, and print them sorted by
# founding year (oldest first).
#
# Usage: ./companies.sh "CSV_URL"

set -euo pipefail

csv_url="${1:-}"

if [[ -z "$csv_url" ]]; then
    echo "Usage: $0 <CSV_URL>" >&2
    echo "Example: $0 \"https://raw.githubusercontent.com/datasets/s-and-p-500-companies/main/data/constituents.csv\"" >&2
    exit 1
fi

tmp_file="$(mktemp)"
trap 'rm -f "$tmp_file"' EXIT

echo "Downloading company data from: $csv_url" >&2
if ! curl -fsSL "$csv_url" -o "$tmp_file"; then
    echo "Error: failed to download CSV data from '$csv_url'" >&2
    exit 1
fi

if [[ ! -s "$tmp_file" ]]; then
    echo "Error: downloaded CSV file is empty" >&2
    exit 1
fi

# The CSV's "Headquarters Location" field is quoted and contains an embedded
# comma (e.g. "Saint Paul, Minnesota"), so a plain comma-split would break it.
# awk's FPAT lets us match fields as either a quoted chunk or a run of
# non-comma characters, so embedded commas inside quotes are handled correctly.
#
# Columns in the source CSV: Symbol,Security,GICS Sector,GICS Sub-Industry,
# Headquarters Location,Date added,CIK,Founded
awk '
    BEGIN {
        FPAT = "(\"[^\"]*\")|([^,]*)"
        OFS = "\t"
    }
    NR == 1 { next }  # skip header row
    {
        name = $2
        location = $5
        founded_field = $8

        gsub(/^"|"$/, "", name)
        gsub(/^"|"$/, "", location)

        # "Founded" is sometimes messy (e.g. "2013 (1888)" for a company with
        # an earlier predecessor); take the first 4-digit year as the
        # founding year for sorting.
        if (match(founded_field, /[0-9]{4}/)) {
            year = substr(founded_field, RSTART, RLENGTH)
            print year, name, location
        }
    }
' "$tmp_file" | sort -n -k1,1 | awk -F'\t' '
    BEGIN {
        printf "%-6s %-40s %-30s\n", "Year", "Company", "Location"
        printf "%-6s %-40s %-30s\n", "----", "-------", "--------"
    }
    { printf "%-6s %-40s %-30s\n", $1, $2, $3 }
'
