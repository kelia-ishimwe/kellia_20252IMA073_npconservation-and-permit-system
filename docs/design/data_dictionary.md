# Phase IV physical data dictionary

**Student:** ISHIMWE HAKORIMANA Kellia  
**Student ID:** 20252IMA073  
**Group:** B  
**Project:** National Parks Conservation and Permit System (NPC)  
**Target:** Oracle Database 21c, PDB `B_20252IMA073_KELLIA_NPC_DB`

This is the physical dictionary for `database/ddl/01_create_tables.sql` and
`database/ddl/02_constraints.sql`. The final ERD in `erd.png` and
`erd.drawio` describes these 17 tables plus the two Phase VI tables (`HOLIDAYS`,
`NPC_PHASE6_AUDIT_LOG`, shown in yellow without foreign keys). Constraints are explicitly named;
the column-level `nn_*` constraints are in the table-creation script and all
other constraints are in the constraints script. Primary/unique indexes and
additional indexes are stored in `NPC_IDX`; table segments and text stages are
stored in `NPC_DATA`.

## Design and normalization decisions

- Each table represents one entity or fact grain: one source, park, visitor,
  permit type, staff account, distinct location, taxon, annual park statistic,
  capacity slot, application, permit, payment, gate entry, incident,
  conservation observation, biodiversity occurrence or audit event.
- The tables use surrogate identity keys for independently managed entities.
  `ANNUAL_PARK_VISIT` instead uses the natural composite key
  `(park_id, visit_year)` because only one annual fact per park and year is
  valid. `PARK_CAPACITY` has a surrogate key plus a unique park/type/date slot.
- Attributes describe only their table's key; repeating groups are separated
  into independent rows. Park and permit type are related through
  `PARK_CAPACITY`; an application references one of each. Occurrence taxonomy
  and location data are separately stored and can be reused. Thus non-key
  attributes do not depend on only part of a composite key or transitively on
  a non-key attribute (3NF).
- `DATA_SOURCE` preserves dataset provenance; it does not duplicate source
  metadata into every annual fact. `OCCURRENCE` retains the record-level
  `license`, dataset name and source reference. `AUDIT_LOG` intentionally has
  no polymorphic foreign key: it records history for several table types and
  should not disappear when an operational row is removed.
- `VISITOR` is an operational permit applicant, not a row inferred from the
  public aggregate data. The NISR dataset is park/year aggregates; GBIF
  records are not assigned to a park unless a verified spatial match exists.
- Names and status values use checks/defaults to prevent unsupported states.
  Monetary amounts and visitor measures are non-negative; dates and
  coordinates are bounded where those bounds are meaningful.

## Column dictionary

`NULL?` is Yes only when the column is nullable. Constraint names follow
`pk_<table>`, `fk_<child>_<parent>`, `uq_<table>_<column>`,
`ck_<table>_<column>`, `nn_<table>_<column>` and `idx_<table>_<column>`.
`IDENTITY` means Oracle generates a value by default while still allowing an
explicit value for controlled migration/tests.

### DATA_SOURCE

**Purpose / 3NF:** One row per publication or imported dataset, so source
publisher, URL, licence note and retrieval date are stored once and reused by
facts and occurrence records.

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| source_id | NUMBER(10) | No | PK `pk_data_source`; identity; NN | Stable internal key used by facts to cite their source. |
| source_title | VARCHAR2(200) | No | NN `nn_data_source_source_title` | Human-readable publication or export title for reports. |
| publisher | VARCHAR2(160) | No | NN `nn_data_source_publisher` | Organization responsible for the source, preserving provenance. |
| source_url | VARCHAR2(500) | No | UQ `uq_data_source_source_url`; NN | Stable source URL or DOI landing page; prevents duplicate source records. |
| licence_note | VARCHAR2(1000) | Yes | — | Records source-level reuse terms or an explicit note that they need verification. |
| date_collected | DATE | No | NN `nn_data_source_date_collected` | Project retrieval/import date, not the event period represented by the dataset. |

### PARK

