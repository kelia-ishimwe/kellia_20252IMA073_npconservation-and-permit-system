-- National Parks Conservation and Permit System - Power BI reader verification
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run as SYSDBA after 07_powerbi_readonly_user.sql; no passwords are displayed.

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET PAGESIZE 100
SET LINESIZE 180
SET ECHO ON
ALTER SESSION SET CONTAINER = B_20252IMA073_KELLIA_NPC_DB;

COLUMN username FORMAT A45
COLUMN account_status FORMAT A16
COLUMN authentication_type FORMAT A20
COLUMN granted_role FORMAT A24

PROMPT === TARGET PDB ===
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS PDB_NAME FROM dual;

PROMPT === POWER BI READER ACCOUNT ===
SELECT username, account_status, authentication_type, default_tablespace
FROM dba_users
WHERE username = 'OPS$' || UPPER(SYS_CONTEXT('USERENV','OS_USER'));

PROMPT === ROLE ASSIGNMENT ===
SELECT grantee, granted_role
FROM dba_role_privs
WHERE grantee = 'OPS$' || UPPER(SYS_CONTEXT('USERENV','OS_USER'))
  AND granted_role = 'NPC_POWERBI_ROLE';

PROMPT === REPORT OBJECT SELECT GRANTS ===
SELECT role, owner, table_name, privilege
FROM role_tab_privs
WHERE role='NPC_POWERBI_ROLE'
ORDER BY owner, table_name, privilege;

PROMPT === DIRECT DML GRANTS TO READER (EXPECTED: NO ROWS) ===
SELECT grantee, owner, table_name, privilege
FROM dba_tab_privs
WHERE grantee = 'OPS$' || UPPER(SYS_CONTEXT('USERENV','OS_USER'))
  AND privilege IN ('INSERT','UPDATE','DELETE')
ORDER BY owner, table_name;

PROMPT === DML GRANTS THROUGH POWER BI ROLE (EXPECTED: NO ROWS) ===
SELECT role, owner, table_name, privilege
FROM role_tab_privs
WHERE role='NPC_POWERBI_ROLE'
  AND privilege IN ('INSERT','UPDATE','DELETE')
ORDER BY owner, table_name;
