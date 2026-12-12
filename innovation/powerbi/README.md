# Power BI dashboard guide

## Status

The Phase VII Power BI report is connected to the local Oracle PDB and saved as `NPC_PowerBI_Dashboard.pbix`. It imports six read-only reporting objects and has three pages: **Overview** (application counts by park and status), **Audit Monitor** (allowed versus denied audit events), and **Visitation** (annual visits by park). Genuine screenshots captured from Power BI Desktop are in `screenshots/`.

The report is read-only. Business rules remain in PL/SQL; Power BI does not insert, update or delete project data. Application/permit/payment rows are prototype/demo data. Annual visitation and occurrence data are sourced datasets, with provenance and limitations in `data/dataset_card.md`.

## Live Oracle model

Power BI Desktop is installed on the project workstation. The saved Import-mode model connects to:

    localhost:1521/b_20252ima073_kellia_npc_db

Loaded objects owned by `KELLIA_ADMIN`:

- `VW_DASHBOARD_SUMMARY`
- `VW_POWERBI_APPLICATION_SUMMARY`
- `VW_CAPACITY_USAGE`
- `VW_ANNUAL_VISIT_SUMMARY`
- `VW_OCCURRENCE_CATALOG`
- `NPC_PHASE6_AUDIT_LOG`

The Oracle role `NPC_POWERBI_ROLE` initially grants `SELECT` on these six objects only; the reader has no DML grants. To browse the base-table rows in Power BI, first run `database/setup/10_powerbi_grant_table_access.sql` as `KELLIA_ADMIN` in the project PDB. It grants read-only access to project tables, including staging and audit tables. Visitor contact details and staff names/usernames are withheld; the visitor and staff tables expose only non-contact columns to the Power BI role.

The user account is derived from the Windows login with the `OPS$` prefix. Power BI’s Windows authentication failed on this workstation, so the account was changed to Oracle Database password authentication for the report. Its password is not in this repository; Power BI Desktop keeps the entered credentials in its local credential store. To reproduce on a fresh PDB, run scripts 06–09 in order. Script 09 prompts for a 24–30 character uppercase letters-and-digits password with hidden input. Do not commit or share that password.

Database scripts:

- `database/setup/06_powerbi_reporting_objects.sql` — aggregate reporting view and read-only role.
- `database/setup/07_powerbi_readonly_user.sql` — maps the current Windows login to the reader account and grants the role.
- `database/setup/08_verify_powerbi_user.sql` — verifies the account, role, SELECT grants and absence of DML grants.
- `database/setup/09_powerbi_database_auth.sql` — sets a hidden, local Oracle password for Power BI Database authentication.
- `database/setup/10_powerbi_grant_table_access.sql` — optional read-only grants for browsing project table rows in Power BI.

In Power BI Desktop, use **Get data → Oracle database**, server/service `localhost:1521/b_20252ima073_kellia_npc_db`, **Import** mode and **Database** authentication. The report file itself does not contain the password. Refresh it in Desktop before the defense to demonstrate the local Oracle connection. Power BI Service refresh against this local PDB would require an on-premises data gateway; publishing is not needed for the local demonstration.

## Pages and interpretation

1. **Overview:** application count by park and application status. The current operational records are demo data, not official permit statistics.
2. **Audit Monitor:** 247 logged attempts at capture time, split into 84 allowed and 163 denied. This log covers trigger-guarded DML in the project and is not a replacement for Oracle auditing of failed privilege checks.
3. **Visitation:** annual visitor totals by park from `VW_ANNUAL_VISIT_SUMMARY`. Use the dataset card for source and coverage caveats.

The `measures.dax` file contains starter measures for extending the report with capacity, visitation and audit KPIs. Add measures in the model only when they are used and explained in the report.

## Files and evidence

- `NPC_PowerBI_Dashboard.pbix` — actual Power BI Desktop report.
- `screenshots/00_oracle_navigator.png` — Navigator showing the project PDB/service and schema.
- `screenshots/01_overview.png`, `02_audit_monitor.png`, `03_visitation.png` — genuine Desktop captures of report pages.
- `sample-dashboard-preview.html` — optional static NISR illustration only; it is not connected and is not evidence of the Power BI report.

A live refresh and presentation/defense demonstration still need to be performed by the student in class.

## Official connector reference

- [Power BI Desktop Oracle connection guide](https://learn.microsoft.com/en-us/power-bi/connect-data/desktop-connect-oracle-database)
- [Power Query Oracle database connector](https://learn.microsoft.com/en-us/power-query/connectors/oracle-database)


## Add project tables to the Power BI model

After script 10 has been run as `KELLIA_ADMIN`, open the report in Power BI Desktop and choose **Home → Get data → Oracle database**. Enter `localhost:1521/b_20252ima073_kellia_npc_db`, choose **Import**, and sign in with the existing Power BI reader account. In Navigator, expand `KELLIA_ADMIN`, select the tables you want (use **Select multiple items**), then choose **Load**. Existing report pages stay in the model; the newly loaded tables appear in the Data pane. Use Data view to browse their rows. Refresh the report after future database changes.

The Power BI reader is still read-only. Visitor email/phone and staff name/username columns are intentionally not granted.