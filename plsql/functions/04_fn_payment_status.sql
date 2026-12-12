-- National Parks Conservation and Permit System - Phase V function
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Return the latest payment status recorded for a permit code.
CREATE OR REPLACE FUNCTION fn_payment_status (
  p_permit_code IN permit.permit_code%TYPE
) RETURN VARCHAR2
IS
  v_permit_id permit.permit_id%TYPE;
  v_payment_status payment.payment_status%TYPE;
BEGIN
  IF p_permit_code IS NULL OR TRIM(p_permit_code) IS NULL THEN
    RAISE_APPLICATION_ERROR(-20531, 'Permit code is required to look up payment status.');
  END IF;

  BEGIN
    SELECT pm.permit_id
      INTO v_permit_id
      FROM permit pm
     WHERE UPPER(TRIM(pm.permit_code)) = UPPER(TRIM(p_permit_code));
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20532, 'No permit matches the supplied code.');
    WHEN TOO_MANY_ROWS THEN
      RAISE_APPLICATION_ERROR(-20532, 'The supplied permit code is ambiguous; contact an administrator.');
  END;

  BEGIN
    SELECT payment_status
      INTO v_payment_status
      FROM (
        SELECT py.payment_status
          FROM payment py
         WHERE py.permit_id = v_permit_id
         ORDER BY py.recorded_at DESC, py.payment_id DESC
      )
     WHERE ROWNUM = 1;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20532, 'No payment has been recorded for this permit.');
  END;

  RETURN v_payment_status;
EXCEPTION
  WHEN VALUE_ERROR THEN
    RAISE_APPLICATION_ERROR(-20531, 'Permit code input is invalid.');
END;
/
