# Normalization — Phase II

## 1. Data sources and grains

### Source selection rationale

The Rwanda Statistical Yearbook 2025, published by the National Institute of Statistics of Rwanda (NISR), was selected because it was the latest officially available statistical yearbook at the time of data collection. It provides national park visitation statistics covering the period 2005–2024. The 2026 edition was not yet scheduled for release until 31 December 2026.


**NISR annual visits:** the raw row represents one year and contains three park-specific measures. Its physical grain is one year; after unpivoting, the analytical grain is one park in one year.

**GBIF biodiversity:** the grain is one published occurrence record. `data/raw/Rwanda_GBIF_Biodiversity.csv` holds 900 real records and 23 columns (EOD – eBird Observation Dataset, retrieved from the public GBIF API on 2026-12-02). It has no personal data: observer and contact fields were not retained. The sample values below are copied from this file; nothing is invented.

## 2. UNF (raw NISR structure)

The raw source has repeating park-measure columns in one annual row. Example values copied from the source for 2022–2024:

| year | volcanoes_national_park_visits | akagera_national_park_visits | nyungwe_national_park_visits | total_visits |
|---:|---:|---:|---:|---:|
| 2022 | 34570 | 50971 | 22435 | 107976 |
| 2023 | 47802 | 63341 | 24726 | 135869 |
| 2024 | 53197 | 67661 | 29667 | 150525 |

The park measures are repeated as separate columns. `total_visits` is derived from those measures.

## 3. 1NF

Convert the repeating park columns into one row per park-year. Each cell contains one value and each row has a single park and year.

| year | park_name | annual_visits |
|---:|---|---:|
| 2022 | Volcanoes National Park | 34570 |
| 2022 | Akagera National Park | 50971 |
| 2022 | Nyungwe National Park | 22435 |
| 2023 | Volcanoes National Park | 47802 |
| 2023 | Akagera National Park | 63341 |
| 2023 | Nyungwe National Park | 24726 |
| 2024 | Volcanoes National Park | 53197 |
| 2024 | Akagera National Park | 67661 |
| 2024 | Nyungwe National Park | 29667 |

Candidate key: `(park_name, year)`.

These are three real 1NF tuples after unpivoting the 2024 source row:

| park_name | year | annual_visits |
|---|---:|---:|
| Volcanoes National Park | 2024 | 53197 |
| Akagera National Park | 2024 | 67661 |
| Nyungwe National Park | 2024 | 29667 |

## 4. 2NF

In the 1NF relation, park attributes (such as park name and park description) depend only on `park_name`, not on the whole composite key `(park_name, year)`. This is a partial dependency. Move park details to `PARK`.

**PARK** (`park_id` PK, `park_name` UNIQUE, `park_description`)

**ANNUAL_PARK_VISIT** (`park_id` PK/FK, `visit_year` PK, `annual_visits`, `source_id` FK)

The measure `annual_visits` depends on the complete composite key `(park_id, visit_year)`. Park descriptive attributes are no longer stored in the visit fact table.

Sample 2NF rows from the same 2024 source values (illustrative surrogate IDs; the logical design does not prescribe generated ID values):

**PARK**

| park_id | park_name |
|---:|---|
| 1 | Volcanoes National Park |
| 2 | Akagera National Park |
| 3 | Nyungwe National Park |

**ANNUAL_PARK_VISIT**

| park_id | visit_year | annual_visits |
|---:|---:|---:|
| 1 | 2024 | 53197 |
| 2 | 2024 | 67661 |
| 3 | 2024 | 29667 |

## 5. 3NF

Source details such as publisher, source title, URL, licence and access date depend on `source_id`, not on the park-year key. Store them once in `DATA_SOURCE`, and reference them from the visit fact table. Do not store `total_visits` because it is calculated from the park-level facts.

**DATA_SOURCE** (`source_id` PK, `source_title`, `publisher`, `source_url`, `licence_note`, `date_collected`)

**PARK** (`park_id` PK, `park_name` UNIQUE, `park_description`)

**ANNUAL_PARK_VISIT** (`park_id` PK/FK, `visit_year` PK, `annual_visits`, `source_id` FK)

This removes the transitive dependency on source metadata. A report can calculate a yearly total with `SUM(annual_visits)` grouped by year.

Sample 3NF rows, using the same 2024 facts. `source_id` below denotes the one NISR source row; the generated key value is intentionally not assumed:

