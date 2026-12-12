-- National Parks Conservation and Permit System - setup verification
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run as SYSDBA in SQL*Plus. Spool the output for submission evidence if required.

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET ECHO ON
SET PAGESIZE 100
SET LINESIZE 200
SET TRIMSPOOL ON

ALTER SESSION SET CONTAINER = CDB$ROOT;

PROMPT === VERIFICATION TIMESTAMP ===
SELECT TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS verification_timestamp
FROM dual;

PROMPT === PDB EXISTS AND IS OPEN ===
SELECT name, open_mode
FROM v$pdbs
WHERE name = 'B_20252IMA073_KELLIA_NPC_DB';

PROMPT === PDB SAVED OPEN STATE ===
SELECT con_name, state, restricted
FROM dba_pdb_saved_states
WHERE con_name = 'B_20252IMA073_KELLIA_NPC_DB';

PROMPT === CDB ARCHIVE LOG MODE ===
SELECT name, log_mode
FROM v$database;

ALTER SESSION SET CONTAINER = b_20252ima073_kellia_npc_db;

PROMPT === PROJECT PDB EM EXPRESS HTTPS PORT ===
SELECT dbms_xdb_config.gethttpsport AS https_port
FROM dual;

PROMPT === ADMIN USER DEFAULT AND TEMPORARY TABLESPACES ===
SELECT username, default_tablespace, temporary_tablespace
FROM dba_users
WHERE username = 'KELLIA_ADMIN';

PROMPT === PERMANENT TABLESPACE FILE SIZE, AUTOEXTEND AND MAXIMUM ===
SELECT f.tablespace_name,
       f.file_name,
       ROUND(f.bytes / 1024 / 1024, 2) AS size_mb,
       f.autoextensible,
       ROUND(f.maxbytes / 1024 / 1024, 2) AS max_size_mb,
       ROUND(f.increment_by * t.block_size / 1024 / 1024, 2) AS next_increment_mb
FROM dba_data_files f
JOIN dba_tablespaces t ON t.tablespace_name = f.tablespace_name
WHERE f.tablespace_name IN ('NPC_DATA', 'NPC_IDX')
ORDER BY f.tablespace_name, f.file_name;

PROMPT === TEMPORARY TABLESPACE FILE SIZE, AUTOEXTEND AND MAXIMUM ===
SELECT f.tablespace_name,
       f.file_name,
       ROUND(f.bytes / 1024 / 1024, 2) AS size_mb,
       f.autoextensible,
       ROUND(f.maxbytes / 1024 / 1024, 2) AS max_size_mb,
       ROUND(f.increment_by * t.block_size / 1024 / 1024, 2) AS next_increment_mb
FROM dba_temp_files f
JOIN dba_tablespaces t ON t.tablespace_name = f.tablespace_name
WHERE f.tablespace_name = 'NPC_TEMP'
ORDER BY f.file_name;

PROMPT === USER QUOTAS ===
SELECT username, tablespace_name, max_bytes
FROM dba_ts_quotas
WHERE username = 'KELLIA_ADMIN'
  AND tablespace_name IN ('NPC_DATA', 'NPC_IDX')
ORDER BY tablespace_name;

PROMPT === EM EXPRESS ACCESS ROLE ===
SELECT grantee, granted_role
FROM dba_role_privs
WHERE grantee = 'KELLIA_ADMIN'
  AND granted_role = 'EM_EXPRESS_ALL';
