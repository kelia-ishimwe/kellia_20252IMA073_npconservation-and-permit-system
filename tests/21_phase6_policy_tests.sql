-- National Parks Conservation and Permit System - Phase VI policy tests
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Test date simulation is owner-only; audit records commit independently.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SET DEFINE OFF
SPOOL tests/phase6_policy_results.txt

PROMPT === CONNECTED PDB ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

DECLARE
  v_case_count PLS_INTEGER := 0;
  v_failure_count PLS_INTEGER := 0;
  v_run_id VARCHAR2(64) := 'P6-' || RAWTOHEX(SYS_GUID());
  v_token VARCHAR2(24) := SUBSTR(RAWTOHEX(SYS_GUID()), 1, 24);
  v_monday DATE;
  v_saturday DATE;
  v_next_month_start DATE;
  v_next_month_end DATE;
  v_holiday_date DATE;
  v_visitor_id visitor.visitor_id%TYPE;
  v_park_id park.park_id%TYPE;
  v_permit_type_id permit_type.permit_type_id%TYPE;
  v_audit_total PLS_INTEGER;
  v_denied_total PLS_INTEGER;
  v_allowed_total PLS_INTEGER;
  v_compound_rows PLS_INTEGER;
  v_injection_count PLS_INTEGER;
  v_email VARCHAR2(160) := 'phase6.' || LOWER(v_token) || '@example.test';
  v_holiday_email VARCHAR2(160) := 'phase6.holiday.' || LOWER(v_token) || '@example.test';

  PROCEDURE record_case (
    p_case_name IN VARCHAR2,
    p_expected IN VARCHAR2,
    p_actual IN VARCHAR2
  )
  IS
  BEGIN
    v_case_count := v_case_count + 1;
    IF p_expected = p_actual THEN
      DBMS_OUTPUT.PUT_LINE(
        'PASS | ' || p_case_name || ' | expected=' || p_expected || ' | actual=' || p_actual
      );
    ELSE
      v_failure_count := v_failure_count + 1;
      DBMS_OUTPUT.PUT_LINE(
        'FAIL | ' || p_case_name || ' | expected=' || p_expected || ' | actual=' || p_actual
      );
    END IF;
  END record_case;

  PROCEDURE record_denial (
    p_case_name IN VARCHAR2,
    p_error_code IN PLS_INTEGER,
    p_error_message IN VARCHAR2
  )
  IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE('ERROR MESSAGE | ' || p_error_message);
    IF p_error_code = -20601
       AND INSTR(UPPER(p_error_message), 'DML DENIED') > 0 THEN
      record_case(p_case_name, 'DENIED; CLEAR MESSAGE', 'DENIED; CLEAR MESSAGE');
    ELSE
      record_case(
        p_case_name,
        'DENIED; CLEAR MESSAGE',
        'UNEXPECTED ERROR ' || TO_CHAR(p_error_code) || ': ' || p_error_message
      );
    END IF;
  END record_denial;
