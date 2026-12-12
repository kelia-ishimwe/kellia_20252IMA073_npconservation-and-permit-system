-- National Parks Conservation and Permit System - Phase V procedure
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Review a pending application; approval and permit/payment creation are atomic.
CREATE OR REPLACE PROCEDURE prc_review_application (
  p_application_id IN permit_application.application_id%TYPE,
  p_decision IN VARCHAR2,
  p_reviewer IN permit_application.reviewed_by%TYPE,
  p_note IN permit_application.application_note%TYPE DEFAULT NULL,
  p_permit_code OUT permit.permit_code%TYPE
)
IS
  c_permit_prefix CONSTANT VARCHAR2(5) := 'NPCP-';
  v_park_id permit_application.park_id%TYPE;
  v_permit_type_id permit_application.permit_type_id%TYPE;
  v_visit_date permit_application.visit_date%TYPE;
  v_group_size permit_application.group_size%TYPE;
  v_application_status permit_application.application_status%TYPE;
  v_capacity_id park_capacity.capacity_id%TYPE;
  v_fee permit_type.fee_amount%TYPE;
  v_permit_id permit.permit_id%TYPE;
  v_decision VARCHAR2(8);
BEGIN
  p_permit_code := NULL;
  SAVEPOINT sp_review_application;

  v_decision := UPPER(TRIM(p_decision));
  IF p_application_id IS NULL
     OR v_decision IS NULL
     OR v_decision NOT IN ('APPROVE', 'REJECT')
     OR p_reviewer IS NULL OR TRIM(p_reviewer) IS NULL
     OR LENGTH(p_reviewer) > 128
     OR (p_note IS NOT NULL AND LENGTH(p_note) > 500) THEN
    RAISE_APPLICATION_ERROR(-20551, 'A valid application, decision and reviewer are required.');
  END IF;

  BEGIN
    SELECT a.park_id, a.permit_type_id, a.visit_date, a.group_size, a.application_status
      INTO v_park_id, v_permit_type_id, v_visit_date, v_group_size, v_application_status
      FROM permit_application a
     WHERE a.application_id = p_application_id
       FOR UPDATE;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20552, 'The application does not exist.');
  END;

  IF v_application_status <> 'PENDING' THEN
    RAISE_APPLICATION_ERROR(-20553, 'Only PENDING applications can be reviewed.');
  END IF;

  IF v_decision = 'APPROVE' THEN
    BEGIN
      SELECT pc.capacity_id
        INTO v_capacity_id
        FROM park_capacity pc
       WHERE pc.park_id = v_park_id
         AND pc.permit_type_id = v_permit_type_id
         AND pc.capacity_date = TRUNC(v_visit_date)
         FOR UPDATE;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20554, 'Capacity is not configured for this application date.');
    END;

    IF fn_application_eligible(
         v_park_id, v_permit_type_id, v_visit_date, v_group_size
       ) <> 'Y' THEN
      RAISE_APPLICATION_ERROR(-20554, 'There is not enough remaining capacity to approve this group.');
    END IF;

    v_fee := fn_permit_fee(v_permit_type_id);
    p_permit_code := c_permit_prefix || LPAD(TO_CHAR(p_application_id), 10, '0');

    UPDATE permit_application
       SET application_status = 'APPROVED',
           reviewed_at = SYSTIMESTAMP,
           reviewed_by = TRIM(p_reviewer),
           application_note = TRIM(p_note)
     WHERE application_id = p_application_id;

    INSERT INTO permit (application_id, permit_code, valid_on)
    VALUES (p_application_id, p_permit_code, TRUNC(v_visit_date))
    RETURNING permit_id INTO v_permit_id;

    INSERT INTO payment (permit_id, amount, payment_status)
    VALUES (v_permit_id, v_fee, 'PENDING');
  ELSE
    UPDATE permit_application
       SET application_status = 'REJECTED',
           reviewed_at = SYSTIMESTAMP,
           reviewed_by = TRIM(p_reviewer),
           application_note = TRIM(p_note)
     WHERE application_id = p_application_id;
  END IF;
EXCEPTION
  WHEN DUP_VAL_ON_INDEX THEN
    ROLLBACK TO sp_review_application;
    p_permit_code := NULL;
    RAISE_APPLICATION_ERROR(-20555, 'Permit or payment data already exists for this application.');
  WHEN VALUE_ERROR THEN
    ROLLBACK TO sp_review_application;
    p_permit_code := NULL;
    RAISE_APPLICATION_ERROR(-20551, 'Review input exceeds a supported column size.');
  WHEN OTHERS THEN
    ROLLBACK TO sp_review_application;
    p_permit_code := NULL;
    RAISE;
END;
/
