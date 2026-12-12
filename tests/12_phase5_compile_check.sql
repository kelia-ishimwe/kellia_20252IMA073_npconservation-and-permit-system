-- National Parks Conservation and Permit System - Phase V compile check
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Verify all expected Phase V standalone objects and package components are VALID.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SET PAGESIZE 100
SET LINESIZE 180
SPOOL tests/phase5_compile_results.txt

PROMPT === CONNECTED PDB ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

PROMPT === EXPECTED PHASE V OBJECT STATUS ===
SELECT object_name, object_type, status
FROM user_objects
WHERE object_name IN (
  'FN_REMAINING_CAPACITY',
  'FN_PERMIT_FEE',
  'FN_APPLICATION_ELIGIBLE',
  'FN_PAYMENT_STATUS',
  'PRC_SUBMIT_APPLICATION',
  'PRC_REVIEW_APPLICATION',
  'PRC_RECORD_PAYMENT',
  'PRC_VERIFY_ENTRY',
  'NPC_ANALYTICS_PKG'
)
ORDER BY object_name, object_type;

PROMPT === COMPILATION ERRORS ===
SELECT name, type, line, position, text
FROM user_errors
WHERE name IN (
  'FN_REMAINING_CAPACITY',
  'FN_PERMIT_FEE',
  'FN_APPLICATION_ELIGIBLE',
  'FN_PAYMENT_STATUS',
  'PRC_SUBMIT_APPLICATION',
  'PRC_REVIEW_APPLICATION',
  'PRC_RECORD_PAYMENT',
  'PRC_VERIFY_ENTRY',
  'NPC_ANALYTICS_PKG'
)
ORDER BY name, type, sequence;

DECLARE
  v_valid_objects PLS_INTEGER;
  v_compile_errors PLS_INTEGER;
BEGIN
  SELECT COUNT(*)
    INTO v_valid_objects
    FROM user_objects
   WHERE status = 'VALID'
     AND (
       (object_name = 'FN_REMAINING_CAPACITY' AND object_type = 'FUNCTION')
       OR (object_name = 'FN_PERMIT_FEE' AND object_type = 'FUNCTION')
       OR (object_name = 'FN_APPLICATION_ELIGIBLE' AND object_type = 'FUNCTION')
       OR (object_name = 'FN_PAYMENT_STATUS' AND object_type = 'FUNCTION')
       OR (object_name = 'PRC_SUBMIT_APPLICATION' AND object_type = 'PROCEDURE')
       OR (object_name = 'PRC_REVIEW_APPLICATION' AND object_type = 'PROCEDURE')
       OR (object_name = 'PRC_RECORD_PAYMENT' AND object_type = 'PROCEDURE')
       OR (object_name = 'PRC_VERIFY_ENTRY' AND object_type = 'PROCEDURE')
       OR (object_name = 'NPC_ANALYTICS_PKG' AND object_type = 'PACKAGE')
       OR (object_name = 'NPC_ANALYTICS_PKG' AND object_type = 'PACKAGE BODY')
     );

  SELECT COUNT(*)
    INTO v_compile_errors
    FROM user_errors
   WHERE name IN (
     'FN_REMAINING_CAPACITY',
     'FN_PERMIT_FEE',
     'FN_APPLICATION_ELIGIBLE',
     'FN_PAYMENT_STATUS',
     'PRC_SUBMIT_APPLICATION',
     'PRC_REVIEW_APPLICATION',
     'PRC_RECORD_PAYMENT',
     'PRC_VERIFY_ENTRY',
     'NPC_ANALYTICS_PKG'
   );

  DBMS_OUTPUT.PUT_LINE('VALID_PHASE_V_OBJECTS=' || v_valid_objects || ' (expected 10)');
  DBMS_OUTPUT.PUT_LINE('PHASE_V_COMPILE_ERRORS=' || v_compile_errors || ' (expected 0)');

  IF v_valid_objects <> 10 OR v_compile_errors <> 0 THEN
    RAISE_APPLICATION_ERROR(-20601, 'Phase V compilation check failed; inspect USER_ERRORS.');
  END IF;

  DBMS_OUTPUT.PUT_LINE('PHASE V COMPILE CHECK: PASS');
END;
/
SPOOL OFF