**Purpose / 3NF:** One row per national park. District and operational status
belong to the park, not to annual facts or applications.

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| park_id | NUMBER(10) | No | PK `pk_park`; identity; NN | Internal reference for park-related facts and workflows. |
| park_name | VARCHAR2(100) | No | UQ `uq_park_park_name`; NN | Official display name; unique to avoid duplicate park entities. |
| district | VARCHAR2(100) | Yes | — | Administrative location when known; nullable where the source does not establish it. |
| status | VARCHAR2(12) | No | Default `ACTIVE`; CK `ck_park_status`; NN | Supports only `ACTIVE` or `INACTIVE`; default is appropriate for a newly maintained park record. |

### VISITOR

**Purpose / 3NF:** One operational applicant profile; contact fields are not
repeated on every application. It contains no fabricated survey respondents.

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| visitor_id | NUMBER(10) | No | PK `pk_visitor`; identity; NN | Internal applicant key. |
| display_name | VARCHAR2(120) | No | NN `nn_visitor_display_name` | Name shown to authorized permit staff. |
| contact_email | VARCHAR2(160) | Yes | Unique function-based index `uq_visitor_contact_email_lc` | Optional contact method; case/space-normalized uniqueness prevents duplicate email profiles without requiring email for every visitor. |
| phone | VARCHAR2(30) | Yes | — | Optional contact number; text preserves international prefixes and formatting. |
| created_at | TIMESTAMP | No | Default `SYSTIMESTAMP`; NN | Audit-friendly profile creation instant. |

### PERMIT_TYPE

**Purpose / 3NF:** One row per permit/activity category; fees and descriptions
are maintained once rather than copied to applications and permits.

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| permit_type_id | NUMBER(10) | No | PK `pk_permit_type`; identity; NN | Internal key referenced by applications and capacity slots. |
| type_name | VARCHAR2(80) | No | UQ `uq_permit_type_type_name`; NN | Unique category name used in operations and reports. |
| description | VARCHAR2(400) | Yes | — | Optional explanation of the category. |
| fee_amount | NUMBER(12,2) | No | Default 0; CK `ck_permit_type_fee_amount`; NN | Prototype fee in currency units; non-negative check prevents invalid charges. |
| status | VARCHAR2(12) | No | Default `ACTIVE`; CK `ck_permit_type_status`; NN | Restricts availability to `ACTIVE` or `INACTIVE`. |

### STAFF_USER

**Purpose / 3NF:** One database application staff identity and role. Credentials
are intentionally not stored in this project table.

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| staff_id | NUMBER(10) | No | PK `pk_staff_user`; identity; NN | Internal staff reference for optional conservation attribution. |
| username | VARCHAR2(80) | No | UQ `uq_staff_user_username`; NN | Stable unique staff login/identifier. |
| full_name | VARCHAR2(120) | No | NN `nn_staff_user_full_name` | Display name for authorized staff workflows. |
| role_name | VARCHAR2(30) | No | CK `ck_staff_user_role_name`; NN | Restricts access role to the defined admin, permit, park, conservation or entry roles. |

### LOCATION

**Purpose / 3NF:** One deduplicated location value from a source. Coordinates
and locality are not repeated across occurrence rows; fingerprint is generated
during staging clean-up from trimmed source location fields (with locality
case-normalized).

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| location_id | NUMBER(10) | No | PK `pk_location`; identity; NN | Internal location key. |
| location_fingerprint | VARCHAR2(64) | No | UQ `uq_location_fingerprint`; NN | SHA-256 text fingerprint used to reuse matching cleaned location records. |
| locality | VARCHAR2(300) | Yes | — | Published locality description; nullable when absent. |
| decimal_latitude | NUMBER(10,7) | Yes | CK `ck_location_latitude` | Latitude at source precision; null when absent or invalid; bounded to -90..90. |
| decimal_longitude | NUMBER(11,7) | Yes | CK `ck_location_longitude` | Longitude at source precision; null when absent or invalid; bounded to -180..180. |
| coordinate_uncertainty_m | NUMBER(12,2) | Yes | CK `ck_location_uncertainty` | Source coordinate uncertainty in metres; cannot be negative. |

### TAXON

