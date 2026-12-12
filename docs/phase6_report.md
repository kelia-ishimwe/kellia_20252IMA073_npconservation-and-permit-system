# Phase VI — Advanced Programming and Auditing

**Student:** ISHIMWE HAKORIMANA Kellia  
**Student ID:** 20252IMA073  
**Group:** B  
**Project:** National Parks Conservation and Permit System (NPC)  
**PDB:** `B_20252IMA073_KELLIA_NPC_DB`

## Implementation summary

Phase VI adds a `HOLIDAYS` calendar and `NPC_PHASE6_AUDIT_LOG`, a restricted-day
function, statement-level guards for operational tables, a compound trigger
for multi-row permit-application DML, employee/read-only roles, and repeatable
SQL tests. Run `../plsql/install_phase6.sql` once as `KELLIA_ADMIN` after Phase V.
The implementation protects `VISITOR`, `PERMIT_APPLICATION`, `PERMIT`,
`PAYMENT`, `PARK_ENTRY`, `CONSERVATION_INCIDENT`, and
`CONSERVATION_OBSERVATION`; reference-data, source-data, the holiday calendar,
and audit tables remain owner-managed.

The policy permits writes only on weekends that are not public holidays. The
function returns restricted for Monday–Friday or when the date matches
`HOLIDAYS.HOLIDAY_DATE`. Because the weekday rule already denies weekday
holidays, the public-holiday check is independently observable on weekends.
Production uses the Oracle server's `SYSDATE`, truncated to its calendar date.

## 1. Holidays and the upcoming month

