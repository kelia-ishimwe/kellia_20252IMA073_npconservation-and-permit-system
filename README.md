# National Parks Conservation and Permit System

**Student:** ISHIMWE HAKORIMANA Kellia  
**Student ID:** 20252IMA073  
**Course:** Database Development with PL/SQL (INSY 8311)  
**Instructor:** Eric Maniraguha  
**Group:** B  
**GitHub repository:** Not configured in this local checkout; add the public repository URL here before submission.
**PDB name:** `B_20252IMA073_KELLIA_NPC_DB` (admin schema `KELLIA_ADMIN`)  
**Project short name:** NPC

## Project overview
The National Parks Conservation and Permit System is an academic Oracle Database 21c and PL/SQL project that implements a centralized way to manage selected national-park operations: visitor permit applications, permit review and approval, payment records, daily visitor capacity, entry verification, conservation activities/incidents and audit history.

This is a student prototype. It is not an official Rwanda Development Board system and is not connected to government booking/payment services.

## Phase 0 â€” Research, proposal and initial presentation

- Research log: [`docs/research/research_log.md`](docs/research/research_log.md). It includes research papers, official statistics, an existing booking system, the dataset and Oracle technical sources. Check the source-review checklist and only present findings from sources you personally read.
- Proposal: [`docs/proposal/phase0_proposal.docx`](docs/proposal/phase0_proposal.docx).
- Phase 0 presentation: [`docs/proposal/National_Parks_Phase0_Presentation_Redesigned.pptx`](docs/proposal/National_Parks_Phase0_Presentation_Redesigned.pptx).
- Data provenance and quality counts: [`data/dataset_card.md`](data/dataset_card.md); normalized design: [`docs/design/normalization.md`](docs/design/normalization.md).

The source data combines 60 annual park-visit observations and 900 GBIF occurrence records. These are genuine public observations, not permit transactions. No anonymous survey has been collected or represented as real data.

## Problem statement
National park operations involve visitor access, permit processing, payments, capacity management and conservation monitoring. When related records are held in separate workflows, staff may find it difficult to obtain a consistent view of an applicationâ€™s status, confirm payment, check capacity, verify entry and review conservation records. Rwanda already has official online permit-booking services; this project therefore does not claim that online permits do not exist. It explores an academic database prototype that integrates selected operational and conservation records and demonstrates database-enforced rules.

## Objectives
### Main objective
To design and implement an Oracle-based National Parks Conservation and Permit System that supports structured permit administration, visitor-capacity control and conservation record management.

### Specific objectives
1. Model the permit application, review, payment, approval and park-entry processes.
2. Design normalized relational tables and relationships for parks, activities, permits, visitors, payments, capacity and conservation records.
3. Implement PL/SQL procedures, functions, cursors, packages, triggers and exception handling for the selected business rules.
4. Record important database actions in an audit log.
5. Build a Power BI analytics dashboard connected to the Oracle database to display operational information.

## Data source
Primary official source: National Institute of Statistics of Rwanda, *Rwanda Statistical Yearbook 2025*, Table 9.1 (Parks Visits from 2005â€“2024), with source data credited to Rwanda Development Board:
https://statistics.gov.rw/sites/default/files/documents/2025-12/RWANDA_STATISTICAL_YEARBOOK_2025.pdf

The unchanged source copy is `data/raw/Rwanda_National_Park_Visits_2005_2024.csv`. It contains 20 annual rows that normalize to 60 park-year facts; these are real aggregate statistics, not individual visitor or permit records.

The second source is a 900-record Rwanda-filtered extract from GBIF's public occurrence search API for the EOD - eBird Observation Dataset (dataset key `4fa7b334-ce0d-4e88-aaae-2e0c138d049e`). Its published dataset DOI is https://doi.org/10.15468/aomfnb and its licence is CC BY 4.0. The API result reported 346,170 matching records on 2026-12-02; the extract pages offsets 0, 300 and 600. This DOI identifies the dataset, not a newly minted download job. The empty header-only placeholder is excluded from submission files. No biodiversity, visitor, permit or survey records are fabricated.

## Phase I â€“ Business Process Modeling

- **Modeling tool:** diagrams.net (draw.io), BPMN-style swimlane diagram.
- **Business process:** *Visitor Permit Application, Approval and Park Entry.*
  A visitor registers, selects a park and date and submits a request. The
  system checks park capacity and conservation restrictions, an officer reviews
  exceptional requests and approves or rejects, the payment gateway processes
  the fee, the notification service records the payment and issues the e-permit,
  and a park ranger verifies the permit at the gate and records the entry.
