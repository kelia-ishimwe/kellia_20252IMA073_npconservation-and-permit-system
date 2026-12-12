-- National Parks Conservation and Permit System - Phase VI privilege test
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run as a test user with NPC_READ_ONLY_ROLE only, not as KELLIA_ADMIN.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SET DEFINE OFF
SPOOL tests/phase6_privilege_results.txt

PROMPT === CONNECTED USER AND PDB ===
SELECT SYS_CONTEXT('USERENV', 'SESSION_USER') AS username,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name
  FROM dual;

DECLARE
  v_email VARCHAR2(160) := 'phase6.privilege.test@example.test';
BEGIN
  BEGIN
    EXECUTE IMMEDIATE
      'INSERT INTO KELLIA_ADMIN.VISITOR (display_name, contact_email) VALUES (:1, :2)'
      USING 'Unauthorized Phase VI test', v_email;
    RAISE_APPLICATION_ERROR(-20621, 'FAIL: read-only account unexpectedly inserted.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -1031 THEN
        DBMS_OUTPUT.PUT_LINE('PASS: INSERT blocked with ORA-01031.');
      ELSE
        RAISE;
      END IF;
  END;
END;
/
SPOOL OFF
