-- National Parks Conservation and Permit System - Phase V installer
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run after the Phase IV schema and data are present in the project PDB.
-- Paths are relative to the repository root: start SQL*Plus there.
--   sqlplus KELLIA_ADMIN@<service> @plsql/install_phase5.sql
SET DEFINE OFF
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

@plsql/functions/01_fn_remaining_capacity.sql
@plsql/functions/02_fn_permit_fee.sql
@plsql/functions/03_fn_application_eligible.sql
@plsql/functions/04_fn_payment_status.sql
@plsql/procedures/01_prc_submit_application.sql
@plsql/procedures/02_prc_review_application.sql
@plsql/procedures/03_prc_record_payment.sql
@plsql/procedures/04_prc_verify_entry.sql
@plsql/packages/01_npc_analytics_pkg_spec.sql
@plsql/packages/02_npc_analytics_pkg_body.sql

PROMPT === PHASE V INSTALL ATTEMPT FINISHED ===
PROMPT Run the compile check and confirm all 10 expected objects are VALID.
