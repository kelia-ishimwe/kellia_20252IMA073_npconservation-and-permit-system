-- National Parks Conservation and Permit System - Phase VI installer
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run once as KELLIA_ADMIN in B_20252IMA073_KELLIA_NPC_DB after Phase V.
-- Paths are relative to the repository root: start SQL*Plus there.
--   sqlplus KELLIA_ADMIN@<service> @plsql/install_phase6.sql
SET DEFINE OFF
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

@plsql/triggers/01_phase6_tables.sql
@plsql/triggers/02_fn_phase6_restricted_day.sql
@plsql/triggers/03_npc_phase6_policy_pkg_spec.sql
@plsql/triggers/04_npc_phase6_policy_pkg_body.sql
@plsql/triggers/05_phase6_context.sql
@plsql/triggers/06_phase6_simple_triggers.sql
@plsql/triggers/07_phase6_compound_trigger.sql
@plsql/triggers/08_phase6_security_grants.sql

PROMPT === PHASE VI INSTALL COMMANDS COMPLETED ===
PROMPT Confirm there were no SP2-0310 errors, then run the compile check.
PROMPT Do not run behavioral tests unless the compile check passes.
