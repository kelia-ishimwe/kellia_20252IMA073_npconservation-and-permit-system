-- National Parks Conservation and Permit System - Phase IV delete-rule tests
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- All fixture rows are rolled back; no project data is removed.

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SET DEFINE OFF

PROMPT === CONNECTED PDB ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

DECLARE
  e_parent_delete_restricted EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_parent_delete_restricted, -2292);
  v_park_id NUMBER;
  v_permit_type_id NUMBER;
  v_nisr_source_id NUMBER;
  v_gbif_source_id NUMBER;
  v_location_id NUMBER;
  v_occurrence_id NUMBER;
  v_remaining NUMBER;
  v_location_after_delete NUMBER;
  v_test_park_id NUMBER;
  v_delete_rejected BOOLEAN := FALSE;
BEGIN
  SAVEPOINT phase4_delete_rule_fixtures;

  SELECT permit_type_id INTO v_permit_type_id
  FROM permit_type
  WHERE ROWNUM = 1;

  INSERT INTO park (park_name, district)
  VALUES ('PHASE4_TEST_CASCADE_PARK', 'TEST ONLY')
  RETURNING park_id INTO v_park_id;

  INSERT INTO park_capacity (park_id, permit_type_id, capacity_date, max_visitors)
  VALUES (v_park_id, v_permit_type_id, DATE '2099-12-30', 1);

  DELETE FROM park WHERE park_id = v_park_id;
  SELECT COUNT(*) INTO v_remaining
  FROM park_capacity WHERE park_id = v_park_id;

  IF v_remaining <> 0 THEN
    RAISE_APPLICATION_ERROR(-20401, 'ON DELETE CASCADE did not remove dependent capacity.');
  END IF;
  DBMS_OUTPUT.PUT_LINE('PASS ON DELETE CASCADE: park capacity rows after parent delete=' || v_remaining);

  SELECT source_id INTO v_gbif_source_id
  FROM data_source
  WHERE source_url LIKE 'https://doi.org/%'
    AND ROWNUM = 1;

  INSERT INTO location (location_fingerprint, locality, decimal_latitude, decimal_longitude)
  VALUES ('PHASE4_TEST_LOCATION_KEY', 'TEST ONLY', 0, 0)
  RETURNING location_id INTO v_location_id;

  INSERT INTO occurrence (gbif_id, source_id, location_id, country_code, license)
  VALUES ('PHASE4-TEST-LOCATION-ROW', v_gbif_source_id, v_location_id, 'RW', 'TEST ONLY')
  RETURNING occurrence_id INTO v_occurrence_id;

  DELETE FROM location WHERE location_id = v_location_id;
  SELECT location_id INTO v_location_after_delete
  FROM occurrence WHERE occurrence_id = v_occurrence_id;

  IF v_location_after_delete IS NOT NULL THEN
    RAISE_APPLICATION_ERROR(-20402, 'ON DELETE SET NULL did not clear the optional location FK.');
  END IF;
  DBMS_OUTPUT.PUT_LINE('PASS ON DELETE SET NULL: occurrence retained with LOCATION_ID=NULL.');

  SELECT source_id INTO v_nisr_source_id
  FROM data_source
  WHERE source_url LIKE 'https://statistics.gov.rw/%'
    AND ROWNUM = 1;

  INSERT INTO park (park_name, district)
  VALUES ('PHASE4_TEST_NO_ACTION_PARK', 'TEST ONLY')
  RETURNING park_id INTO v_test_park_id;

  INSERT INTO annual_park_visit (park_id, visit_year, visitor_count, source_id)
  VALUES (v_test_park_id, 2099, 0, v_nisr_source_id);

  BEGIN
    DELETE FROM park WHERE park_id = v_test_park_id;
  EXCEPTION
    WHEN e_parent_delete_restricted THEN
      v_delete_rejected := TRUE;
      DBMS_OUTPUT.PUT_LINE('PASS NO ACTION: parent delete rejected while annual history exists: ' || SQLERRM);
  END;

  IF NOT v_delete_rejected THEN
    RAISE_APPLICATION_ERROR(-20403, 'NO ACTION test unexpectedly deleted a referenced parent.');
  END IF;

  ROLLBACK TO phase4_delete_rule_fixtures;
  DBMS_OUTPUT.PUT_LINE('All temporary delete-rule fixtures rolled back.');
END;
/

ROLLBACK;
PROMPT === DELETE RULE TESTS COMPLETE ===