**Purpose / 3NF:** One row per distinct scientific-name taxon. Occurrences and
observations reference its identity key. Rank describes the taxon; the unused
GBIF classification fields (kingdom through species) remain in the raw CSV and
staging only, keeping dependencies such as genus → family → order out of this table.

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| taxon_id | NUMBER(10) | No | PK `pk_taxon`; identity; NN | Internal taxon reference. |
| gbif_taxon_key | NUMBER(19) | Yes | UQ `uq_taxon_gbif_key` | Optional external GBIF taxon identifier; unique when supplied. |
| scientific_name | VARCHAR2(300) | No | UQ `uq_taxon_scientific_name`; NN | Canonical name used to resolve occurrences; unique in the project taxon catalogue. |
| taxon_rank | VARCHAR2(40) | Yes | — | Source rank (for example species or genus); nullable if not supplied. |

### ANNUAL_PARK_VISIT

**Purpose / 3NF:** One aggregate park/year measure and its source. Its
composite PK prevents multiple totals for the same park in the same year.

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| park_id | NUMBER(10) | No | PK `pk_annual_park_visit`; FK `fk_annual_park_visit_park`; NN | Identifies the park summarized; part of the natural composite key. |
| visit_year | NUMBER(4) | No | PK; CK `ck_annual_park_visit_year`; NN | Calendar year; range protects against impossible project periods. |
| visitor_count | NUMBER(12) | No | CK `ck_annual_park_visit_count`; NN | Aggregate number of visits; cannot be negative. |
| source_id | NUMBER(10) | No | FK `fk_annual_park_visit_data_source`; NN | Dataset/publication that supports this aggregate. |

### PARK_CAPACITY

**Purpose / 3NF:** Junction/fact table resolving the park-to-permit-type
many-to-many relationship, with capacity defined per date.

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| capacity_id | NUMBER(10) | No | PK `pk_park_capacity`; identity; NN | Surrogate row key for a configured capacity slot. |
| park_id | NUMBER(10) | No | FK `fk_park_capacity_park`; NN | Park receiving this capacity; park deletion cascades only its dependent configuration. |
| permit_type_id | NUMBER(10) | No | FK `fk_park_capacity_permit_type`; NN | Permit category governed by the slot. |
| capacity_date | DATE | No | UQ `uq_park_capacity_slot`; NN | Calendar day for this capacity; part of the unique park/type/date slot. |
| max_visitors | NUMBER(8) | No | CK `ck_park_capacity_max_visitors`; NN | Configured maximum; must be positive. |

### PERMIT_APPLICATION

**Purpose / 3NF:** One visitor request for a park, permit type, date and
group size. Review details belong to the request lifecycle.

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| application_id | NUMBER(10) | No | PK `pk_permit_application`; identity; NN | Internal request identifier. |
| visitor_id | NUMBER(10) | No | FK `fk_permit_application_visitor`; NN | Applicant; references the normalized visitor profile. |
| park_id | NUMBER(10) | No | FK `fk_permit_application_park`; NN | Requested park. |
| permit_type_id | NUMBER(10) | No | FK `fk_permit_application_permit_type`; NN | Requested permit/activity type. |
| visit_date | DATE | No | NN `nn_permit_application_visit_date` | Requested attendance date. |
| group_size | NUMBER(4) | No | CK `ck_permit_application_group_size`; NN | Number in the request; limited to 1..50 by prototype business rule. |
| application_status | VARCHAR2(12) | No | Default `PENDING`; CK `ck_permit_application_status`; NN | Lifecycle state constrained to pending, approved, rejected or cancelled. |
| application_note | VARCHAR2(500) | Yes | — | Optional applicant or reviewer note. |
| submitted_at | TIMESTAMP | No | Default `SYSTIMESTAMP`; NN | Submission timestamp. |
| reviewed_at | TIMESTAMP | Yes | — | Set when a decision is recorded; null while not reviewed. |
| reviewed_by | VARCHAR2(128) | Yes | — | Reviewer identifier snapshot used by the existing PL/SQL API; nullable until review. |

### PERMIT

