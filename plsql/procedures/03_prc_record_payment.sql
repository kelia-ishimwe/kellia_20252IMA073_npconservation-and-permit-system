-- National Parks Conservation and Permit System - Phase V procedure
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Resolve a pending payment and return its normalized reference and ID.
CREATE OR REPLACE PROCEDURE prc_record_payment (
  p_permit_id IN payment.permit_id%TYPE,
  p_status IN payment.payment_status%TYPE,
  p_reference IN OUT payment.payment_reference%TYPE,
  p_payment_id OUT payment.payment_id%TYPE
)
IS
  v_payment_status payment.payment_status%TYPE;
BEGIN
  p_payment_id := NULL;
  SAVEPOINT sp_record_payment;

  IF p_permit_id IS NULL OR p_status IS NULL OR TRIM(p_status) IS NULL
     OR UPPER(TRIM(p_status)) NOT IN ('PAID', 'FAILED') THEN
    RAISE_APPLICATION_ERROR(-20561, 'A permit and a PAID or FAILED result are required.');
  END IF;

  p_reference := UPPER(NULLIF(TRIM(p_reference), ''));
  IF UPPER(TRIM(p_status)) = 'PAID' AND p_reference IS NULL THEN
    RAISE_APPLICATION_ERROR(-20561, 'A payment reference is required when marking payment PAID.');
  END IF;

  BEGIN
    SELECT py.payment_id, py.payment_status
      INTO p_payment_id, v_payment_status
      FROM payment py
     WHERE py.permit_id = p_permit_id
       FOR UPDATE;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20562, 'No payment exists for the selected permit.');
    WHEN TOO_MANY_ROWS THEN
      RAISE_APPLICATION_ERROR(-20562, 'More than one payment exists; resolve the duplicate before updating.');
  END;

  IF v_payment_status <> 'PENDING' THEN
    RAISE_APPLICATION_ERROR(-20561, 'Only a PENDING payment can be marked PAID or FAILED.');
  END IF;

  UPDATE payment
     SET payment_status = UPPER(TRIM(p_status)),
         payment_reference = p_reference,
         recorded_at = SYSTIMESTAMP
   WHERE payment_id = p_payment_id;
EXCEPTION
  WHEN DUP_VAL_ON_INDEX THEN
    ROLLBACK TO sp_record_payment;
    p_payment_id := NULL;
    RAISE_APPLICATION_ERROR(-20563, 'This payment reference is already in use.');
  WHEN VALUE_ERROR THEN
    ROLLBACK TO sp_record_payment;
    p_payment_id := NULL;
    RAISE_APPLICATION_ERROR(-20561, 'Payment input exceeds a supported column size.');
  WHEN OTHERS THEN
    ROLLBACK TO sp_record_payment;
    p_payment_id := NULL;
    RAISE;
END;
/