`../queries/phase6_upcoming_holidays.sql` selects the next calendar month using
a half-open interval: from the first day of `ADD_MONTHS(SYSDATE, 1)` inclusive
to the first day of the following month exclusive. `ADD_MONTHS` and `TRUNC`
handle month-end and December-to-January rollover without special cases.
The January 2027 candidate dates (January 1, 2, and observed January 4) are in
`../queries/phase6_load_january_2027_holidays.sql`.
[Timeanddate's Rwanda 2027 calendar](https://www.timeanddate.com/holidays/rwanda/2027)
lists New Year's Day, Day After New Year's Day, and the observed day as January
4. [Office Holidays' Rwanda 2027 calendar](https://www.officeholidays.com/countries/rwanda/2027)
lists January 1 and 2 and identifies the latter as holiday-by-Presidential-Order.
These are independent secondary sources, not an official Rwanda gazette or
government notice. The owner loaded the three dates for the capstone and the
source text is recorded in `HOLIDAYS.SOURCE_REFERENCE`. Before production use,
the January 2027 holiday observations must be reconfirmed against the official
Rwanda notice or gazette. The function compares the policy date to an exact
stored holiday date.

![Upcoming-month holiday query: PDB and January 2027 rows](../screenshots/phase6_upcoming_holidays_01.png)

![Upcoming-month holiday rows with source references](../screenshots/phase6_upcoming_holidays_02.png)

## 2. Simple and compound triggers

![Compile check: 12 of 12 objects VALID, zero errors](../screenshots/phase6_compile_check.png)

Simple statement triggers apply the policy to visitor, permit, payment, entry,
incident, and observation tables. `TRG_P6_APPLICATION_GUARD` is compound: it
checks and logs once before the statement, counts affected rows across the
row section, and finalizes that audit record after the statement. This avoids
one policy lookup and one audit event for every row in a bulk application
statement. A simple row trigger alone would not share statement state cleanly
across before-statement, per-row, and after-statement work.

## 3. Auditing denied changes

`NPC_PHASE6_POLICY_PKG.WRITE_ATTEMPT` writes the user, timestamp, policy date,
table, operation, result, reason, and request identifier in an autonomous
transaction and commits before the guard raises `ORA-20601`. The protected
statement therefore rolls back without rolling back its denied audit row.
The compound trigger records affected-row count in a second autonomous update.
`ALLOWED` records the date-policy decision; it does not promise that later
constraints or caller rollback will commit the business row.

![Audit log: every allowed and denied attempt with the user name](../screenshots/phase6_audit_log.png)

## 4. SQL Trace and TKPROF performance comparison

Run `../trace/01_trace_transaction_a_read.sql` and
`../trace/02_trace_transaction_b_dml.sql`, then use TKPROF as documented in
`../trace/README.md`. The traces ran in
`B_20252IMA073_KELLIA_NPC_DB`; TKPROF outputs are
`../trace/phase6_transaction_a_tkprof.txt` and
`../trace/phase6_transaction_b_tkprof.txt`.

| Trace | Parse count/time | Execute count/time | Fetch count/time | Reads/buffer gets | Interpretation |
|---|---|---|---|---|---|
| A — annual visitation SELECT | 1 / 0.01 s | 1 / 0.00 s | 5 / 0.00 s | 0 physical reads; 10 query, 1 current buffer gets; 60 rows | Low-cost read on this data volume. |
| B — visitor INSERT/UPDATE with trigger/audit work (recursive totals) | 6 / 0.00 s | 11 / 0.01 s | 4 / 0.00 s | 0 physical reads; 15 query, 46 current buffer gets; 8 rows | More calls and current-mode gets from writes and autonomous audit activity. |

Trace A's row is the main SELECT; Trace B's counts are TKPROF recursive
totals for the PL/SQL DML transaction, including trigger and autonomous audit
work, so the counts are not a strict like-for-like comparison. All displayed
times round to at most 0.01 seconds and neither trace incurred physical reads.
The visitor UPDATE used a full table scan (6 consistent gets), but this small
test dataset does not justify an index change. Reassess an index on
`VISITOR.CONTACT_EMAIL` only if production-scale measurements show the lookup
is a bottleneck.

![SQL Trace run for transaction A (read)](../screenshots/phase6_trace_transaction_a.png)

![SQL Trace run for transaction B (DML)](../screenshots/phase6_trace_transaction_b.png)

![TKPROF totals for both transactions](../screenshots/phase6_tkprof_comparison.png)

## 5. Access control

`NPC_EMPLOYEE_ROLE` receives `CREATE SESSION`, reference-data reads, and DML
only on the seven operational tables. The triggers enforce the date policy.
`NPC_READ_ONLY_ROLE` receives selected reads and no DML. Neither role receives
write access to `HOLIDAYS`, `NPC_PHASE6_AUDIT_LOG`, or the policy package.
The read-only role may inspect the Phase VI audit table. After creating or
selecting actual employee/auditor accounts, a DBA assigns the roles, for
example `GRANT NPC_EMPLOYEE_ROLE TO <employee_user>;` and
`GRANT NPC_READ_ONLY_ROLE TO <auditor_user>;`.
The schema owner is reserved for installation, calendar maintenance, and
administration. A DBA must grant the appropriate role to each named database
account; the installer does not create user accounts or passwords. Since this
project owner has `CREATE USER`, the disposable privilege-test account can be
created with `../tests/23_create_phase6_readonly_test_user.sql`. It prompts for
a hidden temporary password and grants only `NPC_READ_ONLY_ROLE`. After
capturing the privilege-test evidence, drop the disposable account if it is no
longer needed.

Oracle checks object privileges before firing a table trigger. Consequently,
a caller lacking `INSERT` privilege is blocked by Oracle with `ORA-01031`
without a corresponding row in the trigger-maintained audit table. The
privilege test demonstrates this authorization boundary; enabling and
reviewing Unified Auditing is an additional DBA-level option for recording
privilege failures centrally. The live test account `NPC_P6_READONLY_TEST`
had only `NPC_READ_ONLY_ROLE`; its insert failed with `ORA-01031` in
`B_20252IMA073_KELLIA_NPC_DB`. Output:
`../tests/phase6_privilege_results.txt`.

![Read-only user blocked with ORA-01031](../screenshots/phase6_privilege_denied.png)

## 6. SQL injection

The Phase VI production PL/SQL uses static SQL for calendar and audit data and
does not concatenate user input into dynamic SQL. The test script supplies an
injection-shaped string as a bind value to a parameterized query; it remains
literal data and does not change the predicate. Any future dynamic SQL must
bind values and allow-list identifiers, which cannot be bound as values.

![SQL injection payload remained a bound value; summary and rollback](../screenshots/phase6_sql_injection_test.png)

## 7. Testing date-dependent behavior

Changing the operating-system/database clock is unnecessary. The trusted
`NPC_PHASE6_CTX` context has an owner-only test-date setter in
`NPC_PHASE6_POLICY_PKG`; employee roles are not granted `EXECUTE` on that
package. `../tests/21_phase6_policy_tests.sql` simulates a weekday, a non-holiday
weekend, and a synthetic next-month weekend holiday, then exercises the
triggers and checks the durable audit rows. The synthetic holiday is rolled
back and is explicitly not represented as a real public holiday.

![Weekday INSERT denied](../screenshots/phase6_policy_tests.png)

![Weekday UPDATE and DELETE denied](../screenshots/phase6_policy_tests_02.png)

![Weekend INSERT allowed; holiday INSERT denied](../screenshots/phase6_policy_tests_03.png)

## 8. Feedback

- What worked well:
  The Phase VI trigger and audit flow worked as intended. All 12 expected
  objects compiled, and the policy suite passed 18 cases, recording 13 attempts
  in `NPC_PHASE6_AUDIT_LOG` (10 denied and 3 allowed), including application
  and payment operations.
- What was difficult:
  Configuring the Oracle database connections and troubleshooting SQL errors,
  especially while executing PL/SQL scripts, connecting to the correct PDB,
  and verifying trigger and audit behavior.
- What I would improve with more time:
  Develop a more user-friendly Oracle APEX interface with real-time permit
  tracking, automated notifications, and clearer conservation activity
  reports.

## Execution evidence

The scripts and screenshot names are listed in
`../screenshots/README.md`. The evidence below is based on live SQL*Plus,
TKPROF, access-control, and holiday-query results; source-code presence alone
is not presented as execution proof.

- Compile result: PASS in `B_20252IMA073_KELLIA_NPC_DB`; 12 expected objects
  VALID and zero compilation errors. Output: `../tests/phase6_compile_results.txt`.
- Policy tests: PASS; 18 test cases, zero failures, and rollback PASS. The
  audit check recorded 13 attempts (10 denied, 3 allowed), including the
  compound-trigger row count. Run ID:
  `P6-A180E60063A74C28A095A1081AEDB50C`. Output:
  `../tests/phase6_policy_results.txt`.
- Read-only privilege test: PASS as `NPC_P6_READONLY_TEST` with
  `NPC_READ_ONLY_ROLE` only; INSERT blocked with `ORA-01031`.
  Output: `../tests/phase6_privilege_results.txt`.
- SQL injection test: PASS in the policy suite; the injection-shaped string remained a bound
  value and matched zero rows.
- SQL Trace and TKPROF: PASS; both reports generated from the saved trace files.
- January 2027 holiday data: three rows loaded and returned by the upcoming-
  month query; source references recorded. Output:
  `../tests/phase6_upcoming_holidays_results.txt`. Official notice
  corroboration remains advisable before production use.
- SQL*Plus text evidence: compile, policy, privilege, and upcoming-holiday
  outputs are complete.
- Screenshots: see "Screenshot evidence" below for the single naming scheme,
  what is already saved, and what is still to be captured.

## Final Phase VI status

The implementation, live SQL*Plus text evidence, SQL Trace, TKPROF output and
this report are complete. The January 2027 holiday dates are corroborated by
secondary calendars only; `../screenshots/06_official_holiday_confirmation.pdf`
(MIFOTRA) confirms the legal holiday framework but is not a 2027 calendar, so
those rows stay provisional until an official notice is found.

## Screenshot evidence

All files are in `../screenshots/` and must show the PDB name
`B_20252IMA073_KELLIA_NPC_DB`. Only genuine SQL*Plus captures are used.

| Required test | File | Source script | Status |
|---|---|---|---|
| Compile check, 12 objects VALID | `phase6_compile_check.png` | `tests/20_phase6_compile_check.sql` | saved |
| Weekday INSERT denied | `phase6_policy_tests.png` | `tests/21_phase6_policy_tests.sql` | saved |
| Weekday UPDATE and DELETE denied | `phase6_policy_tests_02.png` | `tests/21_phase6_policy_tests.sql` | saved |
| Weekend INSERT allowed, holiday INSERT denied | `phase6_policy_tests_03.png` | `tests/21_phase6_policy_tests.sql` | saved |
| Audit log with user names | `phase6_audit_log.png` | `queries/phase6_audit_queries.sql` | saved |
| Read-only user blocked (ORA-01031) | `phase6_privilege_denied.png` | `tests/22_phase6_privilege_test.sql` | saved |
| SQL injection attempt fails | `phase6_sql_injection_test.png` | `tests/21_phase6_policy_tests.sql` | saved |
| Upcoming-month holidays | `phase6_upcoming_holidays_01.png`, `_02.png` | `queries/phase6_upcoming_holidays.sql` | saved |
| Trace transactions A and B | `phase6_trace_transaction_a.png`, `_b.png` | `trace/01_*.sql`, `trace/02_*.sql` | saved |
| TKPROF comparison | `phase6_tkprof_comparison.png` | `trace/phase6_transaction_*_tkprof.txt` | saved |
| Holiday source | `06_official_holiday_confirmation.pdf` | MIFOTRA legislation | saved |

Text outputs of every passing run are in `../tests/phase6_*_results.txt` and
`../trace/`. The saved captures are real window captures of live runs. The
policy-test and TKPROF captures show key lines extracted from the same live
output or TKPROF files, not edited text. All rows in the table are saved.
