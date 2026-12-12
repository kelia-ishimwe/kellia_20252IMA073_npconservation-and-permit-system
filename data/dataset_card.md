# Dataset Card — Phase II

## Dataset A: Rwanda national park visits (official annual statistics)

- **File:** `Rwanda_National_Park_Visits_2005_2024.csv`
- **Source:** National Institute of Statistics of Rwanda (NISR), *Rwanda Statistical Yearbook 2025*, Table 9.1; underlying figures credited to Rwanda Development Board (RDB).
- **Source publication:** https://statistics.gov.rw/statistical-publications/statistical-yearbook/rwanda-statistical-yearbook-2025
- **PDF source:** https://statistics.gov.rw/sites/default/files/documents/2025-12/RWANDA_STATISTICAL_YEARBOOK_2025.pdf
- **Coverage:** 2005–2024.
- **Format:** CSV, comma-separated.
- **File size:** 2,325 bytes.
- **Date collected:** the CSV was assembled from Table 9.1 of the yearbook and saved in this project on 2026-11-17 (file timestamp); the yearbook PDF is the December 2025 publication linked below.
- **Physical rows:** 20 annual rows (plus header).
- **Analytical observations:** 60 park-year values (20 years × 3 parks). These are aggregate annual counts, not individual visitors or permits.
- **Meaning of a record:** One calendar year with separate annual visit totals for Volcanoes, Akagera and Nyungwe National Parks.
- **Licence:** The NISR website states: "Unless otherwise indicated, data and analysis by the National Institute of Statistics of Rwanda (NISR) is licensed under a Creative Commons Attribution 4.0 International License" (http://creativecommons.org/licenses/by/4.0/), read from the publication page on 2026-12-09. No separate terms are given for the 2025 Yearbook, so this site-wide statement applies; the project cites NISR (and RDB, credited by the table) as the source.
- **Personal data:** None.

### Justification for selecting the 2025 yearbook

The Rwanda Statistical Yearbook 2025, published by the National Institute of Statistics of Rwanda (NISR), was selected because it was the latest officially available statistical yearbook at the time of data collection. It provides national park visitation statistics covering the period 2005–2024. The 2026 edition was not yet scheduled for release until 31 December 2026.

### Initial quality assessment (raw file; do not clean in Phase II)

- 20 data rows; 20 distinct years.
- No duplicate year values found.
- No missing values found in the current CSV copy.
- Visit measures are numeric.
- `index` is a row-order field, not a business identifier.
- `total_visits` is a derived total; verify it against the sum of the three park values during Phase IV.
- `source` repeats the source citation and should be represented as a source relationship in the logical design rather than repeated in every fact row.

## Dataset B: Rwanda biodiversity occurrences (GBIF)

- **Required file name:** `Rwanda_GBIF_Biodiversity.csv`
- **Current status:** 900 real occurrence records retrieved from GBIF's public occurrence search API on 2026-12-02. The former header-only placeholder was excluded from the submission data because it contained no observations.
- **Dataset:** EOD - eBird Observation Dataset, dataset key `4fa7b334-ce0d-4e88-aaae-2e0c138d049e`.
- **Dataset publisher:** Cornell Lab of Ornithology, published through GBIF.org.
- **Dataset DOI:** https://doi.org/10.15468/aomfnb
- **Dataset licence:** CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/); all 900 returned rows also carry the GBIF record-level licence URL.
- **API query:** `https://api.gbif.org/v1/occurrence/search?country=RW&datasetKey=4fa7b334-ce0d-4e88-aaae-2e0c138d049e`; paged with `limit=300` and offsets 0, 300 and 600.
- **Result count at retrieval:** 346,170 records for this Rwanda-and-dataset query; 900 records were selected from the first three pages for this project.
- **Fields retained:** the 23 fields in the CSV header, including GBIF ID, occurrence ID, taxonomy, event date, coordinates, dataset name and licence. Observer/contact fields are not retained.
- **GBIF data-use guidance:** https://www.gbif.org/terms/data-user
- **Format:** CSV API extract, with the selected source fields imported as text into the staging table.
- **File size / SHA-256:** 314,788 bytes / `778E6B80DDB65CC71EC7F18BC4EB5376644B88A1EE4866E2D316DC153D5B40BC`.
- **Record meaning:** One published biodiversity occurrence record (observation, specimen or other occurrence evidence), not necessarily one unique animal.
- **Coverage caution:** These are Rwanda-wide eBird records, not records verified to be inside the three national parks. The loader does not assign them to parks.

### Raw-file quality counts (Phase II; nothing fixed)

Measured on `data/raw/Rwanda_GBIF_Biodiversity.csv` exactly as stored:

- 900 rows, 23 columns; 0 duplicate `gbifID`; 0 fully duplicated rows.
- 0 missing scientific names or event dates; 15 missing `species` (rows with rank GENUS); the whole `coordinateUncertaintyInMeters` column (900 rows) is empty.
- 63 rows where the genus inside `scientificName` differs from the `genus` column (taxonomic synonym or reclassification).
- All 900 `eventDate` values use `YYYY-MM-DD` (31 distinct, 2025-01-01 to 2025-01-31); all coordinates are numeric; 0 cells with stray spaces.
- Type conversions needed: `eventDate` text to DATE; `year`, `decimalLatitude`, `decimalLongitude` and `coordinateUncertaintyInMeters` text to NUMBER.
- **Personal data:** none. Observer and contact fields were not retained, so no names, phone numbers or ID numbers are stored.
- Full tables, the 3NF design and the field mapping are in `docs/design/normalization.md`.

### Extract quality and load counts (after the Phase IV load)

- 900 rows; 900 distinct `gbifID` values; no missing GBIF IDs or scientific names.
- All rows have country code `RW` and the same record-level CC BY 4.0 licence URL.
- SQL cleaning found no duplicate IDs, invalid coordinates, invalid event dates, invalid years or whitespace changes; all 900 rows remained in the cleaned stage and target table.
- The NISR source has 20 annual rows, no duplicate years, no invalid numeric values and no reported-total mismatches; it normalizes to 60 park/year target rows.

### DOI and reproducibility note

The DOI above identifies the published dataset; it is **not** a newly minted DOI for a GBIF download job. This project used the public search API and records the query and access date instead of claiming a download receipt that was not generated. If the instructor specifically requires a DOI-bearing GBIF download receipt, create an authenticated GBIF download and replace/update this extract and its provenance with that genuine receipt. The current CSV meets the 500-record volume requirement but does not substitute for a download DOI where one is explicitly required.
