-- National Parks Conservation and Permit System - Power BI Database authentication
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run as SYSDBA after 07_powerbi_readonly_user.sql on the local project PDB.
-- Enter a unique 24-30 character uppercase letters-and-digits password at the hidden prompt.
-- The password is neither displayed nor stored by this script or repository.

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET ECHO OFF
SET VERIFY OFF
SET DEFINE ON
ACCEPT pbi_password CHAR PROMPT 'New Power BI reader password (24-30 uppercase letters/digits): ' HIDE
ALTER SESSION SET CONTAINER = B_20252IMA073_KELLIA_NPC_DB;

DECLARE
  v_username VARCHAR2(128);
  v_quoted_username VARCHAR2(260);
BEGIN
  v_username := 'OPS$' || UPPER(SYS_CONTEXT('USERENV','OS_USER'));
  v_quoted_username := '"' || REPLACE(v_username, '"', '""') || '"';
  EXECUTE IMMEDIATE
    'ALTER USER ' || v_quoted_username ||
    ' IDENTIFIED BY &pbi_password ACCOUNT UNLOCK';
  EXECUTE IMMEDIATE
    'GRANT NPC_POWERBI_ROLE TO ' || v_quoted_username;
END;
/
UNDEFINE pbi_password
PROMPT === POWER BI DATABASE AUTHENTICATION ENABLED; PASSWORD NOT DISPLAYED ===
