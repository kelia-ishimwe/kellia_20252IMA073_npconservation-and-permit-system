-- National Parks Conservation and Permit System - Phase IV schema installer
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run once in B_20252IMA073_KELLIA_NPC_DB as KELLIA_ADMIN after Phase III setup.
-- This replaces the earlier prototype installer; do not run both schema versions.
SET DEFINE OFF
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE

-- Start SQL*Plus in the repository root and run @database/install_all.sql.
@database/ddl/01_create_tables.sql
@database/ddl/02_constraints.sql
@database/02_plsql/02_package_spec.sql
@database/02_plsql/03_package_body.sql
@database/03_triggers/04_audit_triggers.sql
@database/ddl/04_views.sql
@database/05_reports/07_views.sql
@database/dml/05_staging_load.sql

PROMPT === PHASE IV SCHEMA INSTALLED ===
PROMPT Import raw NISR and the documented GBIF API extract into text-only staging tables.
PROMPT Then run database/dml/06_clean.sql and database/dml/07_load_tables.sql.
PROMPT After loading records, run database/ddl/03_indexes.sql and Phase IV test scripts.
