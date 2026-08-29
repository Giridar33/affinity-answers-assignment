# Affinity Answers — Technical Assignment

Solutions to the three-part Full Stack Engineering assignment: Python web
scraping, SQL/database querying, and Unix shell scripting.

```
technical-assignment/
├── README.md
├── question1/
│   ├── scraper.py
│   └── requirements.txt
├── question2/
│   └── queries.sql
└── question3/
    └── companies.sh
```

## Question 1 — Python Web Scraping (`question1/`)

`scraper.py` prompts for a search term, queries MDComputers' search page,
and prints the name and selling price of every matching product.

**How it works**
- Builds `https://mdcomputers.in/index.php?route=product/search&search=<term>`
  from the user-supplied term (URL-encoded, never hard-coded).
- Fetches the page with `requests`, using a browser-like `User-Agent` header
  — MDComputers is behind Cloudflare and blocks requests that don't look
  like they come from a browser.
- Parses the response with `BeautifulSoup`, reading each product card
  (`div.product-grid-item`) for its name and price.
- If an item is discounted, MDComputers shows both the struck-through
  original price and the discounted price; the scraper picks the actual
  **selling price** (the discounted one when present).
- Prints "No products found for '<term>'" when the search returns nothing,
  and a clear error message if the request itself fails.

**Prerequisites**: Python 3.8+

**Setup**
```bash
cd question1
pip install -r requirements.txt
```

**Run**
```bash
python scraper.py
```

**Example**
```
Enter search term: external hard drive

Found 20 product(s) for 'external hard drive':

Product Name                                       Selling Price
------------------------------------------------------------------
Seagate Expansion 1TB External Hard Drive          ₹9,140
WD Elements 1TB External Hard Drive                ₹9,290
...
```

**Assumptions / limitations**: The scraper depends on MDComputers' current
HTML structure (CSS class names like `product-grid-item`), which isn't a
documented/stable API and may change without notice, requiring the
selectors to be updated.

## Question 2 — SQL and Database (`question2/`)

`queries.sql` contains three commented queries against the public Rfam
MySQL database.

**Connection details** (public, read-only, no password):
```
host:     mysql-rfam-public.ebi.ac.uk
port:     4497
user:     rfamro
database: Rfam
```

**Run** (requires a MySQL client):
```bash
mysql -h mysql-rfam-public.ebi.ac.uk -P 4497 -u rfamro Rfam < question2/queries.sql
```

**Queries**
- **A.** Counts Acacia species in `taxonomy` (matched by the `Acacia `
  genus prefix). Result: 326.
- **B.** Finds the wheat species (genus `Triticum`) with the longest DNA
  sequence, joining `rfamseq` (sequence length) to `taxonomy` (species name)
  on `ncbi_id`. Result: *Triticum durum* (durum wheat), length 836,514,780.
- **C.** Lists family accession, family name, and max sequence length for
  families whose longest sequence exceeds 1,000,000 bases, joining
  `full_region` → `rfamseq` → `family`, sorted by length descending,
  returning page 9 of 15-per-page results (`LIMIT 15 OFFSET 120`). A
  secondary sort on family accession makes the pagination deterministic,
  since many families tie on the same max length.

All three were executed against the live database to confirm correctness
before being finalized.

**Assumptions / limitations**: "Type of Acacia/wheat" is interpreted as
distinct entries in `taxonomy.species` matched by genus name prefix, since
the schema doesn't have a separate "plant type" column.

## Question 3 — Unix Shell Scripting (`question3/`)

`companies.sh` downloads the S&P 500 constituents CSV from a URL passed as
an argument, extracts company name / headquarters location / founding
year, and prints them sorted by founding year (oldest first).

**Prerequisites**: `bash`, `curl`, GNU `awk` (`gawk` — needed for the
`FPAT` CSV-parsing feature used below), `sort`.

**Run**
```bash
chmod +x question3/companies.sh
./question3/companies.sh "https://raw.githubusercontent.com/datasets/s-and-p-500-companies/main/data/constituents.csv"
```

**Example**
```
Year   Company                                  Location
----   -------                                  --------
1784   BNY Mellon                               New York City, New York
1792   State Street Corporation                 Boston, Massachusetts
1806   Colgate-Palmolive                        New York City, New York
...
```

**Error handling**: prints usage and exits non-zero if the URL argument is
missing; prints a clear error and exits non-zero if the download fails or
returns an empty file.

**Assumptions / limitations**: The source CSV's `Headquarters Location`
column is quoted and contains an embedded comma (e.g. `"Saint Paul,
Minnesota"`), so the script parses fields with `awk`'s `FPAT` (a GNU awk
extension) rather than a naive comma split. The `Founded` column sometimes
contains extra text (e.g. `2013 (1888)` for a company with an earlier
predecessor); the script sorts by the first 4-digit year it finds.

## General Notes

- No search term, database credentials, or CSV URL are hard-coded anywhere
  — they're supplied at runtime via `input()` (Q1) or a command-line
  argument (Q3).
- Development history is kept as small, incremental commits (one per
  question) rather than a single bulk commit — see `git log`.
