-- National Parks Conservation and Permit System - PDB setup
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run as SYSDBA while connected to the CDB root. Confirm FILE_NAME_CONVERT paths first.
-- Ensure the destination directory exists before running (create it in Windows if needed):
-- D:\APP\ORACLE\ORADATA\ORCL\B_20252IMA073_KELLIA_NPC_DB\

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET ECHO ON
SET VERIFY OFF

ALTER SESSION SET CONTAINER = CDB$ROOT;

-- The admin password is typed at the prompt (hidden); it is never stored in this file.
ACCEPT admin_password CHAR PROMPT 'Enter a password for kellia_admin (hidden): ' HIDE

CREATE PLUGGABLE DATABASE b_20252ima073_kellia_npc_db
  ADMIN USER kellia_admin IDENTIFIED BY "&admin_password"
  FILE_NAME_CONVERT = (
    'D:\APP\ORACLE\ORADATA\ORCL\PDBSEED\',
    'D:\APP\ORACLE\ORADATA\ORCL\B_20252IMA073_KELLIA_NPC_DB\'
  );

ALTER PLUGGABLE DATABASE b_20252ima073_kellia_npc_db OPEN;
ALTER PLUGGABLE DATABASE b_20252ima073_kellia_npc_db SAVE STATE;

SELECT name, open_mode
FROM v$pdbs
WHERE name = 'B_20252IMA073_KELLIA_NPC_DB';