**Purpose / 3NF:** One issued permit for an approved application. A unique
application FK enforces at most one permit per request.

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| permit_id | NUMBER(10) | No | PK `pk_permit`; identity; NN | Internal issued-permit key. |
| application_id | NUMBER(10) | No | UQ `uq_permit_application`; FK `fk_permit_permit_application`; NN | The source application; unique to prevent multiple permits for one application. |
| permit_code | VARCHAR2(30) | No | UQ `uq_permit_permit_code`; NN | Publicly usable permit reference; unique for verification. |
| issued_at | TIMESTAMP | No | Default `SYSTIMESTAMP`; NN | Issuance instant. |
| valid_on | DATE | No | NN `nn_permit_valid_on` | Date for which the permit is valid. |
| permit_status | VARCHAR2(12) | No | Default `ACTIVE`; CK `ck_permit_status`; NN | Only active, used, cancelled or expired permits are accepted. |

### PAYMENT

**Purpose / 3NF:** One payment attempt/state associated with a permit; amounts
and references are not stored on the application or permit row.

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| payment_id | NUMBER(10) | No | PK `pk_payment`; identity; NN | Internal payment record key. |
| permit_id | NUMBER(10) | No | FK `fk_payment_permit`; NN | Permit whose prototype payment is recorded. |
| amount | NUMBER(12,2) | No | CK `ck_payment_amount`; NN | Non-negative monetary amount. |
| payment_reference | VARCHAR2(60) | Yes | UQ `uq_payment_reference` | Optional external transaction reference; unique when supplied. |
| payment_status | VARCHAR2(10) | No | Default `PENDING`; CK `ck_payment_status`; NN | Restricts payment lifecycle to pending, paid, failed or refunded. |
| recorded_at | TIMESTAMP | No | Default `SYSTIMESTAMP`; NN | Last payment-state recording timestamp. |

### PARK_ENTRY

**Purpose / 3NF:** One gate verification event per permit in this prototype;
the UQ rule prevents duplicate entry for a permit.

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| entry_id | NUMBER(10) | No | PK `pk_park_entry`; identity; NN | Internal entry event key. |
| permit_id | NUMBER(10) | No | UQ `uq_park_entry_permit`; FK `fk_park_entry_permit`; NN | Permit checked at the gate; unique to model a single permitted entry in this prototype. |
| entry_time | TIMESTAMP | No | Default `SYSTIMESTAMP`; NN | Actual verification time. |
| verified_by | VARCHAR2(128) | No | NN `nn_park_entry_verified_by` | Staff identity snapshot that verified the permit. |
| entry_status | VARCHAR2(10) | No | Default `ENTERED`; CK `ck_park_entry_status`; NN | Restricts outcome to entered, denied or exited. |

### CONSERVATION_INCIDENT

**Purpose / 3NF:** One conservation incident report, separate from access
requests and taxon observations.

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| incident_id | NUMBER(10) | No | PK `pk_conservation_incident`; identity; NN | Internal incident key. |
| park_id | NUMBER(10) | No | FK `fk_conservation_incident_park`; NN | Park where the incident occurred. |
| reported_by | NUMBER(10) | Yes | FK `fk_conservation_incident_staff_user`; ON DELETE SET NULL | Optional reporting staff member; report survives if that staff account is removed. |
| incident_category | VARCHAR2(50) | No | NN `nn_conservation_incident_category` | Incident classification for review and reporting. |
| incident_description | VARCHAR2(1000) | No | NN `nn_conservation_incident_description` | Human-readable incident details. |
| incident_date | DATE | No | Default `TRUNC(SYSDATE)`; NN | Reported incident day, defaulting to the current date. |
| incident_status | VARCHAR2(12) | No | Default `OPEN`; CK `ck_conservation_incident_status`; NN | Restricts progress to open, under review or resolved. |
| created_at | TIMESTAMP | No | Default `SYSTIMESTAMP`; NN | Record creation time. |

### CONSERVATION_OBSERVATION

