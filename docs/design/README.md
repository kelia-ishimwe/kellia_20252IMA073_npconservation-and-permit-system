# National Parks Conservation and Permit System

Phase II logical design retained as the basis for the Phase IV physical design.

## Folder contents

- `data/raw/Rwanda_National_Park_Visits_2005_2024.csv` — copied unchanged from the project's NISR source file.
- `data/raw/Rwanda_GBIF_Biodiversity.csv` — 900-record Rwanda-filtered GBIF public API extract; the empty header-only placeholder is excluded from the submission data.
- `data/dataset_card.md` — source provenance, grain, initial quality checks and outstanding GBIF details.
- `docs/design/normalization.md` — UNF to 3NF explanation, real NISR sample rows and field mapping.
- `docs/design/erd.png` and `docs/design/erd.drawio` — Phase IV physical ERD and editable source.
- `docs/design/data_dictionary.md` — Phase IV physical columns, constraints, 3NF justifications, indexes and FK actions.
- `database/ddl/` — table definitions, named constraints, indexes and views.
- `database/dml/` — text-only staging, cleaning and parent-first data load scripts.
- `database/tests/` — expected constraint/delete-rule failures and final validation.
- `queries/phase4_test_queries.sql` — join, grouping, subquery and view examples.

## Data notes

The Phase IV schema and scripts have been run in the PDB. The NISR CSV has 20 physical annual rows (60 park-year measures); the GBIF API extract contains 900 real Rwanda occurrence records, exceeding the 500-record threshold. It is from EOD - eBird Observation Dataset (dataset DOI `10.15468/aomfnb`, CC BY 4.0), retrieved on 2026-12-02. The dataset DOI is not a DOI for a newly created GBIF download. Do not invent records or imply that Rwanda-wide GBIF records are inside the three national parks.

GBIF source search: https://www.gbif.org/occurrence/search?country=RW

## Run order

1. Connect as `KELLIA_ADMIN` to `B_20252IMA073_KELLIA_NPC_DB` and run `database/install_all.sql` once.
2. Import both raw CSV files into `STG_NISR_VISIT_RAW` and `STG_GBIF_OCCURRENCE_RAW` with every column treated as text. Use the SQL*Loader control files `database/dml/05a_nisr_load.ctl` and `database/dml/05b_gbif_load.ctl` or SQL Developer Import Data.
3. Run `database/dml/06_clean.sql` and `database/dml/07_load_tables.sql`. The latter records the GBIF dataset DOI and API access date and blocks if fewer than 500 cleaned occurrence rows are present.
4. Run `database/ddl/03_indexes.sql`, the scripts in `database/tests/`, and `queries/phase4_test_queries.sql`.
5. SQL*Plus transcripts and screenshots showing the PDB name are stored in `screenshots/`.

The Phase IV schema, real-data load, indexes, tests and final validation have
been executed successfully in the project PDB. The dataset DOI is not a DOI
for a GBIF download job; see `data/dataset_card.md` for the source limitation.
