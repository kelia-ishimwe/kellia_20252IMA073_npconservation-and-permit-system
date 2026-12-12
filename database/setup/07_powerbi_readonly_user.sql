-- National Parks Conservation and Permit System - Windows-derived Power BI reader account bootstrap
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run as SYSDBA from the local CDB root after 06_powerbi_reporting_objects.sql.
-- This creates the OPS$ account as EXTERNAL and grants NPC_POWERBI_ROLE. Run 09_powerbi_database_auth.sql afterward for Power BI Database authentication.

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET ECHO ON
SET SERVEROUTPUT ON
ALTER SESSION SET CONTAINER = B_20252IMA073_KELLIA_NPC_DB;

DECLARE
  v_username VARCHAR2(128);
  v_quoted_username VARCHAR2(260);
  v_count PLS_INTEGER;
BEGIN
  v_username := 'OPS$' || UPPER(SYS_CONTEXT('USERENV','OS_USER'));
  v_quoted_username := '"' || REPLACE(v_username, '"', '""') || '"';

  SELECT COUNT(*)
  INTO v_count
  FROM dba_users
  WHERE username = v_username;

  IF v_count = 0 THEN
    EXECUTE IMMEDIATE
      'CREATE USER ' || v_quoted_username ||
      ' IDENTIFIED EXTERNALLY DEFAULT TABLESPACE NPC_DATA TEMPORARY TABLESPACE NPC_TEMP';
  END IF;

  EXECUTE IMMEDIATE
    'GRANT NPC_POWERBI_ROLE TO ' || v_quoted_username;

  DBMS_OUTPUT.PUT_LINE('Windows-derived Power BI reader account bootstrap is ready.');
END;
/

PROMPT === EXTERNAL READER CREATED; RUN 09 FOR POWER BI DATABASE AUTHENTICATION ===
