
-- National Parks Conservation and Permit System - PL/SQL package body
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
CREATE OR REPLACE PACKAGE BODY npc_pkg AS

  FUNCTION remaining_capacity(
    p_park_id NUMBER,
    p_permit_type_id NUMBER,
    p_visit_date DATE
  ) RETURN NUMBER IS
    v_limit NUMBER;
    v_reserved NUMBER;
  BEGIN
    SELECT max_visitors
      INTO v_limit
      FROM park_capacity
     WHERE park_id = p_park_id
       AND permit_type_id = p_permit_type_id
       AND capacity_date = TRUNC(p_visit_date);

    SELECT NVL(SUM(group_size), 0)
      INTO v_reserved
      FROM permit_application
     WHERE park_id = p_park_id
       AND permit_type_id = p_permit_type_id
       AND visit_date = TRUNC(p_visit_date)
       AND application_status = 'APPROVED';

    RETURN GREATEST(v_limit - v_reserved, 0);

  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RETURN NULL;
  END remaining_capacity;


  PROCEDURE submit_application(
    p_display_name VARCHAR2,
    p_email VARCHAR2,
    p_park_id NUMBER,
    p_permit_type_id NUMBER,
    p_visit_date DATE,
    p_group_size NUMBER,
    p_application_id OUT NUMBER
  ) IS
    v_visitor_id NUMBER;
  BEGIN
    IF p_visit_date < TRUNC(SYSDATE) THEN
      RAISE_APPLICATION_ERROR(
        -20001,
        'Visit date cannot be in the past.'
      );
    END IF;

    IF p_group_size NOT BETWEEN 1 AND 50 THEN
      RAISE_APPLICATION_ERROR(
        -20002,
        'Group size must be between 1 and 50.'
      );
    END IF;

    BEGIN
      SELECT visitor_id
        INTO v_visitor_id
        FROM visitor
       WHERE contact_email = LOWER(TRIM(p_email));

    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        INSERT INTO visitor (
          display_name,
          contact_email
        )
        VALUES (
          TRIM(p_display_name),
          LOWER(TRIM(p_email))
        )
        RETURNING visitor_id INTO v_visitor_id;
    END;

    INSERT INTO permit_application (
      visitor_id,
      park_id,
      permit_type_id,
      visit_date,
      group_size,
      application_status
    )
    VALUES (
      v_visitor_id,
      p_park_id,
      p_permit_type_id,
      TRUNC(p_visit_date),
      p_group_size,
      'PENDING'
    )
    RETURNING application_id INTO p_application_id;

    INSERT INTO audit_log (
      table_name,
      record_key,
      action_name,
      details
    )
    VALUES (
      'PERMIT_APPLICATION',
      TO_CHAR(p_application_id),
      'INSERT',
      'New application submitted'
    );

  END submit_application;


  PROCEDURE review_application(
    p_application_id NUMBER,
    p_decision VARCHAR2,
    p_reviewer VARCHAR2,
    p_note VARCHAR2 DEFAULT NULL
  ) IS
    v_park NUMBER;
    v_type NUMBER;
    v_date DATE;
    v_size NUMBER;
    v_status VARCHAR2(12);
    v_remaining NUMBER;
    v_capacity_limit NUMBER;
    v_permit_code VARCHAR2(30);
    v_permit_id NUMBER;
    v_fee NUMBER;
  BEGIN
    IF UPPER(p_decision) NOT IN ('APPROVED', 'REJECTED') THEN
      RAISE_APPLICATION_ERROR(
        -20003,
        'Decision must be APPROVED or REJECTED.'
      );
    END IF;

    SELECT park_id,
           permit_type_id,
           visit_date,
           group_size,
           application_status
      INTO v_park,
           v_type,
           v_date,
           v_size,
           v_status
      FROM permit_application
     WHERE application_id = p_application_id
       FOR UPDATE;

    IF v_status <> 'PENDING' THEN
      RAISE_APPLICATION_ERROR(
        -20004,
        'Only PENDING applications can be reviewed.'
      );
    END IF;

    IF UPPER(p_decision) = 'APPROVED' THEN

      BEGIN
        SELECT max_visitors
          INTO v_capacity_limit
          FROM park_capacity
         WHERE park_id = v_park
           AND permit_type_id = v_type
           AND capacity_date = TRUNC(v_date)
           FOR UPDATE;

      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          RAISE_APPLICATION_ERROR(
            -20005,
            'Capacity has not been configured for this date.'
          );
      END;

      v_remaining := remaining_capacity(
        v_park,
        v_type,
        v_date
      );

      IF v_remaining IS NULL THEN
        RAISE_APPLICATION_ERROR(
          -20005,
          'Capacity has not been configured for this date.'
        );

      ELSIF v_remaining < v_size THEN
        RAISE_APPLICATION_ERROR(
          -20006,
          'Not enough remaining capacity for this group.'
        );
      END IF;

      UPDATE permit_application
         SET application_status = 'APPROVED',
             reviewed_at = SYSTIMESTAMP,
             reviewed_by = p_reviewer,
             application_note = p_note
       WHERE application_id = p_application_id;

      SELECT fee_amount
        INTO v_fee
        FROM permit_type
       WHERE permit_type_id = v_type;

      v_permit_code :=
        'NPCP-' ||
        TO_CHAR(SYSDATE, 'YYMMDD') ||
        '-' ||
        LPAD(p_application_id, 6, '0');

      INSERT INTO permit (
        application_id,
        permit_code,
        valid_on
      )
      VALUES (
        p_application_id,
        v_permit_code,
        v_date
      )
      RETURNING permit_id INTO v_permit_id;

      INSERT INTO payment (
        permit_id,
        amount,
        payment_status
      )
      VALUES (
        v_permit_id,
        v_fee,
        'PENDING'
      );

    ELSE

      UPDATE permit_application
         SET application_status = 'REJECTED',
             reviewed_at = SYSTIMESTAMP,
             reviewed_by = p_reviewer,
             application_note = p_note
       WHERE application_id = p_application_id;

    END IF;

    INSERT INTO audit_log (
      table_name,
      record_key,
      action_name,
      details
    )
    VALUES (
      'PERMIT_APPLICATION',
      TO_CHAR(p_application_id),
      'UPDATE',
      'Review decision: ' ||
      UPPER(p_decision) ||
      '; reviewer=' ||
      p_reviewer
    );

  END review_application;


  PROCEDURE record_payment(
    p_permit_id NUMBER,
    p_status VARCHAR2,
    p_reference VARCHAR2 DEFAULT NULL
  ) IS
  BEGIN
    IF UPPER(p_status) NOT IN (
      'PENDING',
      'PAID',
      'FAILED',
      'REFUNDED'
    ) THEN
      RAISE_APPLICATION_ERROR(
        -20007,
        'Invalid payment status.'
      );
    END IF;

    UPDATE payment
       SET payment_status = UPPER(p_status),
           payment_reference = p_reference,
           recorded_at = SYSTIMESTAMP
     WHERE permit_id = p_permit_id;

    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(
        -20008,
        'Payment row not found for this permit.'
      );
    END IF;

  END record_payment;


  PROCEDURE verify_entry(
    p_permit_code VARCHAR2,
    p_verified_by VARCHAR2
  ) IS
    v_permit_id NUMBER;
    v_valid_on DATE;
    v_status VARCHAR2(12);
    v_paid NUMBER;
  BEGIN
    SELECT permit_id,
           valid_on,
           permit_status
      INTO v_permit_id,
           v_valid_on,
           v_status
      FROM permit
     WHERE permit_code = UPPER(TRIM(p_permit_code))
       FOR UPDATE;

    IF v_status <> 'ACTIVE'
       OR TRUNC(v_valid_on) <> TRUNC(SYSDATE) THEN

      RAISE_APPLICATION_ERROR(
        -20009,
        'Permit is not active for today.'
      );
    END IF;

    SELECT COUNT(*)
      INTO v_paid
      FROM payment
     WHERE permit_id = v_permit_id
       AND payment_status = 'PAID';

    IF v_paid = 0 THEN
      RAISE_APPLICATION_ERROR(
        -20010,
        'Payment must be marked PAID before entry.'
      );
    END IF;

    INSERT INTO park_entry (
      permit_id,
      verified_by
    )
    VALUES (
      v_permit_id,
      p_verified_by
    );

    UPDATE permit
       SET permit_status = 'USED'
     WHERE permit_id = v_permit_id;

  END verify_entry;


  PROCEDURE record_incident(
    p_park_id NUMBER,
    p_category VARCHAR2,
    p_description VARCHAR2,
    p_reported_by NUMBER DEFAULT NULL
  ) IS
  BEGIN
    INSERT INTO conservation_incident (
      park_id,
      reported_by,
      incident_category,
      incident_description
    )
    VALUES (
      p_park_id,
      p_reported_by,
      TRIM(p_category),
      TRIM(p_description)
    );

  END record_incident;


  PROCEDURE park_summary(
    p_from_year NUMBER,
    p_to_year NUMBER
  ) IS
  BEGIN
    FOR r IN (
      SELECT p.park_name,
             SUM(a.visitor_count) total_visits
        FROM annual_park_visit a
        JOIN park p
          ON p.park_id = a.park_id
       WHERE a.visit_year BETWEEN p_from_year AND p_to_year
       GROUP BY p.park_name
       ORDER BY p.park_name
    )
    LOOP
      DBMS_OUTPUT.PUT_LINE(
        r.park_name ||
        ': ' ||
        TO_CHAR(r.total_visits, '999,999,999')
      );
    END LOOP;

  END park_summary;

END npc_pkg;
/
