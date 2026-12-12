-- National Parks Conservation and Permit System - Phase V function
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Validate application inputs and return Y/N for available configured capacity.
CREATE OR REPLACE FUNCTION fn_application_eligible (
  p_park_id IN permit_application.park_id%TYPE,
  p_permit_type_id IN permit_application.permit_type_id%TYPE,
  p_visit_date IN permit_application.visit_date%TYPE,
  p_group_size IN permit_application.group_size%TYPE
) RETURN VARCHAR2
IS
  v_status park.status%TYPE;
  v_remaining NUMBER;
BEGIN
  IF p_park_id IS NULL OR p_permit_type_id IS NULL OR p_visit_date IS NULL
     OR p_group_size IS NULL
     OR p_group_size NOT BETWEEN 1 AND 50
     OR TRUNC(p_visit_date) < TRUNC(SYSDATE) THEN
    RAISE_APPLICATION_ERROR(
      -20521,
      'Application requires a valid park, permit type, non-past date and group size from 1 to 50.'
    );
  END IF;

  BEGIN
    SELECT p.status
      INTO v_status
      FROM park p
     WHERE p.park_id = p_park_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20522, 'The selected park does not exist.');
  END;

  IF v_status <> 'ACTIVE' THEN
    RAISE_APPLICATION_ERROR(-20522, 'The selected park is inactive.');
  END IF;

  BEGIN
    SELECT pt.status
      INTO v_status
      FROM permit_type pt
     WHERE pt.permit_type_id = p_permit_type_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20522, 'The selected permit type does not exist.');
  END;

  IF v_status <> 'ACTIVE' THEN
    RAISE_APPLICATION_ERROR(-20522, 'The selected permit type is inactive.');
  END IF;

  v_remaining := fn_remaining_capacity(
    p_park_id,
    p_permit_type_id,
    TRUNC(p_visit_date)
  );

  IF v_remaining >= p_group_size THEN
    RETURN 'Y';
  END IF;
  RETURN 'N';
EXCEPTION
  WHEN VALUE_ERROR THEN
    RAISE_APPLICATION_ERROR(-20521, 'Application eligibility inputs are invalid.');
END;
/