**Purpose / 3NF:** One field observation. Park, optional identified taxon and
optional recorder are foreign-key relationships rather than repeated text.

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| observation_id | NUMBER(10) | No | PK `pk_conservation_observation`; identity; NN | Internal observation key. |
| park_id | NUMBER(10) | No | FK `fk_conservation_observation_park`; NN | Park in which the observation was made. |
| taxon_id | NUMBER(10) | Yes | FK `fk_conservation_observation_taxon` | Optional identification; observations may be recorded before taxonomic confirmation. |
| recorded_by | NUMBER(10) | Yes | FK `fk_conservation_observation_staff_user`; ON DELETE SET NULL | Optional recorder; observation remains if staff account is removed. |
| observation_date | DATE | No | NN `nn_conservation_observation_date` | Date of observation. |
| observation_notes | VARCHAR2(1000) | Yes | — | Optional field notes; does not replace structured taxon/source data. |
| created_at | TIMESTAMP | No | Default `SYSTIMESTAMP`; NN | Record creation time. |

### OCCURRENCE

**Purpose / 3NF:** One biodiversity occurrence from the imported GBIF
download. Taxon, source and location are resolved into separate entities.
Rwanda-wide records are not automatically represented as park observations.

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| occurrence_id | NUMBER(10) | No | PK `pk_occurrence`; identity; NN | Internal occurrence-row key. |
| gbif_id | VARCHAR2(40) | No | UQ `uq_occurrence_gbif_id`; NN | Required unique GBIF occurrence identifier used for idempotent imports. |
| occurrence_id_source | VARCHAR2(500) | Yes | — | Optional publisher identifier; not globally unique across publishers or datasets. |
| taxon_id | NUMBER(10) | Yes | FK `fk_occurrence_taxon` | Optional resolved taxon for future/manual records; this import excludes and counts source rows with a missing scientific name. |
| source_id | NUMBER(10) | No | FK `fk_occurrence_data_source`; NN | Required download/source provenance for every imported row. |
| location_id | NUMBER(10) | Yes | FK `fk_occurrence_location`; ON DELETE SET NULL | Optional reusable published location; occurrence remains if location is removed. |
| event_date | DATE | Yes | — | Parsed observation/collection date when valid; raw value remains in staging. |
| event_year | NUMBER(4) | Yes | CK `ck_occurrence_year` | Valid source year or parsed date year; bounded and optional. |
| basis_of_record | VARCHAR2(50) | Yes | — | GBIF record evidence category, when supplied. |
| country_code | CHAR(2) | Yes | CK `ck_occurrence_country_code` | Source country code; two characters when present. |
| dataset_name | VARCHAR2(300) | Yes | — | Dataset title as provided by the export. |
| license | VARCHAR2(200) | Yes | — | Record-level licence preserved from the GBIF export. |

### AUDIT_LOG

**Purpose / 3NF:** One audit event. It is intentionally not FK-constrained to
one business table because `table_name`/`record_key` can identify several
entity types and history should survive operational deletion.

| Column | Data type | NULL? | Constraint | Why / description |
|---|---|---:|---|---|
| audit_id | NUMBER(10) | No | PK `pk_audit_log`; identity; NN | Internal audit-event key. |
| table_name | VARCHAR2(30) | No | NN `nn_audit_log_table_name` | Name of the audited table; generic to preserve multiple event sources. |
| record_key | VARCHAR2(100) | Yes | — | Text key of the changed business record. |
| action_name | VARCHAR2(10) | No | CK `ck_audit_log_action`; NN | Restricts action type to insert, update or delete. |
| changed_by | VARCHAR2(128) | No | Default session user; NN | Captures the Oracle session principal when caller does not supply an actor. |
| action_at | TIMESTAMP | No | Default `SYSTIMESTAMP`; NN | Timestamp of the audit event. |
| details | VARCHAR2(1000) | Yes | — | Optional human-readable audit context. |

## Foreign-key delete/update decision table

Oracle does not provide `ON UPDATE CASCADE`. Key values are surrogate identities
or stable external IDs and are not edited during normal operation. If a
correction is unavoidable, the change is performed in a controlled transaction:
update dependent keys explicitly in dependency order, validate all foreign
keys, and keep an audit record. No application depends on cascading key edits.
For `NO ACTION`, Oracle's default is used by omitting an `ON DELETE` clause;
the `RESTRICT` keyword is not valid Oracle syntax.

