-- National Parks Conservation and Permit System - Phase V behavioral tests
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Uses isolated fixtures and rolls them back; run after install and compile checks.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SET DEFINE OFF
SPOOL tests/phase5_test_results.txt

DECLARE
  v_case_count PLS_INTEGER := 0;
  v_failure_count PLS_INTEGER := 0;
  v_token VARCHAR2(24) := SUBSTR(RAWTOHEX(SYS_GUID()), 1, 24);
  v_park_id park.park_id%TYPE;
  v_permit_type_id permit_type.permit_type_id%TYPE;
  v_capacity_date DATE := TRUNC(SYSDATE);
  v_email visitor.contact_email%TYPE;
  v_name visitor.display_name%TYPE;
  v_application_1 permit_application.application_id%TYPE;
  v_application_2 permit_application.application_id%TYPE;
  v_application_3 permit_application.application_id%TYPE;
  v_application_rollback permit_application.application_id%TYPE;
  v_permit_code_1 permit.permit_code%TYPE;
  v_permit_code_3 permit.permit_code%TYPE;
  v_permit_id_1 permit.permit_id%TYPE;
  v_permit_id_3 permit.permit_id%TYPE;
  v_entry_id park_entry.entry_id%TYPE;
  v_payment_id payment.payment_id%TYPE;
  v_reference payment.payment_reference%TYPE;
  v_original_reference payment.payment_reference%TYPE;
  v_result_number NUMBER;
  v_result_text VARCHAR2(100);
  v_capacity NUMBER;
  v_existing_park_id park.park_id%TYPE;
  v_boundary_year annual_park_visit.visit_year%TYPE;
  v_expected_total NUMBER;
  v_actual_total NUMBER;
  v_status permit_application.application_status%TYPE;
  v_permit_count PLS_INTEGER;
  v_payment_count PLS_INTEGER;
  v_capacity_count PLS_INTEGER;
  v_rollback_permit_id permit.permit_id%TYPE;
  v_empty_date DATE := TRUNC(SYSDATE) + 1;
  v_phase6_object_count PLS_INTEGER;
  v_phase6_test_date DATE;
  v_phase6_day_result VARCHAR2(1);
  v_phase6_test_mode BOOLEAN := FALSE;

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

  PROCEDURE record_code (
    p_case_name IN VARCHAR2,
    p_expected_code IN PLS_INTEGER
  )
  IS
  BEGIN
    record_case(p_case_name, TO_CHAR(p_expected_code), TO_CHAR(SQLCODE));
  END record_code;
