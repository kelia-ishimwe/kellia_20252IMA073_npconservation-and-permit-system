-- National Parks Conservation and Permit System - Phase VI audit queries
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Review allowed/denied attempts; restrict results to a user or time range as needed.
SET PAGESIZE 100
SET LINESIZE 200

PROMPT === CONNECTED PDB ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

PROMPT === RECENT PHASE VI AUDIT ATTEMPTS ===
SELECT audit_id,
       username,
       TO_CHAR(event_at, 'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS event_time,
       policy_date,
       table_name,
       operation_name,
       result,
       reason,
       request_id,
       rows_affected
  FROM npc_phase6_audit_log
 ORDER BY audit_id DESC
 FETCH FIRST 100 ROWS ONLY;

PROMPT === DENIED ATTEMPTS ===
SELECT username, policy_date, table_name, operation_name, reason, event_at
  FROM npc_phase6_audit_log
 WHERE result = 'DENIED'
 ORDER BY audit_id DESC;