| FK constraint | Child -> parent | Chosen delete rule | Effect and reason |
|---|---|---|---|
| fk_annual_park_visit_park | ANNUAL_PARK_VISIT -> PARK | NO ACTION | Protects historical park totals; parent delete is rejected while annual facts exist. |
| fk_annual_park_visit_data_source | ANNUAL_PARK_VISIT -> DATA_SOURCE | NO ACTION | Provenance must not disappear while facts reference it. |
| fk_park_capacity_park | PARK_CAPACITY -> PARK | ON DELETE CASCADE | Capacity configuration is dependent on its park and has no independent history. |
| fk_park_capacity_permit_type | PARK_CAPACITY -> PERMIT_TYPE | NO ACTION | Prevents removing a permit category while configured slots refer to it. |
| fk_permit_application_visitor | PERMIT_APPLICATION -> VISITOR | NO ACTION | Keeps request history and protects applicant references. |
| fk_permit_application_park | PERMIT_APPLICATION -> PARK | NO ACTION | A park with requests cannot be physically removed. |
| fk_permit_application_permit_type | PERMIT_APPLICATION -> PERMIT_TYPE | NO ACTION | Preserves request history and its requested category. |
| fk_permit_permit_application | PERMIT -> PERMIT_APPLICATION | NO ACTION | Issued permits retain their source request. |
| fk_payment_permit | PAYMENT -> PERMIT | NO ACTION | Financial/payment history is never cascaded away with a permit. |
| fk_park_entry_permit | PARK_ENTRY -> PERMIT | NO ACTION | Gate history remains linked to its permit. |
| fk_conservation_incident_park | CONSERVATION_INCIDENT -> PARK | NO ACTION | Conservation history prevents deleting a referenced park. |
| fk_conservation_incident_staff_user | CONSERVATION_INCIDENT -> STAFF_USER | ON DELETE SET NULL | Report survives staff departure while optional attribution is cleared. |
| fk_conservation_observation_park | CONSERVATION_OBSERVATION -> PARK | NO ACTION | Retains the required park context of field observations. |
| fk_conservation_observation_taxon | CONSERVATION_OBSERVATION -> TAXON | NO ACTION | Prevents loss of a referenced taxonomic record; taxon is nullable for unidentified observations. |
| fk_conservation_observation_staff_user | CONSERVATION_OBSERVATION -> STAFF_USER | ON DELETE SET NULL | Observation survives staff departure; recorder is optional. |
| fk_occurrence_taxon | OCCURRENCE -> TAXON | NO ACTION | Occurrence provenance is retained; taxon can be null when unresolved. |
| fk_occurrence_data_source | OCCURRENCE -> DATA_SOURCE | NO ACTION | Source download provenance must remain available. |
| fk_occurrence_location | OCCURRENCE -> LOCATION | ON DELETE SET NULL | Occurrence is retained when optional location detail is removed. |

The three delete rules are exercised using temporary fixtures in
`database/tests/09_cascade_tests.sql`; that test rolls its rows back.

## Index inventory and justification

| Index | Columns | Reason |
|---|---|---|
| PK/UQ indexes | Primary and unique key columns | Enforce entity identity, duplicate prevention and fast key lookups; stored in `NPC_IDX`. |
| idx_annual_park_visit_source_id | ANNUAL_PARK_VISIT(source_id) | Supports provenance joins and FK parent maintenance. |
| idx_park_capacity_permit_type | PARK_CAPACITY(permit_type_id) | Covers the non-leading permit-type FK. |
| idx_permit_application_visitor | PERMIT_APPLICATION(visitor_id) | Supports applicant history and FK maintenance. |
| idx_permit_application_permit_type | PERMIT_APPLICATION(permit_type_id) | Supports category filtering and FK maintenance. |
| idx_permit_application_park_date_status | (park_id, visit_date, application_status) | Supports park/date capacity and status lookups; covers the park FK. |
| uq_permit_application | PERMIT(application_id) | Enforces one permit per application and its unique index covers the application FK. |
| idx_payment_permit | PAYMENT(permit_id) | Supports permit-payment joins and FK maintenance. |
| uq_park_entry_permit | PARK_ENTRY(permit_id) | Enforces at most one entry per permit and its unique index covers the permit FK. |
| idx_incident_park_date | (park_id, incident_date) | Supports park incident histories and the park FK. |
| idx_incident_reported_by | CONSERVATION_INCIDENT(reported_by) | Supports optional staff attribution and FK maintenance. |
| idx_observation_park_date | (park_id, observation_date) | Supports park/date observation reports and the park FK. |
| idx_observation_taxon | CONSERVATION_OBSERVATION(taxon_id) | Supports taxon reports and FK maintenance. |
| idx_observation_recorded_by | CONSERVATION_OBSERVATION(recorded_by) | Supports staff attribution and FK maintenance. |
| idx_occurrence_source | OCCURRENCE(source_id) | Supports source provenance joins and FK maintenance. |
| idx_occurrence_location | OCCURRENCE(location_id) | Supports location joins and FK maintenance. |
| idx_occurrence_taxon_date | OCCURRENCE(taxon_id, event_date) | Supports taxon equality plus date-range queries; script records plans before/after. |
| uq_visitor_contact_email_lc | LOWER(TRIM(VISITOR.contact_email)) | Prevents duplicate case/space variants of optional contact email. |