BEGIN
  SAVEPOINT phase5_test_start;

  SELECT COUNT(*)
    INTO v_phase6_object_count
    FROM user_objects
   WHERE object_name = 'NPC_PHASE6_POLICY_PKG'
     AND object_type = 'PACKAGE'
     AND status = 'VALID';

  IF v_phase6_object_count > 0 THEN
    v_phase6_test_date := TRUNC(SYSDATE, 'IW') + 5;
    IF v_phase6_test_date <= TRUNC(SYSDATE) THEN
      v_phase6_test_date := v_phase6_test_date + 7;
    END IF;

    FOR i IN 1 .. 52 LOOP
      EXECUTE IMMEDIATE
        'BEGIN :day_result := fn_phase6_restricted_day(:policy_date); END;'
        USING OUT v_phase6_day_result, IN v_phase6_test_date;
      EXIT WHEN v_phase6_day_result = 'N';
      v_phase6_test_date := v_phase6_test_date + 7;
    END LOOP;

    IF v_phase6_day_result <> 'N' THEN
      RAISE_APPLICATION_ERROR(-20631, 'No non-holiday weekend is available for Phase V tests.');
    END IF;

    EXECUTE IMMEDIATE
      'BEGIN npc_phase6_policy_pkg.set_test_date(:policy_date); END;'
      USING IN v_phase6_test_date;
    v_phase6_test_mode := TRUE;
    DBMS_OUTPUT.PUT_LINE('PHASE6_TEST_CLOCK=NON-HOLIDAY WEEKEND');
  END IF;

  v_email := 'phase5.' || LOWER(v_token) || '@example.test';
  v_name := 'Phase V test ' || v_token;

  INSERT INTO park (park_name, district, status)
  VALUES ('P5 TEST PARK ' || v_token, 'Test district', 'ACTIVE')
  RETURNING park_id INTO v_park_id;

  INSERT INTO permit_type (type_name, description, fee_amount, status)
  VALUES ('P5 TEST TYPE ' || v_token, 'Rollback-only Phase V fixture', 25, 'ACTIVE')
  RETURNING permit_type_id INTO v_permit_type_id;

  INSERT INTO park_capacity (park_id, permit_type_id, capacity_date, max_visitors)
  VALUES (v_park_id, v_permit_type_id, v_capacity_date, 50);

  DBMS_OUTPUT.PUT_LINE('=== PHASE V TEST FIXTURES CREATED; ALL WILL BE ROLLED BACK ===');
  DBMS_OUTPUT.PUT_LINE('PDB_NAME=' || SYS_CONTEXT('USERENV', 'CON_NAME'));

  v_capacity := fn_remaining_capacity(v_park_id, v_permit_type_id, v_capacity_date);
  record_case('fn_remaining_capacity initial capacity', '50', TO_CHAR(v_capacity));

  v_result_text := fn_application_eligible(v_park_id, v_permit_type_id, v_capacity_date, 1);
  record_case('fn_application_eligible normal group', 'Y', v_result_text);

  v_result_text := fn_application_eligible(v_park_id, v_permit_type_id, v_capacity_date, 50);
  record_case('fn_application_eligible exact maximum group', 'Y', v_result_text);

  BEGIN
    v_result_number := fn_remaining_capacity(NULL, v_permit_type_id, v_capacity_date);
    record_case('fn_remaining_capacity null input', '-20501', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('fn_remaining_capacity null input', -20501);
  END;

  BEGIN
    v_result_number := fn_remaining_capacity(v_park_id, v_permit_type_id, v_capacity_date + 1);
    record_case('fn_remaining_capacity missing capacity slot', '-20502', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('fn_remaining_capacity missing capacity slot', -20502);
  END;

  v_result_number := fn_permit_fee(v_permit_type_id);
  record_case('fn_permit_fee active type', '25', TO_CHAR(v_result_number));

  UPDATE permit_type SET fee_amount = 0 WHERE permit_type_id = v_permit_type_id;
  v_result_number := fn_permit_fee(v_permit_type_id);
  record_case('fn_permit_fee zero-fee boundary', '0', TO_CHAR(v_result_number));
  UPDATE permit_type SET fee_amount = 25 WHERE permit_type_id = v_permit_type_id;

  UPDATE permit_type SET status = 'INACTIVE' WHERE permit_type_id = v_permit_type_id;
  BEGIN
    v_result_number := fn_permit_fee(v_permit_type_id);
    record_case('fn_permit_fee inactive type', '-20512', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('fn_permit_fee inactive type', -20512);
  END;
  UPDATE permit_type SET status = 'ACTIVE' WHERE permit_type_id = v_permit_type_id;

  BEGIN
    v_result_number := fn_permit_fee(-1);
    record_case('fn_permit_fee missing type', '-20512', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('fn_permit_fee missing type', -20512);
  END;

  BEGIN
    v_result_text := fn_application_eligible(
      v_park_id, v_permit_type_id, v_capacity_date, 0
    );
    record_case('fn_application_eligible group below minimum', '-20521', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('fn_application_eligible group below minimum', -20521);
  END;

  BEGIN
    v_result_text := fn_application_eligible(-1, v_permit_type_id, v_capacity_date, 1);
    record_case('fn_application_eligible unknown park', '-20522', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('fn_application_eligible unknown park', -20522);
  END;

  BEGIN
    prc_submit_application(
      p_display_name => v_name,
      p_email => v_email,
      p_park_id => v_park_id,
      p_permit_type_id => v_permit_type_id,
      p_visit_date => v_capacity_date,
      p_group_size => 1,
      p_application_id => v_application_1
    );
    record_case(
      'prc_submit_application normal input',
      'CREATED',
      CASE WHEN v_application_1 IS NOT NULL THEN 'CREATED' ELSE 'NULL ID' END
    );
  EXCEPTION
    WHEN OTHERS THEN record_case('prc_submit_application normal input', 'CREATED', TO_CHAR(SQLCODE));
  END;

  BEGIN
    prc_submit_application(
      p_display_name => v_name,
      p_email => v_email,
      p_park_id => v_park_id,
      p_permit_type_id => v_permit_type_id,
      p_visit_date => v_capacity_date,
      p_group_size => 50,
      p_application_note => 'Exact configured capacity boundary',
      p_application_id => v_application_2
    );
    record_case(
      'prc_submit_application group-size maximum',
      'CREATED',
      CASE WHEN v_application_2 IS NOT NULL THEN 'CREATED' ELSE 'NULL ID' END
    );
  EXCEPTION
    WHEN OTHERS THEN record_case('prc_submit_application group-size maximum', 'CREATED', TO_CHAR(SQLCODE));
  END;

  BEGIN
    prc_submit_application(
      p_display_name => v_name,
      p_email => v_email,
      p_park_id => v_park_id,
      p_permit_type_id => v_permit_type_id,
      p_visit_date => v_capacity_date,
      p_group_size => 0,
      p_application_id => v_application_rollback
    );
    record_case('prc_submit_application invalid group', '-20541', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_submit_application invalid group', -20541);
  END;

  BEGIN
    prc_submit_application(
      p_display_name => v_name,
      p_email => v_email,
      p_park_id => v_park_id,
      p_permit_type_id => v_permit_type_id,
      p_visit_date => v_capacity_date - 1,
      p_group_size => 1,
      p_application_id => v_application_rollback
    );
    record_case('prc_submit_application past date', '-20541', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_submit_application past date', -20541);
  END;

  BEGIN
    prc_submit_application(
      p_display_name => v_name,
      p_email => v_email,
      p_park_id => v_park_id,
      p_permit_type_id => v_permit_type_id,
      p_visit_date => v_capacity_date,
      p_group_size => 1,
      p_application_id => v_application_3
    );
    record_case(
      'prc_submit_application another pending request',
      'CREATED',
      CASE WHEN v_application_3 IS NOT NULL THEN 'CREATED' ELSE 'NULL ID' END
    );
  EXCEPTION
    WHEN OTHERS THEN record_case('prc_submit_application another pending request', 'CREATED', TO_CHAR(SQLCODE));
  END;

  BEGIN
    prc_review_application(
      p_application_id => v_application_1,
      p_decision => 'APPROVE',
      p_reviewer => 'P5_TEST_REVIEWER',
      p_permit_code => v_permit_code_1
    );
    record_case(
      'prc_review_application approval',
      'PERMIT CREATED',
      CASE WHEN v_permit_code_1 IS NOT NULL THEN 'PERMIT CREATED' ELSE 'NO PERMIT CODE' END
    );
  EXCEPTION
    WHEN OTHERS THEN record_case('prc_review_application approval', 'PERMIT CREATED', TO_CHAR(SQLCODE));
  END;

  v_capacity := fn_remaining_capacity(v_park_id, v_permit_type_id, v_capacity_date);
  record_case('fn_remaining_capacity after approval', '49', TO_CHAR(v_capacity));
  v_result_text := fn_application_eligible(v_park_id, v_permit_type_id, v_capacity_date, 50);
  record_case('fn_application_eligible insufficient remaining capacity', 'N', v_result_text);

  UPDATE park_capacity
     SET max_visitors = 1
   WHERE park_id = v_park_id
     AND permit_type_id = v_permit_type_id
     AND capacity_date = v_capacity_date;

  v_capacity := fn_remaining_capacity(v_park_id, v_permit_type_id, v_capacity_date);
  record_case('fn_remaining_capacity full-slot boundary', '0', TO_CHAR(v_capacity));

  v_result_text := fn_application_eligible(v_park_id, v_permit_type_id, v_capacity_date, 1);
  record_case('fn_application_eligible full slot', 'N', v_result_text);

  BEGIN
    npc_analytics_pkg.report_capacity(v_capacity_date);
    record_case(
      'npc_analytics_pkg.report_capacity full-slot boundary',
      'REPORT COMPLETED',
      'REPORT COMPLETED'
    );
  EXCEPTION
    WHEN OTHERS THEN
      record_case(
        'npc_analytics_pkg.report_capacity full-slot boundary',
        'REPORT COMPLETED',
        TO_CHAR(SQLCODE)
      );
  END;

  BEGIN
    prc_submit_application(
      p_display_name => v_name,
      p_email => 'full.' || v_email,
      p_park_id => v_park_id,
      p_permit_type_id => v_permit_type_id,
      p_visit_date => v_capacity_date,
      p_group_size => 1,
      p_application_id => v_application_rollback
    );
    record_case('prc_submit_application insufficient capacity', '-20542', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_submit_application insufficient capacity', -20542);
  END;

  BEGIN
    prc_review_application(
      p_application_id => v_application_3,
      p_decision => 'APPROVE',
      p_reviewer => 'P5_TEST_REVIEWER',
      p_permit_code => v_permit_code_3
    );
    record_case('prc_review_application full capacity', '-20554', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_review_application full capacity', -20554);
  END;

  UPDATE park_capacity
     SET max_visitors = 50
   WHERE park_id = v_park_id
     AND permit_type_id = v_permit_type_id
     AND capacity_date = v_capacity_date;

  BEGIN
    prc_review_application(
      p_application_id => v_application_2,
      p_decision => 'REJECT',
      p_reviewer => 'P5_TEST_REVIEWER',
      p_note => 'Test rejection',
      p_permit_code => v_permit_code_3
    );
    SELECT a.application_status
      INTO v_status
      FROM permit_application a
     WHERE a.application_id = v_application_2;
    record_case('prc_review_application rejection', 'REJECTED', v_status);
  EXCEPTION
    WHEN OTHERS THEN record_case('prc_review_application rejection', 'REJECTED', TO_CHAR(SQLCODE));
  END;

  BEGIN
    prc_review_application(
      p_application_id => v_application_2,
      p_decision => 'APPROVE',
      p_reviewer => 'P5_TEST_REVIEWER',
      p_permit_code => v_permit_code_3
    );
    record_case('prc_review_application repeated review', '-20553', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_review_application repeated review', -20553);
  END;

  BEGIN
    prc_review_application(
      p_application_id => v_application_3,
      p_decision => 'MAYBE',
      p_reviewer => 'P5_TEST_REVIEWER',
      p_permit_code => v_permit_code_3
    );
    record_case('prc_review_application invalid decision', '-20551', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_review_application invalid decision', -20551);
  END;

  BEGIN
    prc_review_application(
      p_application_id => -1,
      p_decision => 'APPROVE',
      p_reviewer => 'P5_TEST_REVIEWER',
      p_permit_code => v_permit_code_3
    );
    record_case('prc_review_application missing application', '-20552', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_review_application missing application', -20552);
  END;

  BEGIN
    prc_review_application(
      p_application_id => v_application_3,
      p_decision => 'APPROVE',
      p_reviewer => 'P5_TEST_REVIEWER',
      p_permit_code => v_permit_code_3
    );
    record_case(
      'prc_review_application second approval',
      'PERMIT CREATED',
      CASE WHEN v_permit_code_3 IS NOT NULL THEN 'PERMIT CREATED' ELSE 'NO PERMIT CODE' END
    );
  EXCEPTION
    WHEN OTHERS THEN record_case('prc_review_application second approval', 'PERMIT CREATED', TO_CHAR(SQLCODE));
  END;

  SELECT pm.permit_id
    INTO v_permit_id_1
    FROM permit pm
   WHERE pm.application_id = v_application_1;
  SELECT pm.permit_id
    INTO v_permit_id_3
    FROM permit pm
   WHERE pm.application_id = v_application_3;

  v_result_text := fn_payment_status(v_permit_code_3);
  record_case('fn_payment_status pending payment', 'PENDING', v_result_text);

  BEGIN
    prc_verify_entry(v_permit_code_3, 'P5_TEST_OFFICER', v_entry_id);
    record_case('prc_verify_entry unpaid permit', '-20574', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_verify_entry unpaid permit', -20574);
  END;

  v_original_reference := 'p5-' || LOWER(v_token) || '-paid';
  v_reference := v_original_reference;
  BEGIN
    prc_record_payment(v_permit_id_1, 'PAID', v_reference, v_payment_id);
    record_case(
      'prc_record_payment paid',
      'PAID|' || UPPER(v_original_reference),
      'PAID|' || v_reference
    );
  EXCEPTION
    WHEN OTHERS THEN record_case('prc_record_payment paid', 'PAID', TO_CHAR(SQLCODE));
  END;

  v_result_text := fn_payment_status(v_permit_code_1);
  record_case('fn_payment_status paid payment', 'PAID', v_result_text);

  BEGIN
    prc_verify_entry(v_permit_code_1, 'P5_TEST_OFFICER', v_entry_id);
    record_case(
      'prc_verify_entry valid permit',
      'ENTRY CREATED',
      CASE WHEN v_entry_id IS NOT NULL THEN 'ENTRY CREATED' ELSE 'NO ENTRY ID' END
    );
  EXCEPTION
    WHEN OTHERS THEN record_case('prc_verify_entry valid permit', 'ENTRY CREATED', TO_CHAR(SQLCODE));
  END;

  BEGIN
    prc_verify_entry(v_permit_code_1, 'P5_TEST_OFFICER', v_entry_id);
    record_case('prc_verify_entry duplicate entry', '-20575', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_verify_entry duplicate entry', -20575);
  END;

  v_reference := v_original_reference;
  BEGIN
    prc_record_payment(v_permit_id_3, 'PAID', v_reference, v_payment_id);
    record_case('prc_record_payment duplicate reference', '-20563', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_record_payment duplicate reference', -20563);
  END;

  v_reference := 'p5-' || LOWER(v_token) || '-failed';
  BEGIN
    prc_record_payment(v_permit_id_3, 'FAILED', v_reference, v_payment_id);
    record_case(
      'prc_record_payment failed result',
      'FAILED|' || UPPER('p5-' || LOWER(v_token) || '-failed'),
      'FAILED|' || v_reference
    );
  EXCEPTION
    WHEN OTHERS THEN record_case('prc_record_payment failed result', 'FAILED', TO_CHAR(SQLCODE));
  END;

  v_result_text := fn_payment_status(v_permit_code_3);
  record_case('fn_payment_status failed payment', 'FAILED', v_result_text);

  BEGIN
    v_reference := 'p5-' || LOWER(v_token) || '-again';
    prc_record_payment(v_permit_id_3, 'PAID', v_reference, v_payment_id);
    record_case('prc_record_payment terminal transition', '-20561', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_record_payment terminal transition', -20561);
  END;

  BEGIN
    v_result_text := fn_payment_status('NO-SUCH-PERMIT-' || v_token);
    record_case('fn_payment_status missing permit', '-20532', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('fn_payment_status missing permit', -20532);
  END;

  BEGIN
    v_result_text := fn_payment_status(' ');
    record_case('fn_payment_status blank code', '-20531', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('fn_payment_status blank code', -20531);
  END;

  BEGIN
    v_reference := 'p5-' || LOWER(v_token) || '-invalid';
    prc_record_payment(v_permit_id_3, 'REFUNDED', v_reference, v_payment_id);
    record_case('prc_record_payment unsupported state', '-20561', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_record_payment unsupported state', -20561);
  END;

  BEGIN
    v_reference := 'p5-' || LOWER(v_token) || '-blank-status';
    prc_record_payment(v_permit_id_3, ' ', v_reference, v_payment_id);
    record_case('prc_record_payment blank state', '-20561', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_record_payment blank state', -20561);
  END;

  BEGIN
    prc_record_payment(-1, 'PAID', v_reference, v_payment_id);
    record_case('prc_record_payment missing permit payment', '-20562', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_record_payment missing permit payment', -20562);
  END;

  BEGIN
    prc_verify_entry('NO-SUCH-PERMIT-' || v_token, 'P5_TEST_OFFICER', v_entry_id);
    record_case('prc_verify_entry missing permit', '-20572', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_verify_entry missing permit', -20572);
  END;

  BEGIN
    prc_verify_entry(NULL, 'P5_TEST_OFFICER', v_entry_id);
    record_case('prc_verify_entry blank code', '-20571', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_verify_entry blank code', -20571);
  END;

  UPDATE permit
     SET valid_on = v_capacity_date + 1
   WHERE permit_id = v_permit_id_3;
  BEGIN
    prc_verify_entry(v_permit_code_3, 'P5_TEST_OFFICER', v_entry_id);
    record_case('prc_verify_entry wrong-day permit', '-20573', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('prc_verify_entry wrong-day permit', -20573);
  END;

  SELECT park_id
    INTO v_existing_park_id
    FROM (
      SELECT a.park_id
        FROM annual_park_visit a
       GROUP BY a.park_id
       ORDER BY a.park_id
    )
   WHERE ROWNUM = 1;
  SELECT MIN(a.visit_year)
     INTO v_boundary_year
     FROM annual_park_visit a
    WHERE a.park_id = v_existing_park_id;
  SELECT NVL(SUM(a.visitor_count), 0)
    INTO v_expected_total
    FROM annual_park_visit a
   WHERE a.park_id = v_existing_park_id
     AND a.visit_year BETWEEN 2005 AND 2024;
  v_actual_total := npc_analytics_pkg.annual_visit_total(
    v_existing_park_id, 2005, 2024
  );
  record_case(
    'npc_analytics_pkg.annual_visit_total',
    TO_CHAR(v_expected_total),
    TO_CHAR(v_actual_total)
  );
  SELECT NVL(SUM(a.visitor_count), 0)
    INTO v_expected_total
    FROM annual_park_visit a
   WHERE a.park_id = v_existing_park_id
     AND a.visit_year = v_boundary_year;
  v_actual_total := npc_analytics_pkg.annual_visit_total(
    v_existing_park_id, v_boundary_year, v_boundary_year
  );
  record_case(
    'npc_analytics_pkg.annual_visit_total single-year boundary',
    TO_CHAR(v_expected_total),
    TO_CHAR(v_actual_total)
  );

  BEGIN
    v_actual_total := npc_analytics_pkg.annual_visit_total(v_existing_park_id, 2024, 2005);
    record_case('npc_analytics_pkg.annual_visit_total reversed range', '-20581', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('npc_analytics_pkg.annual_visit_total reversed range', -20581);
  END;

  BEGIN
    v_actual_total := npc_analytics_pkg.annual_visit_total(-1, 2005, 2024);
    record_case('npc_analytics_pkg.annual_visit_total missing park', '-20581', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('npc_analytics_pkg.annual_visit_total missing park', -20581);
  END;

  BEGIN
    npc_analytics_pkg.report_capacity(v_capacity_date);
    record_case('npc_analytics_pkg.report_capacity bulk cursor', 'REPORT COMPLETED', 'REPORT COMPLETED');
  EXCEPTION
    WHEN OTHERS THEN record_case('npc_analytics_pkg.report_capacity bulk cursor', 'REPORT COMPLETED', TO_CHAR(SQLCODE));
  END;

  BEGIN
    npc_analytics_pkg.report_capacity(NULL);
    record_case('npc_analytics_pkg.report_capacity null date', '-20582', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('npc_analytics_pkg.report_capacity null date', -20582);
  END;

  LOOP
    SELECT COUNT(*)
      INTO v_capacity_count
      FROM park_capacity pc
     WHERE pc.capacity_date = v_empty_date;
    EXIT WHEN v_capacity_count = 0;
    v_empty_date := v_empty_date + 1;
  END LOOP;

  BEGIN
    npc_analytics_pkg.report_capacity(v_empty_date);
    record_case('npc_analytics_pkg.report_capacity no slots', '-20583', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN record_code('npc_analytics_pkg.report_capacity no slots', -20583);
  END;

  BEGIN
    prc_submit_application(
      p_display_name => v_name,
      p_email => v_email,
      p_park_id => v_park_id,
      p_permit_type_id => v_permit_type_id,
      p_visit_date => v_capacity_date,
      p_group_size => 1,
      p_application_id => v_application_rollback
    );
    INSERT INTO permit (application_id, permit_code, valid_on)
    VALUES (
      v_application_rollback,
      'P5-' || v_token,
      v_capacity_date
    )
    RETURNING permit_id INTO v_rollback_permit_id;

    BEGIN
      prc_review_application(
        p_application_id => v_application_rollback,
        p_decision => 'APPROVE',
        p_reviewer => 'P5_TEST_REVIEWER',
        p_permit_code => v_permit_code_3
      );
      record_case('prc_review_application partial-failure rollback', '-20555', 'NO ERROR');
    EXCEPTION
      WHEN OTHERS THEN record_code('prc_review_application partial-failure rollback', -20555);
    END;

    SELECT a.application_status
      INTO v_status
      FROM permit_application a
     WHERE a.application_id = v_application_rollback;
    SELECT COUNT(*)
      INTO v_permit_count
      FROM permit pm
     WHERE pm.application_id = v_application_rollback;
    SELECT COUNT(*)
      INTO v_payment_count
      FROM payment py
     WHERE py.permit_id = v_rollback_permit_id;
    record_case(
      'transaction unchanged after partial failure',
      'PENDING|1|0',
      v_status || '|' || TO_CHAR(v_permit_count) || '|' || TO_CHAR(v_payment_count)
    );
  EXCEPTION
    WHEN OTHERS THEN
      v_failure_count := v_failure_count + 1;
      DBMS_OUTPUT.PUT_LINE(
        'FAIL | rollback fixture setup | expected=rollback assertions | actual='
        || TO_CHAR(SQLCODE) || ' ' || SQLERRM
      );
  END;

  DBMS_OUTPUT.PUT_LINE('=== PHASE V TEST SUMMARY ===');
  DBMS_OUTPUT.PUT_LINE('TEST_CASES=' || v_case_count);
  DBMS_OUTPUT.PUT_LINE('FAILURES=' || v_failure_count);

  IF v_failure_count > 0 THEN
    RAISE_APPLICATION_ERROR(-20600, 'Phase V behavioral test failures: ' || v_failure_count);
  END IF;

  IF v_phase6_test_mode THEN
    EXECUTE IMMEDIATE 'BEGIN npc_phase6_policy_pkg.clear_test_date; END;';
    v_phase6_test_mode := FALSE;
  END IF;
  ROLLBACK TO phase5_test_start;
  DBMS_OUTPUT.PUT_LINE('ROLLBACK=PASS; all Phase V test fixtures removed.');
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK TO phase5_test_start;
    IF v_phase6_test_mode THEN
      EXECUTE IMMEDIATE 'BEGIN npc_phase6_policy_pkg.clear_test_date; END;';
      v_phase6_test_mode := FALSE;
    END IF;
    RAISE;
END;
/
SPOOL OFF
