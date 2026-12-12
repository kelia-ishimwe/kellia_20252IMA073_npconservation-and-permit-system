-- National Parks Conservation and Permit System - Phase V procedure
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Record entry only for an active, paid permit valid on the current date.
CREATE OR REPLACE PROCEDURE prc_verify_entry (
  p_permit_code IN permit.permit_code%TYPE,
  p_verified_by IN park_entry.verified_by%TYPE,
  p_entry_id OUT park_entry.entry_id%TYPE
)
IS
  v_permit_id permit.permit_id%TYPE;
  v_valid_on permit.valid_on%TYPE;
  v_permit_status permit.permit_status%TYPE;
  v_payment_status payment.payment_status%TYPE;
BEGIN
  p_entry_id := NULL;
  SAVEPOINT sp_verify_entry;

  IF p_permit_code IS NULL OR TRIM(p_permit_code) IS NULL
     OR p_verified_by IS NULL OR TRIM(p_verified_by) IS NULL
     OR LENGTH(p_verified_by) > 128 THEN
    RAISE_APPLICATION_ERROR(-20571, 'Permit code and entry officer are required.');
  END IF;

  BEGIN
    SELECT pm.permit_id, pm.valid_on, pm.permit_status
      INTO v_permit_id, v_valid_on, v_permit_status
      FROM permit pm
     WHERE UPPER(TRIM(pm.permit_code)) = UPPER(TRIM(p_permit_code))
       FOR UPDATE;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20572, 'No permit matches the supplied code.');
    WHEN TOO_MANY_ROWS THEN
      RAISE_APPLICATION_ERROR(-20572, 'The supplied permit code is ambiguous; contact an administrator.');
  END;

  IF v_permit_status = 'USED' THEN
    RAISE_APPLICATION_ERROR(-20575, 'Entry has already been recorded for this permit.');
  END IF;
  IF v_permit_status <> 'ACTIVE' OR TRUNC(v_valid_on) <> TRUNC(SYSDATE) THEN
    RAISE_APPLICATION_ERROR(-20573, 'Permit is not active and valid for today.');
  END IF;

  BEGIN
    v_payment_status := fn_payment_status(p_permit_code);
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20532 THEN
        RAISE_APPLICATION_ERROR(-20574, 'A recorded payment is required before entry.');
      END IF;
      RAISE;
  END;
  IF v_payment_status <> 'PAID' THEN
    RAISE_APPLICATION_ERROR(-20574, 'Payment must be PAID before entry.');
  END IF;

  INSERT INTO park_entry (permit_id, verified_by)
  VALUES (v_permit_id, TRIM(p_verified_by))
  RETURNING entry_id INTO p_entry_id;

  UPDATE permit
     SET permit_status = 'USED'
   WHERE permit_id = v_permit_id;
EXCEPTION
  WHEN DUP_VAL_ON_INDEX THEN
    ROLLBACK TO sp_verify_entry;
    p_entry_id := NULL;
    RAISE_APPLICATION_ERROR(-20575, 'Entry has already been recorded for this permit.');
  WHEN VALUE_ERROR THEN
    ROLLBACK TO sp_verify_entry;
    p_entry_id := NULL;
    RAISE_APPLICATION_ERROR(-20571, 'Entry verification input exceeds a supported column size.');
  WHEN OTHERS THEN
    ROLLBACK TO sp_verify_entry;
    p_entry_id := NULL;
    RAISE;
END;
/
