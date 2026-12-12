-- National Parks Conservation and Permit System - upcoming holiday calendar
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- The half-open range handles month-end and December-to-January rollover.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET PAGESIZE 100
SET LINESIZE 160
SPOOL tests/phase6_upcoming_holidays_results.txt

PROMPT === CONNECTED PDB AND UPCOMING MONTH HOLIDAYS ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

SELECT holiday_date,
       holiday_name,
       jurisdiction,
       source_reference
  FROM holidays
 WHERE holiday_date >= TRUNC(ADD_MONTHS(SYSDATE, 1), 'MM')
   AND holiday_date < ADD_MONTHS(TRUNC(ADD_MONTHS(SYSDATE, 1), 'MM'), 1)
 ORDER BY holiday_date;

SPOOL OFF
