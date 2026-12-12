-- National Parks Conservation and Permit System - Phase V function
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Look up the current fee from the authoritative permit-type row.
CREATE OR REPLACE FUNCTION fn_permit_fee (
  p_permit_type_id IN permit_type.permit_type_id%TYPE
) RETURN NUMBER
IS
  v_fee permit_type.fee_amount%TYPE;
  v_status permit_type.status%TYPE;
BEGIN
  IF p_permit_type_id IS NULL THEN
    RAISE_APPLICATION_ERROR(-20511, 'Permit type is required to look up a fee.');
  END IF;

  BEGIN
    SELECT pt.fee_amount, pt.status
      INTO v_fee, v_status
      FROM permit_type pt
     WHERE pt.permit_type_id = p_permit_type_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20512, 'The selected permit type does not exist.');
  END;

  IF v_status <> 'ACTIVE' THEN
    RAISE_APPLICATION_ERROR(-20512, 'The selected permit type is inactive.');
  END IF;

  RETURN v_fee;
EXCEPTION
  WHEN VALUE_ERROR THEN
    RAISE_APPLICATION_ERROR(-20511, 'Permit type input is invalid.');
END;
/
