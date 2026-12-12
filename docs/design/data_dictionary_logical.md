# Phase II logical data dictionary

**Student:** ISHIMWE HAKORIMANA Kellia  
**Student ID:** 20252IMA073  
**Group:** B  
**Project:** National Parks Conservation and Permit System (NPC)

This is the logical (Phase II) view of the design: every entity, its columns, whether each column is required, its key or uniqueness role, and its meaning. Oracle data types, sizes and physical constraint names are deliberately left out here; they were added in Phase IV and are in [`data_dictionary.md`](data_dictionary.md). The relationships, cardinality and optionality are drawn in [`erd.png`](erd.png).

Key: **PK** primary key, **FK** foreign key, **UQ** unique, **CK** value check. "Required" means the column must always hold a value.

## DATA_SOURCE

**Purpose / 3NF:** One row per publication or imported dataset, so source publisher, URL, licence note and retrieval date are stored once and reused by facts and occurrence records.

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| source_id | Yes | PK; system-generated | Stable internal key used by facts to cite their source. |
| source_title | Yes | — | Human-readable publication or export title for reports. |
| publisher | Yes | — | Organization responsible for the source, preserving provenance. |
| source_url | Yes | UQ | Stable source URL or DOI landing page; prevents duplicate source records. |
| licence_note | No | — | Records source-level reuse terms or an explicit note that they need verification. |
| date_collected | Yes | — | Project retrieval/import date, not the event period represented by the dataset. |

## PARK

**Purpose / 3NF:** One row per national park. District and operational status belong to the park, not to annual facts or applications.

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| park_id | Yes | PK; system-generated | Internal reference for park-related facts and workflows. |
| park_name | Yes | UQ | Official display name; unique to avoid duplicate park entities. |
| district | No | — | Administrative location when known; nullable where the source does not establish it. |
| status | Yes | Default `ACTIVE`; CK | Supports only `ACTIVE` or `INACTIVE`; default is appropriate for a newly maintained park record. |

## VISITOR

**Purpose / 3NF:** One operational applicant profile; contact fields are not repeated on every application. It contains no fabricated survey respondents.

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| visitor_id | Yes | PK; system-generated | Internal applicant key. |
| display_name | Yes | — | Name shown to authorized permit staff. |
| contact_email | No | Unique function-based index | Optional contact method; case/space-normalized uniqueness prevents duplicate email profiles without requiring email for every visitor. |
| phone | No | — | Optional contact number; text preserves international prefixes and formatting. |
| created_at | Yes | Default `SYSTIMESTAMP` | Audit-friendly profile creation instant. |

## PERMIT_TYPE

**Purpose / 3NF:** One row per permit/activity category; fees and descriptions are maintained once rather than copied to applications and permits.

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| permit_type_id | Yes | PK; system-generated | Internal key referenced by applications and capacity slots. |
| type_name | Yes | UQ | Unique category name used in operations and reports. |
| description | No | — | Optional explanation of the category. |
| fee_amount | Yes | Default 0; CK | Prototype fee in currency units; non-negative check prevents invalid charges. |
| status | Yes | Default `ACTIVE`; CK | Restricts availability to `ACTIVE` or `INACTIVE`. |

## STAFF_USER

**Purpose / 3NF:** One database application staff identity and role. Credentials are intentionally not stored in this project table.

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| staff_id | Yes | PK; system-generated | Internal staff reference for optional conservation attribution. |
| username | Yes | UQ | Stable unique staff login/identifier. |
| full_name | Yes | — | Display name for authorized staff workflows. |
| role_name | Yes | CK | Restricts access role to the defined admin, permit, park, conservation or entry roles. |

## LOCATION

**Purpose / 3NF:** One deduplicated location value from a source. Coordinates and locality are not repeated across occurrence rows; fingerprint is generated during staging clean-up from trimmed source location fields (with locality case-normalized).

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| location_id | Yes | PK; system-generated | Internal location key. |
| location_fingerprint | Yes | UQ | SHA-256 text fingerprint used to reuse matching cleaned location records. |
| locality | No | — | Published locality description; nullable when absent. |
| decimal_latitude | No | CK | Latitude at source precision; null when absent or invalid; bounded to -90..90. |
| decimal_longitude | No | CK | Longitude at source precision; null when absent or invalid; bounded to -180..180. |
| coordinate_uncertainty_m | No | CK | Source coordinate uncertainty in metres; cannot be negative. |