`database/ddl/03_indexes.sql` gathers occurrence statistics and prints the
before/after plan for a taxon/date-range query. Oracle may retain a table scan
if its cost estimate says that is cheaper for a small table; the actual plans
must be retained as evidence rather than claiming an index scan without output.

## Views

| View | Purpose / protection |
|---|---|
| VW_PERMIT_REPORTING | Readable application report joining applicant, park, permit type, permit and payment. |
| VW_ANNUAL_VISIT_SUMMARY | `GROUP BY` annual totals by park and year. |
| VW_POWERBI_APPLICATION_SUMMARY | Aggregate application and group-size counts by park, status and submission date; excludes visitor names. |
| VW_OCCURRENCE_CATALOG | Biodiversity catalogue with taxon and location details. |
| VW_PARK_DIRECTORY | Park listing created `WITH READ ONLY` to prevent edits through the reporting interface. |

## Staging, cleaning and load scope

- `STG_NISR_VISIT_RAW`, `STG_GBIF_OCCURRENCE_RAW`,
  `STG_NISR_VISIT_CLEAN` and `STG_GBIF_OCCURRENCE_CLEAN` use text columns for
  imported source fields; conversion occurs only after load.
- NISR source CSV currently contains 20 annual rows, unpivoted into 60
  park/year values. Its reported total is checked against the three park values
  before cleaning; source values remain in the raw stage.
- The project GBIF CSV contains 900 rows from the public occurrence search API
  for EOD - eBird Observation Dataset (dataset DOI `10.15468/aomfnb`, CC BY
  4.0), retrieved 2026-12-02. The former header-only placeholder contained no
  observations and is excluded from submission files. The DOI is the published
  dataset DOI, not a new download DOI.
  The records are Rwanda-wide and are not assigned to parks without spatial
  boundary validation.
- Visitor, permit, payment, capacity, entry, incident and ranger-observation
  workflow tables are schema-ready but should remain empty until genuine,
  authorized project records exist. They are not populated from aggregate
  public statistics.

## Referential action support in Oracle

| Rule | Oracle support | What happens to the child rows | When and why I apply it |
|---|---|---|---|
| `ON DELETE CASCADE` | Supported | When the parent row is deleted, Oracle deletes all of its child rows too. | Only when the child has no meaning without its parent and keeps no history of its own. I use it once: `PARK_CAPACITY` slots are just configuration of a park. |
| `ON DELETE SET NULL` | Supported (the FK column must be nullable) | The child row stays; its FK column becomes NULL. | When the link is optional and the child record must survive. I use it for staff attribution on incidents and observations, and for an occurrence's location. |
| `NO ACTION` / `RESTRICT` | `NO ACTION` is Oracle's default (write no clause); `RESTRICT` is not valid Oracle syntax | The delete of the parent is rejected with ORA-02292 while child rows exist. | For history that must never be lost: permits, payments, applications and gate entries. This is the safest default, so most keys use it. |
| `ON UPDATE CASCADE` | Not supported in Oracle | Not available. | Not needed: keys are surrogate identities that are never edited. A rare correction is done by hand in one transaction, updating child keys first in dependency order. |