- **Actors (swimlanes):** Visitor, National Park Management System, Park
  Manager / Conservation Officer, Finance / Payment Gateway, Notification
  Service, Park Ranger.
- **Published diagram link (diagrams.net viewer):**
  https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&viewer-ui=classic&highlight=0000ff&edit=_blank&layers=1&nav=1&dark=auto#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
- **Diagram (PDF export):** [`docs/business_process/business_process_diagram.pdf`](docs/business_process/business_process_diagram.pdf)
- **Supporting explanation:** [`docs/business_process/business_process_explanation.pdf`](docs/business_process/business_process_explanation.pdf)
  (definition, actors, gateways, create/retrieve/update/delete matrix and the
  one-page process explanation).

## Database design (Phase II)
![ERD](docs/design/erd.png)

ERD source: `docs/design/erd.drawio`. See also the [logical data dictionary](docs/design/data_dictionary_logical.md) (Phase II, no Oracle types), the [physical data dictionary](docs/design/data_dictionary.md) (Phase IV), [normalization (UNF â†’ 3NF)](docs/design/normalization.md) and the [dataset card](data/dataset_card.md) (source link, licence, size, quality checks).

## Tables
- `DATA_SOURCE`, `PARK`, `VISITOR`, `PERMIT_TYPE`, `STAFF_USER`, `LOCATION`, and `TAXON` â€” normalized reference entities.
- `ANNUAL_PARK_VISIT` and `OCCURRENCE` â€” sourced public-data facts.
- `PARK_CAPACITY`, `PERMIT_APPLICATION`, `PERMIT`, `PAYMENT`, `PARK_ENTRY`, `CONSERVATION_INCIDENT`, `CONSERVATION_OBSERVATION`, and `AUDIT_LOG` â€” operational prototype entities.
- `PARK_CAPACITY` resolves the park-to-permit-type many-to-many relationship. The final physical design, column constraints, and deletion rules are documented in `docs/design/data_dictionary.md` and `docs/design/erd.png`.

No genuine permit, payment or entry records exist. Any operational rows used for a dashboard demonstration are clearly labelled demo data.

## PL/SQL scope
- **Phase V procedures:** submit and review permit applications, record payment outcomes and verify park entry.
- **Phase V functions:** calculate remaining capacity, retrieve permit fees, validate application eligibility and look up payment status.
- **Phase V package and cursor:** calculate annual visit totals and report capacity using an explicit cursor with bulk fetches.
- **Phase V analytics:** compare annual park visitation with ranking, previous-year, running-total and rolling-average window functions.
- **Beyond Phase V:** the weekday/holiday triggers and audit log are Phase VI; conservation-incident workflows are future work.

## Triggers, audit log and security (Phase VI summary)
- **Weekday/holiday rule:** statement- and compound-level triggers on the seven operational tables deny INSERT, UPDATE and DELETE on weekdays and on dates stored in `HOLIDAYS`, with a clear error message.
- **Audit log:** every attempt, allowed or denied, is written to `NPC_PHASE6_AUDIT_LOG` (user, time, policy date, table, operation, result, reason), so a denied attempt is still recorded.
- **Access control:** `NPC_EMPLOYEE_ROLE` limits staff DML to operational tables; `NPC_READ_ONLY_ROLE` is used for selected audit/test reads; `NPC_POWERBI_ROLE` can read curated reporting views and the audit log without visitor-table access or DML. The read-only privilege test is in `tests/22_phase6_privilege_test.sql`.
- **SQL injection:** procedures take typed parameters and use bind variables; injection cases are in the Phase VI tests and report.
- Details: `docs/phase6_report.md` / `docs/phase6_report.pdf`, results in `tests/` and `trace/`.

## Innovation
**Option:** Analytics dashboard.

**Tool:** Microsoft Power BI Desktop connected to the project Oracle PDB through the Oracle Database connector.

A sample layout preview (static NISR data only, not Oracle-connected Power BI evidence) is in [innovation/powerbi/sample-dashboard-preview.html](innovation/powerbi/sample-dashboard-preview.html). The dashboard plan uses Oracle reporting views for permit status, capacity, annual park visits and audit activity. Power BI is read-only; Oracle PL/SQL procedures and triggers remain responsible for business rules. The connection guide, recommended visuals and DAX measures are in [`innovation/powerbi/README.md`](innovation/powerbi/README.md). The Oracle-connected report is saved as [`innovation/powerbi/NPC_PowerBI_Dashboard.pbix`](innovation/powerbi/NPC_PowerBI_Dashboard.pbix), with genuine Power BI captures in [`innovation/powerbi/screenshots/`](innovation/powerbi/screenshots/). The report has Overview, Audit Monitor and Visitation pages using six read-only Oracle reporting objects. Reopen and refresh it in Power BI Desktop, then demonstrate the live connection during the final presentation.

