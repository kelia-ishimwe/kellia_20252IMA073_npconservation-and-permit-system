-- National Parks Conservation and Permit System - Phase VI SQL Trace B
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Trace B: weekend visitor INSERT/UPDATE with autonomous policy audit; rollback fixture.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SET DEFINE OFF

ALTER SESSION SET TRACEFILE_IDENTIFIER = 'NPC_P6_TXN_B';

DECLARE
  v_test_date DATE := TRUNC(SYSDATE, 'IW') + 5;
  v_trace_enabled BOOLEAN := FALSE;
  v_email VARCHAR2(160) := 'phase6.trace.' || LOWER(RAWTOHEX(SYS_GUID())) || '@example.test';
BEGIN
  IF v_test_date <= TRUNC(SYSDATE) THEN
    v_test_date := v_test_date + 7;
  END IF;

  FOR i IN 1 .. 52 LOOP
    EXIT WHEN fn_phase6_restricted_day(v_test_date) = 'N';
    v_test_date := v_test_date + 7;
  END LOOP;
  IF fn_phase6_restricted_day(v_test_date) <> 'N' THEN
    RAISE_APPLICATION_ERROR(-20631, 'Could not find a non-holiday weekend for trace B.');
  END IF;

  npc_phase6_policy_pkg.set_test_date(v_test_date);
  DBMS_SESSION.SET_IDENTIFIER('NPC_P6_TRACE_B');
  DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE);
  v_trace_enabled := TRUE;

  INSERT INTO visitor (display_name, contact_email)
  VALUES ('Phase VI trace fixture', v_email);

  UPDATE visitor
     SET display_name = 'Phase VI trace fixture updated'
   WHERE contact_email = v_email;

  ROLLBACK;
  DBMS_SESSION.SESSION_TRACE_DISABLE;
  v_trace_enabled := FALSE;
  npc_phase6_policy_pkg.clear_test_date;
  DBMS_SESSION.CLEAR_IDENTIFIER;
  DBMS_OUTPUT.PUT_LINE('Transaction B rolled back; autonomous audit evidence remains.');
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    IF v_trace_enabled THEN
      DBMS_SESSION.SESSION_TRACE_DISABLE;
    END IF;
    npc_phase6_policy_pkg.clear_test_date;
    DBMS_SESSION.CLEAR_IDENTIFIER;
    RAISE;
END;
/

PROMPT === TRACE FILE FOR TRANSACTION B ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;
SELECT value AS trace_file
  FROM v$diag_info
 WHERE name = 'Default Trace File';
