-- National Parks Conservation and Permit System - Phase VI SQL Trace A
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Trace A: read-only annual-visitation report query.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET PAGESIZE 100
SET LINESIZE 180

ALTER SESSION SET TRACEFILE_IDENTIFIER = 'NPC_P6_TXN_A';
BEGIN
  DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE);
END;
/

SET TRANSACTION READ ONLY;

SELECT p.park_name,
       a.visit_year,
       SUM(a.visitor_count) AS annual_visitors
  FROM park p
  JOIN annual_park_visit a ON a.park_id = p.park_id
 GROUP BY p.park_name, a.visit_year
 ORDER BY p.park_name, a.visit_year;

COMMIT;

BEGIN
  DBMS_SESSION.SESSION_TRACE_DISABLE;
END;
/

PROMPT === CONNECTED PDB ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;
PROMPT === TRACE FILE FOR TRANSACTION A ===
SELECT value AS trace_file
  FROM v$diag_info
 WHERE name = 'Default Trace File';