## TAXON

**Purpose / 3NF:** One row per distinct scientific-name taxon. Occurrences and observations refer to this table rather than repeating the taxonomic hierarchy.

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| taxon_id | Yes | PK; system-generated | Internal taxon reference. |
| gbif_taxon_key | No | UQ | Optional external GBIF taxon identifier; unique when supplied. |
| scientific_name | Yes | UQ | Canonical name used to resolve occurrences; unique in the project taxon catalogue. |
| taxon_rank | No | — | Source rank (for example species or genus); nullable if not supplied. |
| kingdom | No | — | Optional upper-level classification from the export. |
| phylum | No | — | Optional classification from the export. |
| class_name | No | — | Optional classification from the export. |
| order_name | No | — | Optional classification from the export. |
| family | No | — | Optional classification from the export. |
| genus | No | — | Optional classification from the export. |
| species | No | — | Optional species-level name from the export. |

## ANNUAL_PARK_VISIT

**Purpose / 3NF:** One aggregate park/year measure and its source. Its composite PK prevents multiple totals for the same park in the same year.

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| park_id | Yes | PK; FK | Identifies the park summarized; part of the natural composite key. |
| visit_year | Yes | PK; CK | Calendar year; range protects against impossible project periods. |
| visitor_count | Yes | CK | Aggregate number of visits; cannot be negative. |
| source_id | Yes | FK | Dataset/publication that supports this aggregate. |

## PARK_CAPACITY

**Purpose / 3NF:** Junction/fact table resolving the park-to-permit-type many-to-many relationship, with capacity defined per date.

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| capacity_id | Yes | PK; system-generated | Surrogate row key for a configured capacity slot. |
| park_id | Yes | FK | Park receiving this capacity; park deletion cascades only its dependent configuration. |
| permit_type_id | Yes | FK | Permit category governed by the slot. |
| capacity_date | Yes | UQ | Calendar day for this capacity; part of the unique park/type/date slot. |
| max_visitors | Yes | CK | Configured maximum; must be positive. |

## PERMIT_APPLICATION

**Purpose / 3NF:** One visitor request for a park, permit type, date and group size. Review details belong to the request lifecycle.

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| application_id | Yes | PK; system-generated | Internal request identifier. |
| visitor_id | Yes | FK | Applicant; references the normalized visitor profile. |
| park_id | Yes | FK | Requested park. |
| permit_type_id | Yes | FK | Requested permit/activity type. |
| visit_date | Yes | — | Requested attendance date. |
| group_size | Yes | CK | Number in the request; limited to 1..50 by prototype business rule. |
| application_status | Yes | Default `PENDING`; CK | Lifecycle state constrained to pending, approved, rejected or cancelled. |
| application_note | No | — | Optional applicant or reviewer note. |
| submitted_at | Yes | Default `SYSTIMESTAMP` | Submission timestamp. |
| reviewed_at | No | — | Set when a decision is recorded; null while not reviewed. |
| reviewed_by | No | — | Reviewer identifier snapshot used by the existing PL/SQL API; nullable until review. |

## PERMIT

**Purpose / 3NF:** One issued permit for an approved application. A unique application FK enforces at most one permit per request.

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| permit_id | Yes | PK; system-generated | Internal issued-permit key. |
| application_id | Yes | UQ; FK | The source application; unique to prevent multiple permits for one application. |
| permit_code | Yes | UQ | Publicly usable permit reference; unique for verification. |
| issued_at | Yes | Default `SYSTIMESTAMP` | Issuance instant. |
| valid_on | Yes | — | Date for which the permit is valid. |
| permit_status | Yes | Default `ACTIVE`; CK | Only active, used, cancelled or expired permits are accepted. |

## PAYMENT

**Purpose / 3NF:** One payment attempt/state associated with a permit; amounts and references are not stored on the application or permit row.

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| payment_id | Yes | PK; system-generated | Internal payment record key. |
| permit_id | Yes | FK | Permit whose prototype payment is recorded. |
| amount | Yes | CK | Non-negative monetary amount. |
| payment_reference | No | UQ | Optional external transaction reference; unique when supplied. |
| payment_status | Yes | Default `PENDING`; CK | Restricts payment lifecycle to pending, paid, failed or refunded. |
| recorded_at | Yes | Default `SYSTIMESTAMP` | Last payment-state recording timestamp. |

