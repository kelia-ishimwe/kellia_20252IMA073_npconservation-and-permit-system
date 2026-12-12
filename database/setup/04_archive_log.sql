-- National Parks Conservation and Permit System - archive log check
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run as SYSDBA in CDB$ROOT. Do not enable ARCHIVELOG on a shared lab server.

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET ECHO ON
ALTER SESSION SET CONTAINER = CDB$ROOT;

SELECT name, log_mode
FROM v$database;

-- ARCHIVELOG is a CDB-level database mode, not a PDB-level setting.
-- A PDB shares its CDB's redo stream and cannot independently enable archiving.
-- Changing the mode requires SYSDBA access and restarting the entire CDB in MOUNT mode.
-- This script therefore only CHECKS and SHOWS the current mode. It never changes it,
-- so it is safe to run on the shared lab server.
-- To enable archiving on your OWN local CDB only (never on a shared lab server),
-- run these commands by hand as SYSDBA:
--   SHUTDOWN IMMEDIATE
--   STARTUP MOUNT
--   ALTER DATABASE ARCHIVELOG;
--   ALTER DATABASE OPEN;

SELECT name, log_mode
FROM v$database;

SELECT d.name AS cdb_name, d.log_mode, p.name AS pdb_name, p.open_mode
FROM v$database d, v$pdbs p
WHERE p.name = 'B_20252IMA073_KELLIA_NPC_DB';
