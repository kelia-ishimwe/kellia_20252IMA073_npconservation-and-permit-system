-- National Parks Conservation and Permit System - Phase VI compile check
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Verify Phase VI objects and source compilation before behavior tests.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SET PAGESIZE 100
SET LINESIZE 180
SPOOL tests/phase6_compile_results.txt

PROMPT === CONNECTED PDB ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

PROMPT === PHASE VI OBJECT STATUS ===
SELECT object_name, object_type, status
  FROM user_objects
 WHERE object_name IN (
   'HOLIDAYS',
   'NPC_PHASE6_AUDIT_LOG',
   'FN_PHASE6_RESTRICTED_DAY',
   'NPC_PHASE6_POLICY_PKG',
   'TRG_P6_VISITOR_GUARD',
   'TRG_P6_PERMIT_GUARD',
   'TRG_P6_PAYMENT_GUARD',
   'TRG_P6_PARK_ENTRY_GUARD',
   'TRG_P6_INCIDENT_GUARD',
   'TRG_P6_OBSERVATION_GUARD',
   'TRG_P6_APPLICATION_GUARD'
 )
 ORDER BY object_type, object_name;

PROMPT === PHASE VI COMPILATION ERRORS ===
SELECT name, type, line, position, text
  FROM user_errors
 WHERE name IN (
   'FN_PHASE6_RESTRICTED_DAY',
   'NPC_PHASE6_POLICY_PKG',
   'TRG_P6_VISITOR_GUARD',
   'TRG_P6_PERMIT_GUARD',
   'TRG_P6_PAYMENT_GUARD',
   'TRG_P6_PARK_ENTRY_GUARD',
   'TRG_P6_INCIDENT_GUARD',
   'TRG_P6_OBSERVATION_GUARD',
   'TRG_P6_APPLICATION_GUARD'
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
       (object_name = 'HOLIDAYS' AND object_type = 'TABLE')
       OR (object_name = 'NPC_PHASE6_AUDIT_LOG' AND object_type = 'TABLE')
       OR (object_name = 'FN_PHASE6_RESTRICTED_DAY' AND object_type = 'FUNCTION')
       OR (object_name = 'NPC_PHASE6_POLICY_PKG' AND object_type = 'PACKAGE')
       OR (object_name = 'NPC_PHASE6_POLICY_PKG' AND object_type = 'PACKAGE BODY')
       OR (object_name = 'TRG_P6_VISITOR_GUARD' AND object_type = 'TRIGGER')
       OR (object_name = 'TRG_P6_PERMIT_GUARD' AND object_type = 'TRIGGER')
       OR (object_name = 'TRG_P6_PAYMENT_GUARD' AND object_type = 'TRIGGER')
       OR (object_name = 'TRG_P6_PARK_ENTRY_GUARD' AND object_type = 'TRIGGER')
       OR (object_name = 'TRG_P6_INCIDENT_GUARD' AND object_type = 'TRIGGER')
       OR (object_name = 'TRG_P6_OBSERVATION_GUARD' AND object_type = 'TRIGGER')
       OR (object_name = 'TRG_P6_APPLICATION_GUARD' AND object_type = 'TRIGGER')
     );

  SELECT COUNT(*)
    INTO v_compile_errors
    FROM user_errors
   WHERE name IN (
     'FN_PHASE6_RESTRICTED_DAY',
     'NPC_PHASE6_POLICY_PKG',
     'TRG_P6_VISITOR_GUARD',
     'TRG_P6_PERMIT_GUARD',
     'TRG_P6_PAYMENT_GUARD',
     'TRG_P6_PARK_ENTRY_GUARD',
     'TRG_P6_INCIDENT_GUARD',
     'TRG_P6_OBSERVATION_GUARD',
     'TRG_P6_APPLICATION_GUARD'
   );

  DBMS_OUTPUT.PUT_LINE('VALID_PHASE6_OBJECTS=' || v_valid_objects || ' (expected 12)');
  DBMS_OUTPUT.PUT_LINE('PHASE6_COMPILE_ERRORS=' || v_compile_errors || ' (expected 0)');
  IF v_valid_objects <> 12 OR v_compile_errors <> 0 THEN
    RAISE_APPLICATION_ERROR(-20630, 'Phase VI compile check failed; inspect USER_ERRORS.');
  END IF;
  DBMS_OUTPUT.PUT_LINE('PHASE VI COMPILE CHECK: PASS');
END;
/
SPOOL OFF
