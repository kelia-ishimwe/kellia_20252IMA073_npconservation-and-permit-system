-- National Parks Conservation and Permit System - Phase V function
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Return configured capacity less approved groups for one park/type/date.
CREATE OR REPLACE FUNCTION fn_remaining_capacity (
  p_park_id IN park_capacity.park_id%TYPE,
  p_permit_type_id IN park_capacity.permit_type_id%TYPE,
  p_visit_date IN park_capacity.capacity_date%TYPE
) RETURN NUMBER
IS
  v_max_visitors park_capacity.max_visitors%TYPE;
  v_reserved_visitors NUMBER;
BEGIN
  IF p_park_id IS NULL OR p_permit_type_id IS NULL OR p_visit_date IS NULL THEN
    RAISE_APPLICATION_ERROR(-20501, 'Park, permit type and visit date are required.');
  END IF;

  SELECT pc.max_visitors
    INTO v_max_visitors
    FROM park_capacity pc
   WHERE pc.park_id = p_park_id
     AND pc.permit_type_id = p_permit_type_id
     AND pc.capacity_date = TRUNC(p_visit_date);

  SELECT NVL(SUM(a.group_size), 0)
    INTO v_reserved_visitors
    FROM permit_application a
   WHERE a.park_id = p_park_id
     AND a.permit_type_id = p_permit_type_id
     AND a.visit_date = TRUNC(p_visit_date)
     AND a.application_status = 'APPROVED';

  RETURN GREATEST(v_max_visitors - v_reserved_visitors, 0);
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(
      -20502,
      'Capacity is not configured for the selected park, permit type and date.'
    );
  WHEN VALUE_ERROR THEN
    RAISE_APPLICATION_ERROR(-20501, 'Capacity inputs are outside the supported range.');
END;
/