**DATA_SOURCE**

| source_id | source_title | publisher |
|---|---|---|
| NISR_2025 | Rwanda Statistical Yearbook 2025, Table 9.1 | NISR (visits credited to RDB) |

**PARK**

| park_id | park_name |
|---:|---|
| 1 | Volcanoes National Park |
| 2 | Akagera National Park |
| 3 | Nyungwe National Park |

**ANNUAL_PARK_VISIT**

| park_id | visit_year | annual_visits | source_id |
|---:|---:|---:|---|
| 1 | 2024 | 53197 | NISR_2025 |
| 2 | 2024 | 67661 | NISR_2025 |
| 3 | 2024 | 29667 | NISR_2025 |

## 5A. GBIF occurrences: UNF → 1NF → 2NF → 3NF (real data)

Dependencies below were tested on all 900 rows: every genus has exactly one family, every family has exactly one order, and every locality has exactly one coordinate pair (0 violations in each test).

### UNF

One wide row per occurrence. Taxonomy (kingdom to species), location (locality, latitude, longitude) and dataset/licence details are repeated on every row. Five real rows (shortened columns):

| gbifID | scientificName | family | genus | eventDate | locality | lat | lon |
|---|---|---|---|---|---|---|---|
| 6605972275 | Ardea alba Linnaeus, 1758 | Ardeidae | Ardea | 2025-01-25 | L39686117 | -1.91026 | 30.047802 |
| 6606017648 | Corvus albus Statius Muller, 1776 | Corvidae | Corvus | 2025-01-02 | L39092192 | -1.94087 | 30.046461 |
| 6606031141 | Anastomus lamelligerus Temminck, 1823 | Ciconiidae | Anastomus | 2025-01-25 | L39686117 | -1.91026 | 30.047802 |
| 6606283525 | Hedydipna collaris (Vieillot, 1819) | Nectariniidae | Hedydipna | 2025-01-16 | L11725270 | -2.459632 | 29.092717 |
| 6606285650 | Hemitesia neumanni (Rothschild, 1908) | Cettiidae | Urosphena | 2025-01-16 | L11725270 | -2.459632 | 29.092717 |

### 1NF

The CSV is already flat: each cell holds one value and there are no repeating groups, so the key is `gbifID` (900 distinct values, 0 duplicates). The only 1NF issue is that every column arrives as text; dates, years and coordinates need type conversion (section 10). No split is needed at this step.

These three 1NF rows are projected from the real source records above:

| gbifID | scientificName | eventDate | locality |
|---:|---|---|---|
| 6605972275 | Ardea alba Linnaeus, 1758 | 2025-01-25 | L39686117 |
| 6606017648 | Corvus albus Statius Muller, 1776 | 2025-01-02 | L39092192 |
| 6606031141 | Anastomus lamelligerus Temminck, 1823 | 2025-01-25 | L39686117 |

### 2NF

`gbifID` is a single-column key, so no partial dependency is possible. The relation is already in 2NF.

No split is needed, so the same three real rows remain in 2NF:

| gbifID | scientificName | eventDate | locality |
|---:|---|---|---|
| 6605972275 | Ardea alba Linnaeus, 1758 | 2025-01-25 | L39686117 |
| 6606017648 | Corvus albus Statius Muller, 1776 | 2025-01-02 | L39092192 |
| 6606031141 | Anastomus lamelligerus Temminck, 1823 | 2025-01-25 | L39686117 |

### 3NF

Transitive dependencies are removed, one split at a time:

| Split | Dependency removed (one sentence) | Real example |
|---|---|---|
| `LOCATION` (locality, latitude, longitude, uncertainty) | Latitude and longitude depend on `locality`, not directly on `gbifID` (transitive: gbifID → locality → coordinates). 900 rows share only 150 distinct localities. | Locality L11725270 → -2.459632, 29.092717 (used by two of the five rows above) |
| `TAXON` (scientific name and classification) | Genus, family, order, class, phylum and kingdom depend on the scientific name, not on the occurrence (gbifID → scientificName → classification). 900 rows share 273 distinct names. | Cettiidae / Urosphena belong to the name Hemitesia neumanni, not to the single sighting |
| Classification chain | Within the classification, order depends on family and family on genus (genus → family → order); no genus has two families and no family has two orders. | Ardea → Ardeidae → Pelecaniformes |
| `DATA_SOURCE` (dataset name, licence, publisher) | Dataset name and licence are identical on all 900 rows and describe the source, not the occurrence. | eBird, CC BY 4.0 |

