-- National Parks Conservation and Permit System - Phase VI test account
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run as KELLIA_ADMIN in the project PDB; the password prompt is hidden.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET DEFINE ON
SET VERIFY OFF
ACCEPT p6_test_password CHAR PROMPT 'Enter temporary test password (hidden): ' HIDE

CREATE USER NPC_P6_READONLY_TEST IDENTIFIED BY "&p6_test_password";
UNDEFINE p6_test_password
GRANT NPC_READ_ONLY_ROLE TO NPC_P6_READONLY_TEST;

SET VERIFY ON
PROMPT === NPC_P6_READONLY_TEST CREATED WITH NPC_READ_ONLY_ROLE ONLY ===
