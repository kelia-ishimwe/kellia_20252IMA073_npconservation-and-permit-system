-- National Parks Conservation and Permit System - Phase IV constraint tests
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Each expected failure is caught and reported; unexpected success aborts.

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SET DEFINE OFF

PROMPT === CONNECTED PDB ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

DECLARE
  e_unique_violation EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_unique_violation, -1);
  e_not_null_violation EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_not_null_violation, -1400);
  e_check_violation EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_check_violation, -2290);
  e_fk_violation EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_fk_violation, -2291);
  v_read_only_rejected BOOLEAN := FALSE;
  v_park_id NUMBER;
  v_new_park_id NUMBER;
  v_park_name park.park_name%TYPE;
  v_new_park_status park.status%TYPE;
  v_permit_type_id permit_type.permit_type_id%TYPE;
BEGIN
  SELECT park_id, park_name INTO v_park_id, v_park_name
  FROM park
  WHERE ROWNUM = 1;

  BEGIN
    INSERT INTO park (park_id, park_name)
    VALUES (v_park_id, 'PHASE4_DUPLICATE_PRIMARY_KEY');
    RAISE_APPLICATION_ERROR(-20301, 'Primary-key test unexpectedly succeeded.');
  EXCEPTION
    WHEN e_unique_violation THEN
      DBMS_OUTPUT.PUT_LINE('PASS PK duplicate rejected: ' || SQLERRM);
  END;

  BEGIN
    INSERT INTO park (park_name)
    VALUES (v_park_name);
    RAISE_APPLICATION_ERROR(-20302, 'Unique-constraint test unexpectedly succeeded.');
  EXCEPTION
    WHEN e_unique_violation THEN
      DBMS_OUTPUT.PUT_LINE('PASS UQ duplicate rejected: ' || SQLERRM);
  END;

  BEGIN
    INSERT INTO park (park_name, status)
    VALUES ('PHASE4_INVALID_STATUS', 'INVALID');
    RAISE_APPLICATION_ERROR(-20303, 'Check-constraint test unexpectedly succeeded.');
  EXCEPTION
    WHEN e_check_violation THEN
      DBMS_OUTPUT.PUT_LINE('PASS CHECK invalid value rejected: ' || SQLERRM);
  END;

  BEGIN
    INSERT INTO park (park_name)
    VALUES (NULL);
    RAISE_APPLICATION_ERROR(-20304, 'NOT NULL test unexpectedly succeeded.');
  EXCEPTION
    WHEN e_not_null_violation THEN
      DBMS_OUTPUT.PUT_LINE('PASS NOT NULL missing value rejected: ' || SQLERRM);
  END;

  SELECT permit_type_id INTO v_permit_type_id
  FROM permit_type
  WHERE ROWNUM = 1;

  BEGIN
    INSERT INTO park_capacity (park_id, permit_type_id, capacity_date, max_visitors)
    VALUES (-999999999, v_permit_type_id, TRUNC(SYSDATE) + 365, 1);
    RAISE_APPLICATION_ERROR(-20305, 'Foreign-key test unexpectedly succeeded.');
  EXCEPTION
    WHEN e_fk_violation THEN
      DBMS_OUTPUT.PUT_LINE('PASS FK missing parent rejected: ' || SQLERRM);
  END;

  BEGIN
    INSERT INTO vw_park_directory (park_name)
    VALUES ('PHASE4_READ_ONLY_VIEW_TEST');
    RAISE_APPLICATION_ERROR(-20306, 'Read-only view test unexpectedly succeeded.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -42399 THEN
        v_read_only_rejected := TRUE;
        DBMS_OUTPUT.PUT_LINE('PASS WITH READ ONLY view rejected DML: ' || SQLERRM);
      ELSE
        RAISE;
      END IF;
  END;

  IF NOT v_read_only_rejected THEN
    RAISE_APPLICATION_ERROR(-20307, 'Expected Oracle read-only view rejection was not observed.');
  END IF;

  INSERT INTO park (park_name)
  VALUES ('PHASE4_DEFAULT_VALUE_TEST')
  RETURNING park_id INTO v_new_park_id;
  SELECT status INTO v_new_park_status
  FROM park
  WHERE park_id = v_new_park_id;
  IF v_new_park_status <> 'ACTIVE' THEN
    RAISE_APPLICATION_ERROR(-20308, 'Park status default was not applied.');
  END IF;
  DBMS_OUTPUT.PUT_LINE('PASS DEFAULT status applied: ' || v_new_park_status);
END;
/

ROLLBACK;
PROMPT === EXPECTED ORACLE CONSTRAINT ERRORS CAPTURED ===
