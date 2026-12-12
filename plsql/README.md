# Phase V — PL/SQL Design and Test Plan

**Student:** ISHIMWE HAKORIMANA Kellia  
**Student ID:** 20252IMA073  
**Group:** B  
**Project:** National Parks Conservation and Permit System (NPC)

This design is based on the Phase IV tables in `database/ddl/01_create_tables.sql`.
Operational rows are test fixtures only; the public NISR and GBIF datasets are
not altered by Phase V tests.

## Design questions

### 1. Business problems and why the logic belongs in the database

| Object | Project problem solved | Why the logic belongs in PL/SQL |
|---|---|---|
| `prc_submit_application` | Creates or reuses a visitor and submits a pending application after checking date, group-size and configured capacity rules. | One transaction keeps visitor/application writes consistent for any client. |
| `prc_review_application` | Reviews a pending application; approval creates its permit and pending payment, while rejection records the decision. | A row lock and one transaction prevent duplicate reviews and partial approvals. |
| `prc_record_payment` | Changes a pending payment to paid or failed and normalizes its reference. | Status and reference rules are enforced centrally, not separately by each UI. |
| `prc_verify_entry` | Checks permit validity and paid status, records park entry and marks the permit used. | The verification and state change must be atomic at the point of entry. |
| `fn_remaining_capacity` | Calculates configured visitors less approved applications for one park/type/date. | Reuses the same capacity calculation in application and review workflows. |
| `fn_permit_fee` | Looks up the active permit-type fee. | The fee is authoritative in `PERMIT_TYPE`, not duplicated in an application. |
| `fn_application_eligible` | Validates application inputs and reports whether configured capacity can fit the group. | Centralizes the rules used by both submission and review. |
| `fn_payment_status` | Looks up the latest payment status for a permit code. | Keeps permit verification consistent with recorded payment state. |
| `npc_analytics_pkg.annual_visit_total` | Calculates a park's total visits over an inclusive year range. | Avoids duplicating aggregate logic in clients and reports. |
| `npc_analytics_pkg.report_capacity` | Prints remaining capacity for configured park/type/date slots in batches. | Keeps the report close to the data and demonstrates explicit bulk cursor processing. |
| `npc_analytics_pkg.open_capacity_window` | Creates the missing daily capacity rows for every active park and permit type (`BULK COLLECT` from a cursor, then `FORALL INSERT`). Parameters: IN start date, days, visitor limit; OUT rows added. | One set-based call replaces thousands of row-by-row inserts; it rolls back to its own savepoint on failure and leaves `COMMIT` to the caller. |

### 2. Resilience to column type or size changes

Procedure and function parameters and local variables use table-column
`%TYPE` anchors wherever they represent stored values. The package cursor
record fields are also anchored to their source columns. Widening a source
column therefore propagates to the PL/SQL declaration on recompilation. Numeric
calculations use `NUMBER`; output formatting is kept at the reporting boundary.
The compile-check script checks `USER_OBJECTS` and `USER_ERRORS` after install.

### 3. Values that may change

Capacity and fees are read from `PARK_CAPACITY.MAX_VISITORS` and
`PERMIT_TYPE.FEE_AMOUNT`; neither is duplicated as a business value in code.
Application dates use Oracle's current date at run time. Status literals match
the Phase IV check constraints and must be changed alongside those constraints
if the lifecycle changes. The group-size limit of 50 mirrors
`CK_PERMIT_APPLICATION_GROUP_SIZE`; change the database rule and PL/SQL
validation together. Generated keys are identity values. The permit-code prefix
is a named local constant, not repeated through the implementation.

### 4. Oracle errors and user-facing messages

Each public subprogram validates its arguments and raises a specific
`RAISE_APPLICATION_ERROR` code for a missing object, invalid state, or
business-rule rejection. Expected Oracle errors such as `NO_DATA_FOUND`,
`TOO_MANY_ROWS`, `DUP_VAL_ON_INDEX`, and a missing foreign-key parent are
translated to actionable messages where appropriate. Transactional procedures
roll back to their own savepoint and re-raise unexpected errors; they do not
hide failures or return success-shaped defaults.