## PARK_ENTRY

**Purpose / 3NF:** One gate verification event per permit in this prototype; the UQ rule prevents duplicate entry for a permit.

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| entry_id | Yes | PK; system-generated | Internal entry event key. |
| permit_id | Yes | UQ; FK | Permit checked at the gate; unique to model a single permitted entry in this prototype. |
| entry_time | Yes | Default `SYSTIMESTAMP` | Actual verification time. |
| verified_by | Yes | — | Staff identity snapshot that verified the permit. |
| entry_status | Yes | Default `ENTERED`; CK | Restricts outcome to entered, denied or exited. |

## CONSERVATION_INCIDENT

**Purpose / 3NF:** One conservation incident report, separate from access requests and taxon observations.

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| incident_id | Yes | PK; system-generated | Internal incident key. |
| park_id | Yes | FK | Park where the incident occurred. |
| reported_by | No | FK; ON DELETE SET NULL | Optional reporting staff member; report survives if that staff account is removed. |
| incident_category | Yes | — | Incident classification for review and reporting. |
| incident_description | Yes | — | Human-readable incident details. |
| incident_date | Yes | Default `TRUNC(SYSDATE)` | Reported incident day, defaulting to the current date. |
| incident_status | Yes | Default `OPEN`; CK | Restricts progress to open, under review or resolved. |
| created_at | Yes | Default `SYSTIMESTAMP` | Record creation time. |

## CONSERVATION_OBSERVATION

**Purpose / 3NF:** One field observation. Park, optional identified taxon and optional recorder are foreign-key relationships rather than repeated text.

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| observation_id | Yes | PK; system-generated | Internal observation key. |
| park_id | Yes | FK | Park in which the observation was made. |
| taxon_id | No | FK | Optional identification; observations may be recorded before taxonomic confirmation. |
| recorded_by | No | FK; ON DELETE SET NULL | Optional recorder; observation remains if staff account is removed. |
| observation_date | Yes | — | Date of observation. |
| observation_notes | No | — | Optional field notes; does not replace structured taxon/source data. |
| created_at | Yes | Default `SYSTIMESTAMP` | Record creation time. |

## OCCURRENCE

**Purpose / 3NF:** One biodiversity occurrence from the imported GBIF download. Taxon, source and location are resolved into separate entities. Rwanda-wide records are not automatically represented as park observations.

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| occurrence_id | Yes | PK; system-generated | Internal occurrence-row key. |
| gbif_id | Yes | UQ | Required unique GBIF occurrence identifier used for idempotent imports. |
| occurrence_id_source | No | — | Optional publisher identifier; not globally unique across publishers or datasets. |
| taxon_id | No | FK | Optional resolved taxon for future/manual records; this import excludes and counts source rows with a missing scientific name. |
| source_id | Yes | FK | Required download/source provenance for every imported row. |
| location_id | No | FK; ON DELETE SET NULL | Optional reusable published location; occurrence remains if location is removed. |
| event_date | No | — | Parsed observation/collection date when valid; raw value remains in staging. |
| event_year | No | CK | Valid source year or parsed date year; bounded and optional. |
| basis_of_record | No | — | GBIF record evidence category, when supplied. |
| country_code | No | CK | Source country code; two characters when present. |
| dataset_name | No | — | Dataset title as provided by the export. |
| license | No | — | Record-level licence preserved from the GBIF export. |

## AUDIT_LOG

**Purpose / 3NF:** One audit event. It is intentionally not FK-constrained to one business table because `table_name`/`record_key` can identify several entity types and history should survive operational deletion.

| Column | Required | Key / uniqueness | Meaning |
|---|:-:|---|---|
| audit_id | Yes | PK; system-generated | Internal audit-event key. |
| table_name | Yes | — | Name of the audited table; generic to preserve multiple event sources. |
| record_key | No | — | Text key of the changed business record. |
| action_name | Yes | CK | Restricts action type to insert, update or delete. |
| changed_by | Yes | Default session user | Captures the Oracle session principal when caller does not supply an actor. |
| action_at | Yes | Default `SYSTIMESTAMP` | Timestamp of the audit event. |
| details | No | — | Optional human-readable audit context. |