Result: `OCCURRENCE` (gbifID, occurrenceID, event date, year, basisOfRecord, countryCode) with foreign keys to `TAXON`, `LOCATION` and `DATA_SOURCE`.

Sample 3NF projections of three of the same records (the surrogate IDs shown are explanatory labels, not claimed database-generated values):

**TAXON**

| taxon_id | scientific_name | taxon_rank |
|---|---|---|
| T_ARDEA | Ardea alba Linnaeus, 1758 | SPECIES |
| T_CORVUS | Corvus albus Statius Muller, 1776 | SPECIES |
| T_ANASTOMUS | Anastomus lamelligerus Temminck, 1823 | SPECIES |

**LOCATION**

| location_id | locality | latitude | longitude |
|---|---|---:|---:|
| L39686117 | L39686117 | -1.91026 | 30.047802 |
| L39092192 | L39092192 | -1.94087 | 30.046461 |

**OCCURRENCE**

| gbif_id | taxon_id | location_id | event_date | country_code |
|---:|---|---|---|---|
| 6605972275 | T_ARDEA | L39686117 | 2025-01-25 | RW |
| 6606017648 | T_CORVUS | L39092192 | 2025-01-02 | RW |
| 6606031141 | T_ANASTOMUS | L39686117 | 2025-01-25 | RW |

The three occurrence rows refer to two distinct locations; `L39686117` is stored once in `LOCATION` and referenced by two occurrences.

**Phase IV mapping:** `TAXON` keeps the scientific name and rank used by the occurrence catalogue and an optional GBIF taxon key for future imports. Kingdom, phylum, class, order, family, genus and species remain in the raw and staging data only. Current reports do not use those fields. This keeps the genus → family → order dependency out of `TAXON` without discarding the source values.

### Worked trace of one record (for the in-class demonstration)

Raw record `gbifID 6606285650`:

| Raw value | Ends up in |
|---|---|
| 6606285650 | `OCCURRENCE.gbif_id` |
| URN:catalog:CLO:EBIRD:OBS2791632951 | `OCCURRENCE.occurrence_id_source` |
| HUMAN_OBSERVATION | `OCCURRENCE.basis_of_record` |
| Hemitesia neumanni (Rothschild, 1908), SPECIES | One `TAXON` row (`scientific_name`, `taxon_rank`) |
| Animalia … Cettiidae, Urosphena, Urosphena neumanni | Raw CSV and staging only; these classification values are not copied into `TAXON` |
| 2025-01-16, 2025 | `OCCURRENCE.event_date`, `event_year` |
| L11725270, -2.459632, 29.092717, (empty uncertainty) | one `LOCATION` row |
| RW | `OCCURRENCE.country_code` |
| CLO, EBIRD (institution and collection codes) | dropped from the logical model (publisher codes, not used by the application) |
| eBird, CC BY 4.0 licence URL | `OCCURRENCE.dataset_name`, `license` and the `DATA_SOURCE` row |

## 6. Additional logical entities for the conservation/permit system

These are proposed application entities for the system workflow, not rows claimed to exist in the NISR CSV or the Rwanda-wide GBIF occurrence extract:

- `VISITOR` — applicant/visitor account.
- `PERMIT_APPLICATION` — request for a park visit.
- `PERMIT` — approved permit issued from an application.
- `PAYMENT` — prototype payment status/transaction reference.
- `PARK_ENTRY` — gate verification and entry event.
- `CONSERVATION_OBSERVATION` — ranger/conservation observation.
- `TAXON` — standardized taxon information from GBIF.
- `OCCURRENCE` — one GBIF occurrence record.
- `LOCATION` — occurrence locality and coordinates, where provided.
- `DATA_SOURCE` — source provenance for imported data.

Do not join a GBIF occurrence to a park unless the record's locality/coordinates have been checked against an authoritative park boundary. Rwanda-wide occurrence data may be outside the three parks.

## 7. Raw-field mapping (NISR CSV)