## Phase VII â€” Documentation, innovation and final presentation

- Final presentation: [`docs/presentation/B_20252IMA073_Kellia_NPC_presentation.pptx`](docs/presentation/B_20252IMA073_Kellia_NPC_presentation.pptx) (12 slides, including the research gap, real data examples and APA references).
- Power BI connection and dashboard guide: [`innovation/powerbi/README.md`](innovation/powerbi/README.md).
- Supporting project documentation: research log, proposal, process model and explanation, dataset card, normalization, ERD, data dictionary, Phase VI report, and installation/test evidence are linked in the sections below and in their respective folders.

Before submission, open the presentation to confirm it has 10â€“12 slides and includes the title/ID/course/instructor/repository, problem and motivation, objectives, research gaps, dataset sample, solution and innovation, related tables, where each PL/SQL feature is used, expected results and limitations, and APA references. Reopen and refresh the saved Power BI report connected to the project PDB, and demonstrate it live; screenshots document the report but do not replace the live demonstration. Keep the editable diagrams.net process model and published diagram link in the Phase I section above.

## How to run (in order)
Run everything in the PDB `B_20252IMA073_KELLIA_NPC_DB`, and start SQL*Plus in the repository root: the installers and test scripts use paths relative to it (test results are spooled into `tests/`). Use `<your_password>` wherever a password is requested; never save passwords in scripts.
1. **Phase III setup (as SYSDBA):** `database/setup/01_create_pdb.sql` â†’ `02_create_user.sql` â†’ `03_tablespaces.sql` â†’ `04_archive_log.sql` â†’ `05_verify.sql`. Check the datafile paths first.
2. **Phase IV build (as `KELLIA_ADMIN`):** `database/install_all.sql` (tables, constraints, views, staging, package, triggers). Load the CSVs with SQL*Loader (`database/dml/05a_nisr_load.ctl`, `05b_gbif_load.ctl`), then run `database/dml/06_clean.sql`, `07_load_tables.sql`, `database/ddl/03_indexes.sql`, and the tests `database/tests/08_constraint_tests.sql`, `09_cascade_tests.sql`, `10_validation.sql`, `queries/phase4_test_queries.sql`.
3. **Phase V:** `plsql/install_phase5.sql`, then `tests/12_phase5_compile_check.sql`, `tests/11_phase5_test_all.sql` and `tests/13_phase5_forall_test.sql`.
4. **Phase VI:** `plsql/install_phase6.sql`, `queries/phase6_load_january_2027_holidays.sql`, then `tests/20_phase6_compile_check.sql`, `21_phase6_policy_tests.sql`, `23_create_phase6_readonly_test_user.sql`, `22_phase6_privilege_test.sql`; audit queries in `queries/phase6_audit_queries.sql`; trace scripts in `trace/`.
5. **Phase VII innovation:** the report is saved at [`innovation/powerbi/NPC_PowerBI_Dashboard.pbix`](innovation/powerbi/NPC_PowerBI_Dashboard.pbix). For a fresh database setup, follow [`innovation/powerbi/README.md`](innovation/powerbi/README.md) and run the Power BI reader setup scripts in order. In Power BI Desktop, reopen and refresh the report, then demonstrate the Oracle connection live.

## Data pipeline, challenges and future work
![Data pipeline](docs/pipeline/data_pipeline.png)

The diagram (`docs/pipeline/data_pipeline.png`, source `data_pipeline.html`) shows the eight stages from the raw NISR and GBIF data to a Power BI dashboard connected to the Oracle PDB.

**Challenges and how they were solved**
- *The GBIF file was only a header placeholder.* I retrieved 900 real Rwanda records from the public GBIF search API, recorded the query and access date, and excluded the empty placeholder from the submission data.
- *Raw data quality.* Counted issues (15 missing species, 63 genus mismatches, an empty uncertainty column) are listed in the dataset card; all columns were loaded as text into staging and cleaned in SQL so nothing was lost silently.
- *Mixed old and new layouts.* Superseded prototype schema, seed, test and interface folders have been removed. The numbered phase scripts and the paths explicitly referenced by `database/install_all.sql` are the supported build.
- *Weekday policy affects DML.* Phase VI tests use a controlled test date; demo operational rows must be prepared through approved procedures on an allowed date, without disabling triggers.
- *Power BI connection setup.* The dashboard must connect to the Oracle PDB through Microsoft's Oracle Database connector and use read-only access; connection and driver prerequisites are documented in `innovation/powerbi/README.md`.