BEGIN
  SAVEPOINT phase6_test_start;
  DBMS_SESSION.SET_IDENTIFIER(v_run_id);

  v_monday := TRUNC(SYSDATE, 'IW') + 7;
  v_saturday := TRUNC(SYSDATE, 'IW') + 5;
  IF v_saturday <= TRUNC(SYSDATE) THEN
    v_saturday := v_saturday + 7;
  END IF;
  FOR i IN 1 .. 52 LOOP
    EXIT WHEN fn_phase6_restricted_day(v_saturday) = 'N';
    v_saturday := v_saturday + 7;
  END LOOP;
  IF fn_phase6_restricted_day(v_saturday) <> 'N' THEN
    RAISE_APPLICATION_ERROR(
      -20620, 'No non-holiday weekend is available for the weekend tests.'
    );
  END IF;

  v_next_month_start := TRUNC(ADD_MONTHS(SYSDATE, 1), 'MM');
  v_next_month_end := ADD_MONTHS(v_next_month_start, 1);
  v_holiday_date := v_next_month_start +
    MOD(5 - (v_next_month_start - TRUNC(v_next_month_start, 'IW')), 7);
  LOOP
    EXIT WHEN v_holiday_date >= v_next_month_end;
    SELECT COUNT(*)
      INTO v_compound_rows
      FROM holidays h
     WHERE h.holiday_date = v_holiday_date;
    EXIT WHEN v_compound_rows = 0;
    v_holiday_date := v_holiday_date + 7;
  END LOOP;
  IF v_holiday_date >= v_next_month_end THEN
    RAISE_APPLICATION_ERROR(
      -20620, 'No unoccupied Saturday is available for the next-month holiday test.'
    );
  END IF;

  INSERT INTO park (park_name, district, status)
  VALUES ('P6 TEST PARK ' || v_token, 'Test district', 'ACTIVE')
  RETURNING park_id INTO v_park_id;
  INSERT INTO permit_type (type_name, description, fee_amount, status)
  VALUES ('P6 TEST TYPE ' || v_token, 'Rollback-only Phase VI fixture', 1, 'ACTIVE')
  RETURNING permit_type_id INTO v_permit_type_id;
  npc_phase6_policy_pkg.set_test_date(v_saturday);
  INSERT INTO visitor (display_name, contact_email)
  VALUES ('P6 test visitor ' || v_token, v_email)
  RETURNING visitor_id INTO v_visitor_id;

  INSERT INTO visitor (display_name, contact_email)
  VALUES ('P6 allowed weekend ' || v_token, 'allowed.' || v_email);
  record_case('visitor INSERT on a non-holiday weekend', 'ALLOWED', 'ALLOWED');

  INSERT INTO permit_application (
    visitor_id, park_id, permit_type_id, visit_date, group_size
  )
  SELECT v_visitor_id, v_park_id, v_permit_type_id, v_saturday, 1
    FROM dual
  CONNECT BY LEVEL <= 2;
  record_case('compound trigger allows weekend multi-row INSERT', '2 ROWS', '2 ROWS');

  npc_phase6_policy_pkg.set_test_date(v_monday);
  IF fn_phase6_restricted_day(v_monday) = 'Y' THEN
    record_case('policy function identifies a weekday', 'Y', 'Y');
  ELSE
    record_case('policy function identifies a weekday', 'Y', 'N');
  END IF;

  BEGIN
    INSERT INTO visitor (display_name, contact_email)
    VALUES ('P6 denied weekday ' || v_token, 'weekday.' || v_email);
    record_case('visitor INSERT on weekday', 'DENIED', 'ALLOWED');
  EXCEPTION
    WHEN OTHERS THEN record_denial('visitor INSERT on weekday', SQLCODE, SQLERRM);
  END;

  BEGIN
    UPDATE visitor
       SET display_name = 'P6 weekday update ' || v_token
     WHERE visitor_id = v_visitor_id;
    record_case('visitor UPDATE on weekday', 'DENIED', 'ALLOWED');
  EXCEPTION
    WHEN OTHERS THEN record_denial('visitor UPDATE on weekday', SQLCODE, SQLERRM);
  END;

  BEGIN
    DELETE FROM visitor WHERE visitor_id = v_visitor_id;
    record_case('visitor DELETE on weekday', 'DENIED', 'ALLOWED');
  EXCEPTION
    WHEN OTHERS THEN record_denial('visitor DELETE on weekday', SQLCODE, SQLERRM);
  END;

  BEGIN
    UPDATE permit SET permit_status = permit_status WHERE 1 = 0;
    record_case('permit UPDATE on weekday', 'DENIED', 'ALLOWED');
  EXCEPTION
    WHEN OTHERS THEN record_denial('permit UPDATE on weekday', SQLCODE, SQLERRM);
  END;

  BEGIN
    UPDATE payment SET payment_status = payment_status WHERE 1 = 0;
    record_case('payment UPDATE on weekday', 'DENIED', 'ALLOWED');
  EXCEPTION
    WHEN OTHERS THEN record_denial('payment UPDATE on weekday', SQLCODE, SQLERRM);
  END;

  BEGIN
    UPDATE park_entry SET entry_status = entry_status WHERE 1 = 0;
    record_case('park_entry UPDATE on weekday', 'DENIED', 'ALLOWED');
  EXCEPTION
    WHEN OTHERS THEN record_denial('park_entry UPDATE on weekday', SQLCODE, SQLERRM);
  END;

  BEGIN
    UPDATE conservation_incident
       SET incident_status = incident_status
     WHERE 1 = 0;
    record_case('conservation_incident UPDATE on weekday', 'DENIED', 'ALLOWED');
  EXCEPTION
    WHEN OTHERS THEN
      record_denial('conservation_incident UPDATE on weekday', SQLCODE, SQLERRM);
  END;

  BEGIN
    UPDATE conservation_observation
       SET observation_notes = observation_notes
     WHERE 1 = 0;
    record_case('conservation_observation UPDATE on weekday', 'DENIED', 'ALLOWED');
  EXCEPTION
    WHEN OTHERS THEN
      record_denial('conservation_observation UPDATE on weekday', SQLCODE, SQLERRM);
  END;

  BEGIN
    INSERT INTO permit_application (
      visitor_id, park_id, permit_type_id, visit_date, group_size
    )
    VALUES (v_visitor_id, v_park_id, v_permit_type_id, v_monday, 1);
    record_case('compound trigger blocks weekday INSERT', 'DENIED', 'ALLOWED');
  EXCEPTION
    WHEN OTHERS THEN
      record_denial('compound trigger blocks weekday INSERT', SQLCODE, SQLERRM);
  END;

  SELECT COUNT(*)
    INTO v_compound_rows
    FROM visitor v
   WHERE v.visitor_id = v_visitor_id
     AND v.display_name = 'P6 test visitor ' || v_token;
  record_case('denied UPDATE and DELETE leave fixture unchanged', '1', TO_CHAR(v_compound_rows));

  INSERT INTO holidays (
    holiday_date, holiday_name, jurisdiction, source_reference
  )
  VALUES (
    v_holiday_date,
    'Phase VI synthetic holiday test fixture',
    'TEST ONLY',
    'Rollback-only test row; not a published public holiday'
  );
  npc_phase6_policy_pkg.set_test_date(v_holiday_date);
  IF fn_phase6_restricted_day(v_holiday_date) = 'Y' THEN
    record_case('policy function identifies a stored holiday', 'Y', 'Y');
  ELSE
    record_case('policy function identifies a stored holiday', 'Y', 'N');
  END IF;

  BEGIN
    INSERT INTO visitor (display_name, contact_email)
    VALUES ('P6 denied holiday ' || v_token, v_holiday_email);
    record_case('visitor INSERT on stored holiday', 'DENIED', 'ALLOWED');
  EXCEPTION
    WHEN OTHERS THEN record_denial('visitor INSERT on stored holiday', SQLCODE, SQLERRM);
  END;

  EXECUTE IMMEDIATE
    'SELECT COUNT(*) FROM visitor WHERE contact_email = :email'
    INTO v_injection_count
    USING ''' OR ''1''=''1'' --';
  record_case('SQL injection payload remains a bound value', '0', TO_CHAR(v_injection_count));

  SELECT COUNT(*),
         SUM(CASE WHEN l.result = 'DENIED' THEN 1 ELSE 0 END),
         SUM(CASE WHEN l.result = 'ALLOWED' THEN 1 ELSE 0 END)
    INTO v_audit_total, v_denied_total, v_allowed_total
    FROM npc_phase6_audit_log l
   WHERE l.request_id = v_run_id
     AND l.username = SYS_CONTEXT('USERENV', 'SESSION_USER');
  record_case(
    'audit log records each protected DML attempt for this user',
    '13|10|3',
    TO_CHAR(v_audit_total) || '|' || TO_CHAR(v_denied_total) || '|' || TO_CHAR(v_allowed_total)
  );

  SELECT COUNT(*)
    INTO v_compound_rows
    FROM npc_phase6_audit_log l
   WHERE l.request_id = v_run_id
     AND l.table_name = 'PERMIT_APPLICATION'
     AND l.result = 'ALLOWED'
     AND l.rows_affected = 2;
  record_case('compound trigger audits affected row count', '1', TO_CHAR(v_compound_rows));

  npc_phase6_policy_pkg.clear_test_date;
  ROLLBACK TO phase6_test_start;
  DBMS_OUTPUT.PUT_LINE('TEST_RUN_ID=' || v_run_id);
  DBMS_OUTPUT.PUT_LINE('=== PHASE VI POLICY TEST SUMMARY ===');
  DBMS_OUTPUT.PUT_LINE('TEST_CASES=' || v_case_count);
  DBMS_OUTPUT.PUT_LINE('FAILURES=' || v_failure_count);
  DBMS_OUTPUT.PUT_LINE('ROLLBACK=PASS; test fixtures removed; autonomous audit rows retained.');

  DBMS_SESSION.CLEAR_IDENTIFIER;
  IF v_failure_count > 0 THEN
    RAISE_APPLICATION_ERROR(-20699, 'Phase VI policy test failures: ' || v_failure_count);
  END IF;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK TO phase6_test_start;
    npc_phase6_policy_pkg.clear_test_date;
    DBMS_SESSION.CLEAR_IDENTIFIER;
    RAISE;
END;
/
SPOOL OFF