| Raw field | Target | Mapping / treatment |
|---|---|---|
| `index` | Dropped from logical model | Row-order artifact; not a stable business key |
| `year` | `ANNUAL_PARK_VISIT.visit_year` | Integer year |
| `volcanoes_national_park_visits` | `ANNUAL_PARK_VISIT.annual_visits` | One row with Volcanoes `park_id` per year |
| `akagera_national_park_visits` | `ANNUAL_PARK_VISIT.annual_visits` | One row with Akagera `park_id` per year |
| `nyungwe_national_park_visits` | `ANNUAL_PARK_VISIT.annual_visits` | One row with Nyungwe `park_id` per year |
| `total_visits` | Dropped / calculated in query | Derived value; validate during Phase IV |
| `source` | `DATA_SOURCE` | Store source metadata once and reference by `source_id` |

## 8. GBIF field mapping (checked against the real 23-column export)

| GBIF field | Phase IV target | Notes |
|---|---|---|
| `gbifID` | `OCCURRENCE.gbif_id` | Preserve as source record identifier |
| `occurrenceID` | `OCCURRENCE.occurrence_id_source` | Nullable if source omits it |
| `scientificName`, `taxonRank` | `TAXON.scientific_name`, `TAXON.taxon_rank` | Occurrences link to the taxon by `taxon_id` |
| `kingdom`, `phylum`, `class`, `order`, `family`, `genus`, `species` | Raw CSV and staging only | No current report uses these classifications; keeping them out of `TAXON` avoids the inter-rank dependencies |
| `eventDate`, `year` | `OCCURRENCE.event_date`, `OCCURRENCE.event_year` | Convert text to DATE and NUMBER in Phase IV |
| `locality`, `decimalLatitude`, `decimalLongitude`, `coordinateUncertaintyInMeters` | `LOCATION` | Preserve original values in raw; validate coordinates in Phase IV |
| `basisOfRecord`, `datasetName`, `license` | `OCCURRENCE.basis_of_record`, `OCCURRENCE.dataset_name`, `OCCURRENCE.license` | Record-level source metadata; `source_id` links to the extract provenance in `DATA_SOURCE` |
| `countryCode` | `OCCURRENCE.country_code` | Present on every row (`RW`) |
| `institutionCode`, `collectionCode` | Raw CSV and staging only | Publisher codes (`CLO`, `EBIRD`); not needed by the application |

## 9. Phase II quality report (raw files, nothing fixed)

Measured on the raw files exactly as stored in `data/raw/`; no value was changed. The cleaning checklist is carried out in Phase IV.

**GBIF (900 rows, 23 columns):**

| Check | Count |
|---|---:|
| Duplicate `gbifID` values | 0 |
| Fully duplicated rows (ignoring `gbifID`) | 0 |
| Missing `scientificName` or `eventDate` | 0 |
| Missing `species` (rows where `taxonRank` is GENUS) | 15 |
| Missing `coordinateUncertaintyInMeters` | 900 (the whole column is empty) |
| Rows where the genus in `scientificName` differs from the `genus` column (taxonomic synonym or reclassification) | 63 |
| Cells with leading or trailing spaces | 0 |
| Non-numeric latitude or longitude | 0 |
| Distinct `eventDate` values (all `YYYY-MM-DD`, 2025-01-01 to 2025-01-31) | 31 |
| Distinct `scientificName` / `genus` / `family` / `order` / `locality` | 273 / 178 / 68 / 22 / 150 |

**NISR (20 annual rows):** no duplicate years, no missing values, all visit figures numeric. `total_visits` is derived and is checked against the park sums in Phase IV.

## 10. Type conversions the fields will need

| Raw field (text in the CSV) | Target type | Where |
|---|---|---|
| `eventDate` (`2025-01-25`) | DATE | `OCCURRENCE.event_date` |
| `year` | NUMBER (4 digits) | `OCCURRENCE.event_year` |
| `decimalLatitude`, `decimalLongitude` | NUMBER (decimal degrees) | `LOCATION` |
| `coordinateUncertaintyInMeters` (empty) | NUMBER, nullable | `LOCATION` |
| `gbifID` (10 digits) | text key (VARCHAR2) | `OCCURRENCE.gbif_id` |
| NISR `year` and the four visit columns | NUMBER | `ANNUAL_PARK_VISIT` |

## 11. Many-to-many relationships

Parks and permit types are many-to-many (a park offers several permit types and a permit type applies to several parks). The junction table is `PARK_CAPACITY` (park × permit type × date), described in `data_dictionary.md`.
