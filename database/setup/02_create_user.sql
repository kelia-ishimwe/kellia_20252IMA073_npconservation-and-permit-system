-- National Parks Conservation and Permit System - PDB admin user
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run in SQL*Plus as SYSDBA. The CONNECT below asks for the kellia_admin password
-- (the one you typed in 01_create_pdb.sql); no password is stored in this file.

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET ECHO ON

ALTER SESSION SET CONTAINER = b_20252ima073_kellia_npc_db;
GRANT DBA TO kellia_admin;
GRANT EM_EXPRESS_ALL TO kellia_admin;

-- Confirm the admin login. Adjust the connect descriptor if your listener differs.
CONNECT kellia_admin@//localhost:1521/b_20252ima073_kellia_npc_db
SHOW USER
SHOW CON_NAME

SELECT USER AS connected_user,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS connected_pdb
FROM dual;

-- EM Express HTTPS endpoint for this PDB (port 5573 in this lab).
-- If this package/API is unavailable in your Oracle version, use SQL Developer's DBA panel.
BEGIN
  DBMS_XDB_CONFIG.SETHTTPSPORT(5573);
END;
/