| Object | Business errors (message is raised with the named code) |
|---|---|
| `fn_remaining_capacity` | `-20501` invalid input; `-20502` capacity is not configured. |
| `fn_permit_fee` | `-20511` invalid permit type; `-20512` type missing or inactive. |
| `fn_application_eligible` | `-20521` invalid date/group size; `-20522` park or permit type unavailable. |
| `fn_payment_status` | `-20531` invalid permit code; `-20532` permit/payment missing or permit code ambiguous. |
| `prc_submit_application` | `-20541` invalid visitor/application input; `-20542` insufficient capacity; `-20502` missing capacity slot; `-20522` unavailable park/type. |
| `prc_review_application` | `-20551` invalid decision/reviewer; `-20552` application missing; `-20553` not pending; `-20554` capacity unavailable; `-20555` duplicate permit/payment data; `-20502` missing capacity slot; `-20512` unavailable permit type; `-20521` application date/group invalid; `-20522` unavailable park/type. |
| `prc_record_payment` | `-20561` invalid transition/reference/status; `-20562` payment missing or ambiguous; `-20563` duplicate payment reference. |
| `prc_verify_entry` | `-20571` invalid input; `-20572` permit missing or code ambiguous; `-20573` inactive or wrong-day permit; `-20574` unpaid; `-20575` entry already recorded. |
| `npc_analytics_pkg.annual_visit_total` | `-20581` invalid year range or park. |
| `npc_analytics_pkg.report_capacity` | `-20582` invalid date; `-20583` no capacity slots configured for that date. |
| `npc_analytics_pkg.open_capacity_window` | `-20584` missing date, days outside 1-366 or limit below 1; `-20585` any other failure (all rows rolled back). |

### 5. Transaction boundaries

The calling application owns `COMMIT` and final `ROLLBACK`, so it can compose
these operations with other work. Each multi-statement procedure sets a
savepoint and rolls back only its own changes if it fails:

- submission keeps visitor creation and application creation together;
- approval keeps application status, permit and initial payment together;
- entry verification keeps the entry row and permit status together;
- payment recording updates its status and reference together.

No business procedure commits. Tests run inside a transaction and roll back
their fixtures. A deliberate approval failure after the application update
checks that the row remains pending and no extra permit/payment is left behind.

### 6. Window-function business questions

`analytics/01_annual_visit_window_analytics.sql` answers four questions:

1. `LAG`: how did each park's visits change from its previous reported year?
2. `RANK`: which parks ranked highest in visits in each year?
3. Running `SUM`: how many visits had accumulated at each reported year?
4. Three-row `AVG`: what was each park's rolling three-year visit average?

These results can guide capacity planning and comparisons; they are descriptive
aggregates, not individual visitor counts or forecasts.

### 7. Proving compilation

Run `tests/12_phase5_compile_check.sql` after the numbered install sequence. It
checks the expected procedure, function, package specification and package body
in `USER_OBJECTS`, reports any associated `USER_ERRORS`, and fails if an object
is missing or invalid. The test log should be captured from the project's PDB.

### 8. Naming convention

- Standalone procedures: `prc_<verb>_<noun>`.
- Standalone functions: `fn_<calculation_or_lookup>`.
- Packages: `npc_<domain>_pkg`; public APIs in the specification, private
  helpers only in the body.
- Cursor: `c_<subject>`; cursor collections/records: `t_<subject>`.
- Parameters: `p_<name>`; local variables: `v_<name>`; constants: `c_<name>`;
  named exceptions: `e_<condition>`.

Prefixes distinguish inputs, outputs, local state and public operations during
review and reduce accidental name collisions.

## Test questions and evidence

`tests/11_phase5_test_all.sql` covers the standalone routines and the package's
annual total and capacity report. `tests/13_phase5_forall_test.sql` covers the
package's bulk capacity insert. Both scripts print expected and actual outcomes,
roll back their fixtures, and fail if an assertion fails. Coverage includes:

| Object | Normal case | Boundary case | Invalid case |
|---|---|---|---|
| `prc_submit_application` | Creates an application and returns its ID. | Accepts group size 50 when the full capacity is available. | Rejects group size 0 and insufficient capacity. |
| `prc_review_application` | Approves and creates permit/payment; rejects another pending application. | Reviews against a fully reserved capacity slot. | Rejects invalid decisions and repeated review. |
| `prc_record_payment` | Marks pending payment paid and normalizes the reference through `IN OUT`. | Rejects an already-final payment state. | Rejects unsupported status and duplicate reference. |
| `prc_verify_entry` | Records a paid, active, same-day permit and marks it used. | Checks exact valid date/status boundary. | Rejects missing, unpaid, wrong-day or already-used permits. |
| `fn_remaining_capacity` | Returns configured maximum less approved group sizes. | Returns zero when capacity is fully reserved. | Rejects null identifiers/date and missing configuration. |
| `fn_permit_fee` | Returns the stored active permit-type fee. | Accepts a zero fee if configured. | Rejects missing/inactive permit types. |
| `fn_application_eligible` | Returns `Y` when the slot can fit the group. | Handles group size 1 and 50 and a full slot. | Rejects past dates and sizes outside 1–50. |
| `fn_payment_status` | Returns the latest payment status. | Handles pending and paid states. | Rejects missing permit/payment. |
| `npc_analytics_pkg.annual_visit_total` | Matches the source aggregate for an existing park/range. | Includes both end years. | Rejects missing parks and reversed ranges. |
| `npc_analytics_pkg.report_capacity` | Reports configured slots through an explicit bulk cursor. | Reports zero remaining capacity. | Rejects null date and dates with no configured slots. |
| `npc_analytics_pkg.open_capacity_window` | Inserts missing capacity slots for a three-day range. | Accepts a one-day range; repeating the same call inserts zero rows. | Rejects a missing date, out-of-range day counts and invalid visitor limits. |

The private `remaining_after_reservations` helper is exercised through
`report_capacity`, not called directly. The saved report shows `max=50,
approved=2, remaining=48` for the normal case and `max=1, approved=1,
remaining=0` for the full-slot boundary. The invalid-date and no-slot tests
verify rejection at the public procedure; they do not call the private helper.

The rollback case creates a pending application with a pre-existing permit
fixture, then attempts approval. The expected unique-key failure occurs after
the status update; the test verifies the application is still pending and the
payment count did not change. All fixture rows are rolled back when the test
finishes. SQL*Plus spools the actual compile, behavioral and analytics outputs
to `tests/phase5_*_results.txt`. Capture genuine screenshots in `screenshots/`
after running; do not mark a test passed unless its assertion output says
`PASS`.

## Install and run order

Connect as `KELLIA_ADMIN` to `B_20252IMA073_KELLIA_NPC_DB`. Phase IV must already
be installed and loaded. From the project root, run:

1. `@plsql/install_phase5.sql`
2. `@tests/12_phase5_compile_check.sql`
3. `@tests/11_phase5_test_all.sql`
4. `@plsql/analytics/01_annual_visit_window_analytics.sql`
5. `@tests/13_phase5_forall_test.sql` (bulk `FORALL` procedure; rolls back its own rows; results in `tests/phase5_forall_results.txt`)

The tests do not commit fixture data. Commit only from the calling session when
you intentionally perform live operational work. Do not rerun
`database/install_all.sql` for Phase V.

On the current Windows workstation, `plsql/install_phase5.sql` uses Windows
short paths for nested scripts, and the three SQL*Plus result logs spool to the
project's `tests/` directory. If this workspace is moved or its folder names
change, update those local paths before running the installer and result
scripts. The Phase VI installer uses the same absolute short-path approach for
its nested trigger scripts; stop if SQL*Plus reports `SP2-0310` and do not run
behavior tests unless the compile check passes.

After installing Phase VI, the Phase V behavioral test detects the Phase VI
policy package and uses its owner-only test clock to select a non-holiday
weekend. It clears that session override and rolls back its fixtures at the
end. This keeps the Phase V behavioral suite usable without weakening the
weekday policy for employee sessions.
