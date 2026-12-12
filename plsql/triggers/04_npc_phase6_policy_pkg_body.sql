-- National Parks Conservation and Permit System - Phase VI policy package body
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Autonomous audit commits preserve denied attempts after the protected DML fails.
CREATE OR REPLACE PACKAGE BODY npc_phase6_policy_pkg AS
  FUNCTION effective_policy_date RETURN DATE
  IS
    v_test_date VARCHAR2(8);
  BEGIN
    v_test_date := SYS_CONTEXT('NPC_PHASE6_CTX', 'TEST_DATE');
    IF v_test_date IS NULL THEN
      RETURN TRUNC(SYSDATE);
    END IF;
    RETURN TO_DATE(v_test_date, 'YYYYMMDD');
  EXCEPTION
    WHEN VALUE_ERROR THEN
      RAISE_APPLICATION_ERROR(-20612, 'The configured test date is invalid.');
    WHEN OTHERS THEN
      RAISE;
  END effective_policy_date;

  PROCEDURE write_attempt (
    p_table_name IN VARCHAR2,
    p_operation IN VARCHAR2,
    p_result IN VARCHAR2,
    p_policy_date IN DATE,
    p_reason IN VARCHAR2,
    p_audit_id OUT npc_phase6_audit_log.audit_id%TYPE
  )
  IS
    PRAGMA AUTONOMOUS_TRANSACTION;
  BEGIN
    INSERT INTO npc_phase6_audit_log (
      username, event_at, policy_date, table_name, operation_name,
      result, reason, request_id
    )
    VALUES (
      SYS_CONTEXT('USERENV', 'SESSION_USER'),
      SYSTIMESTAMP,
      TRUNC(p_policy_date),
      UPPER(p_table_name),
      UPPER(p_operation),
      p_result,
      p_reason,
      SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER')
    )
    RETURNING audit_id INTO p_audit_id;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END write_attempt;

  PROCEDURE guard_statement (
    p_table_name IN VARCHAR2,
    p_operation IN VARCHAR2,
    p_audit_id OUT npc_phase6_audit_log.audit_id%TYPE
  )
  IS
    v_table_name VARCHAR2(30) := UPPER(TRIM(p_table_name));
    v_operation VARCHAR2(10) := UPPER(TRIM(p_operation));
    v_policy_date DATE := effective_policy_date;
    v_reason VARCHAR2(80);
  BEGIN
    p_audit_id := NULL;
    IF v_table_name IS NULL
       OR v_operation IS NULL
       OR v_table_name NOT IN (
         'VISITOR',
         'PERMIT_APPLICATION',
         'PERMIT',
         'PAYMENT',
         'PARK_ENTRY',
         'CONSERVATION_INCIDENT',
         'CONSERVATION_OBSERVATION'
       )
       OR v_operation NOT IN ('INSERT', 'UPDATE', 'DELETE') THEN
      RAISE_APPLICATION_ERROR(-20613, 'The requested audit operation is not permitted.');
    END IF;

    IF fn_phase6_restricted_day(v_policy_date) = 'Y' THEN
      IF v_policy_date - TRUNC(v_policy_date, 'IW') BETWEEN 0 AND 4 THEN
        v_reason := 'WEEKDAY';
      ELSE
        v_reason := 'PUBLIC_HOLIDAY';
      END IF;
      write_attempt(
        v_table_name, v_operation, 'DENIED', v_policy_date, v_reason, p_audit_id
      );
      RAISE_APPLICATION_ERROR(
        -20601,
        'DML denied for ' || v_table_name || ': employees may modify records only '
        || 'on weekends that are not public holidays.'
      );
    END IF;

    write_attempt(
      v_table_name, v_operation, 'ALLOWED', v_policy_date,
      'WEEKEND_NOT_HOLIDAY', p_audit_id
    );
  EXCEPTION
    WHEN OTHERS THEN
      RAISE;
  END guard_statement;

  PROCEDURE complete_statement (
    p_audit_id IN npc_phase6_audit_log.audit_id%TYPE,
    p_rows_affected IN PLS_INTEGER
  )
  IS
    PRAGMA AUTONOMOUS_TRANSACTION;
  BEGIN
    IF p_audit_id IS NULL OR p_rows_affected IS NULL OR p_rows_affected < 0 THEN
      RAISE_APPLICATION_ERROR(-20614, 'Audit completion details are invalid.');
    END IF;

    UPDATE npc_phase6_audit_log
       SET rows_affected = p_rows_affected
     WHERE audit_id = p_audit_id
       AND result = 'ALLOWED';

    IF SQL%ROWCOUNT <> 1 THEN
      RAISE_APPLICATION_ERROR(-20615, 'The allowed audit record could not be completed.');
    END IF;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END complete_statement;

  PROCEDURE set_test_date (p_date IN DATE)
  IS
  BEGIN
    IF SYS_CONTEXT('USERENV', 'SESSION_USER') <> 'KELLIA_ADMIN' THEN
      RAISE_APPLICATION_ERROR(-20616, 'Only KELLIA_ADMIN may set a Phase VI test date.');
    END IF;
    IF p_date IS NULL THEN
      RAISE_APPLICATION_ERROR(-20611, 'A test date is required.');
    END IF;

    DBMS_SESSION.SET_CONTEXT(
      'NPC_PHASE6_CTX', 'TEST_DATE', TO_CHAR(TRUNC(p_date), 'YYYYMMDD')
    );
  EXCEPTION
    WHEN VALUE_ERROR THEN
      RAISE_APPLICATION_ERROR(-20612, 'The configured test date is invalid.');
    WHEN OTHERS THEN
      RAISE;
  END set_test_date;

  PROCEDURE clear_test_date
  IS
  BEGIN
    IF SYS_CONTEXT('USERENV', 'SESSION_USER') <> 'KELLIA_ADMIN' THEN
      RAISE_APPLICATION_ERROR(-20616, 'Only KELLIA_ADMIN may clear a Phase VI test date.');
    END IF;
    DBMS_SESSION.SET_CONTEXT('NPC_PHASE6_CTX', 'TEST_DATE', NULL);
  EXCEPTION
    WHEN OTHERS THEN
      RAISE;
  END clear_test_date;
END npc_phase6_policy_pkg;
/