**Future work**
- Add more Power BI pages and measures after demonstrating the live Oracle connection.
- Conservation incident and park-entry workflows, and email alerts for pending applications with `DBMS_SCHEDULER`.
- Charts on the dashboard and a capacity forecast from the annual visit data.
- Load real permit and payment records once authorized, and publish a secured Power BI report if access is approved.

## Oracle PDB setup
The phase setup scripts are in `database/setup/` and are intended to be run in
order. They target the PDB `b_20252ima073_kellia_npc_db` and configure its
EM Express HTTPS port `5573`. Before running `01_create_pdb.sql` or
`03_tablespaces.sql`, verify that the Oracle datafile paths in the scripts
match the local installation. The setup scripts ask for the admin password at a hidden prompt
(use `<your_password>`); no password is stored in the repository. The Phase III verification
captures are in `screenshots/` (see `screenshots/README.md`).
The admin setup also grants `EM_EXPRESS_ALL`, required for EM Express access.

## Phase IV database build and evidence

The Phase IV deliverables are in `database/ddl/`, `database/dml/`,
`database/tests/`, `docs/design/`, and `queries/`. The physical ERD source is
`docs/design/erd.drawio`; the exported diagram is `docs/design/erd.png`.

Start SQL*Plus from the repository root, connect to the project PDB as
`KELLIA_ADMIN`, and run `@database/install_all.sql` once. It creates the Phase IV
tables, named constraints, compatible PL/SQL package and triggers, views, and
text-only staging tables. Do not mix it with the retired prototype
any older or alternate schema script. Import the NISR CSV and GBIF API extract
into their corresponding raw staging tables with every staging column set to
text. Use SQL Developer Import Data or the SQL*Loader controls
`database/dml/05a_nisr_load.ctl` and `database/dml/05b_gbif_load.ctl`; run
SQL*Loader from the project root and supply the password locally, not in a
saved script. Then run `06_clean.sql`,
`07_load_tables.sql`, `03_indexes.sql`, `08_constraint_tests.sql`,
`09_cascade_tests.sql`, `10_validation.sql`, and
`queries/phase4_test_queries.sql` in the documented order. To compare the full
scan and indexed access plans on an already-built PDB, run
`@database/tests/11_index_plan_evidence.sql`; it uses optimizer hints without
changing the index.

**Execution status (2026-12-03):** the schema, constraints, views, staging,
cleaning, load, indexes, tests and validation have been run in
`B_20252IMA073_KELLIA_NPC_DB`. Results: 60 NISR park/year rows and 900 GBIF
occurrences loaded; all constraints are ENABLED/VALIDATED; all FKs have a
leading index in `NPC_IDX`; there are no core-table orphans; delete-action
tests pass; and the taxon/date plan changed from a full scan to an index range
scan. Genuine SQL*Plus text transcripts are saved in `screenshots/`.
Do not rerun `database/install_all.sql` or `database/ddl/03_indexes.sql` on
this already-built PDB; the setup and index creation scripts are one-time.

**Revised Phase IV clean build (2026-12-11):** the repository installer,
SQL*Loader controls, cleaning and load scripts, index creation, and Phase IV
tests passed in a new Oracle 21c test PDB (`NPC_P4_TEST_B8756235`). SQL*Loader
loaded 20 NISR source rows and 900 GBIF rows with no rejected data. Validation
confirmed 60 NISR park-year rows, all 900 expected GBIF taxon links, enabled
and validated constraints, indexed foreign keys, required views, and no
core-table orphans. The three delete-rule tests passed, and the plan comparison
showed both a full scan and a range scan on `IDX_OCCURRENCE_TAXON_DATE`.
The revised schema keeps unused GBIF classification fields in the raw CSV and
staging only; see [normalization](docs/design/normalization.md).
See the [clean-build results](database/tests/phase4_clean_build_results.txt).
The live project PDB was not changed and still has the original `TAXON`
columns. The [older screenshots](screenshots/README.md) cover that original
build. The GBIF query, access date and dataset DOI are in `data/dataset_card.md`.

## Phase V PL/SQL development

