-- National Parks Conservation and Permit System - Phase V procedure
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Create/reuse a visitor and submit one capacity-checked pending application.
CREATE OR REPLACE PROCEDURE prc_submit_application (
  p_display_name IN visitor.display_name%TYPE,
  p_email IN visitor.contact_email%TYPE,
  p_park_id IN permit_application.park_id%TYPE,
  p_permit_type_id IN permit_application.permit_type_id%TYPE,
  p_visit_date IN permit_application.visit_date%TYPE,
  p_group_size IN permit_application.group_size%TYPE,
  p_application_note IN permit_application.application_note%TYPE DEFAULT NULL,
  p_application_id OUT permit_application.application_id%TYPE
)
IS
  v_visitor_id visitor.visitor_id%TYPE;
  v_eligible VARCHAR2(1);
BEGIN
  p_application_id := NULL;
  SAVEPOINT sp_submit_application;

  IF p_display_name IS NULL OR TRIM(p_display_name) IS NULL
     OR p_email IS NULL OR TRIM(p_email) IS NULL
     OR INSTR(TRIM(p_email), '@') <= 1
     OR INSTR(TRIM(p_email), '@') = LENGTH(TRIM(p_email))
     OR p_park_id IS NULL OR p_permit_type_id IS NULL OR p_visit_date IS NULL
     OR p_group_size IS NULL OR p_group_size NOT BETWEEN 1 AND 50
     OR TRUNC(p_visit_date) < TRUNC(SYSDATE)
     OR (p_application_note IS NOT NULL AND LENGTH(p_application_note) > 500) THEN
    RAISE_APPLICATION_ERROR(
      -20541,
      'Applicant name, valid email and a note no longer than 500 characters are required.'
    );
  END IF;

  v_eligible := fn_application_eligible(
    p_park_id,
    p_permit_type_id,
    p_visit_date,
    p_group_size
  );
  IF v_eligible <> 'Y' THEN
    RAISE_APPLICATION_ERROR(-20542, 'The requested group exceeds remaining capacity.');
  END IF;

  BEGIN
    SELECT v.visitor_id
      INTO v_visitor_id
      FROM visitor v
     WHERE LOWER(TRIM(v.contact_email)) = LOWER(TRIM(p_email));
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      BEGIN
        INSERT INTO visitor (display_name, contact_email)
        VALUES (TRIM(p_display_name), LOWER(TRIM(p_email)))
        RETURNING visitor_id INTO v_visitor_id;
      EXCEPTION
        WHEN DUP_VAL_ON_INDEX THEN
          SELECT v.visitor_id
            INTO v_visitor_id
            FROM visitor v
           WHERE LOWER(TRIM(v.contact_email)) = LOWER(TRIM(p_email));
      END;
  END;

  INSERT INTO permit_application (
    visitor_id, park_id, permit_type_id, visit_date, group_size,
    application_status, application_note
  )
  VALUES (
    v_visitor_id, p_park_id, p_permit_type_id, TRUNC(p_visit_date),
    p_group_size, 'PENDING', TRIM(p_application_note)
  )
  RETURNING application_id INTO p_application_id;
EXCEPTION
  WHEN VALUE_ERROR THEN
    ROLLBACK TO sp_submit_application;
    p_application_id := NULL;
    RAISE_APPLICATION_ERROR(-20541, 'Application input exceeds a supported column size.');
  WHEN OTHERS THEN
    ROLLBACK TO sp_submit_application;
    p_application_id := NULL;
    RAISE;
END;
/