Phase V deliverables are in `plsql/` and `tests/`, based on the Phase IV
production tables. Read `plsql/README.md` for the design answers, object run
order, expected behaviors and test coverage. The Phase V compile and test
scripts were run in the project PDB on 2026-12-11 (compile check 0 errors; 56
behaviour cases and 10 FORALL cases, 0 failures); the outputs are in
`tests/phase5_*_results.txt`.

## Phase VI auditing, policy triggers and security

Phase VI source files are in `plsql/triggers/`, with installation order in
`plsql/install_phase6.sql`. The policy blocks DML on the seven operational
tables on weekdays and stored public holidays; the owner must load verified
holiday dates into `HOLIDAYS`. `NPC_EMPLOYEE_ROLE`, `NPC_READ_ONLY_ROLE` and
`NPC_POWERBI_ROLE` define the intended least-privilege assignments. See
`docs/phase6_report.md` and `trace/README.md` for the report and SQL Trace /
TKPROF workflow.

Phase VI has been executed in the project PDB. The live evidence includes a
passing compile check, 18 passing policy cases, a separately authenticated
read-only-user test, three January 2027 holiday rows, and both TKPROF outputs.
The Phase VI report is exported to PDF, and every required screenshot is saved
in `screenshots/` (listed in `docs/phase6_report.md`). They are real SQL*Plus
captures of live runs showing the PDB name. The live text results cover compile,
policy, privilege, SQL injection, trace, and holiday-query execution; the
policy and Phase V tests were re-run on 2026-12-11 with 0 failures. The January
2027 holiday rows are corroborated by two public calendars; the official 2027
announcement is not yet published, so they remain candidate dates.

## Phase readiness audit

See [docs/phase_readiness_checklist.md](docs/phase_readiness_checklist.md) for a Phase 0–VII file audit and the remaining external/user-run submission steps.

## Repository areas
```text
data/raw/              Source CSVs and the documented GBIF API extract
database/setup/        Phase III PDB/tablespace/EM setup scripts
database/ddl/          Phase IV tables, constraints, indexes and views
database/dml/          Phase IV staging, SQL*Loader controls, cleaning and loading
database/tests/        Constraint, referential action and validation tests
docs/design/           ERD source/image, dictionary and normalization design
queries/               Phase IV join, grouping, subquery and view tests
screenshots/            Genuine Phase III captures and Phase IV SQL*Plus transcripts
plsql/                   Phase V procedures, functions, package and analytics
tests/                   Phase V behavioral, rollback and compile tests
plsql/triggers/          Phase VI holiday policy, audit and DML guard triggers
trace/                   Phase VI SQL Trace/TKPROF scripts and outputs
docs/phase6_report.md    Phase VI report source and exported PDF with live evidence
innovation/powerbi/      Phase VII Power BI Oracle connection guide, dashboard specification and DAX measures
docs/pipeline/           Phase VII data pipeline diagram (PNG and HTML source)
docs/presentation/       Phase VII final presentation (12 slides)
```

## References
- GBIF.org. (2026). *EOD â€“ eBird Observation Dataset* [Data set]. https://doi.org/10.15468/aomfnb
- National Institute of Statistics of Rwanda. (2025). *Rwanda Statistical Yearbook 2025*. https://statistics.gov.rw/sites/default/files/documents/2025-12/RWANDA_STATISTICAL_YEARBOOK_2025.pdf
- Oracle. (2024). *Oracle Database PL/SQL Language Reference, 21c*. https://docs.oracle.com/en/database/oracle/oracle-database/21/lnpls/
- Microsoft. (n.d.). *Power Query Oracle database connector*. https://learn.microsoft.com/en-us/power-query/connectors/oracle-database
- Oracle. (2026). *Oracle REST Data Services documentation*. https://docs.oracle.com/en/database/oracle/oracle-rest-data-services/
- PÃ¡skovÃ¡, M., Wall, G., Zejda, D., & Zelenka, J. (2021). Tourism carrying capacity reconceptualization: Modelling and management of destinations. *Journal of Destination Marketing & Management, 21*, 100638.
- Rwanda Development Board. (n.d.). *Visit Rwanda bookings: Online permits/bookings*. https://visitrwandabookings.rdb.rw/
- Schwartz, Z., Stewart, W., & Backlund, E. A. (2012). Visitation at capacity-constrained tourism destinations: Exploring revenue management at a national park. *Tourism Management, 33*(3), 500â€“508.
- Å tekerovÃ¡, K., Zelenka, J., & KoÅ™Ã­nek, M. (2022). Agent-based modelling in visitor management of protected areas. *Sustainability, 14*(19), 12490.
