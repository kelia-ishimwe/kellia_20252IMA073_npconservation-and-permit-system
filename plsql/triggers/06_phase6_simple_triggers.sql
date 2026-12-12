-- National Parks Conservation and Permit System - Phase VI simple guards
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Statement-level guards cover employee-facing tables other than permit_application.
CREATE OR REPLACE TRIGGER trg_p6_visitor_guard
BEFORE INSERT OR UPDATE OR DELETE ON visitor
DECLARE
  v_audit_id npc_phase6_audit_log.audit_id%TYPE;
  v_operation VARCHAR2(10);
BEGIN
  IF INSERTING THEN
    v_operation := 'INSERT';
  ELSIF UPDATING THEN
    v_operation := 'UPDATE';
  ELSE
    v_operation := 'DELETE';
  END IF;
  npc_phase6_policy_pkg.guard_statement(
    'VISITOR', v_operation, v_audit_id
  );
END;
/

CREATE OR REPLACE TRIGGER trg_p6_permit_guard
BEFORE INSERT OR UPDATE OR DELETE ON permit
DECLARE
  v_audit_id npc_phase6_audit_log.audit_id%TYPE;
  v_operation VARCHAR2(10);
BEGIN
  IF INSERTING THEN
    v_operation := 'INSERT';
  ELSIF UPDATING THEN
    v_operation := 'UPDATE';
  ELSE
    v_operation := 'DELETE';
  END IF;
  npc_phase6_policy_pkg.guard_statement(
    'PERMIT', v_operation, v_audit_id
  );
END;
/

CREATE OR REPLACE TRIGGER trg_p6_payment_guard
BEFORE INSERT OR UPDATE OR DELETE ON payment
DECLARE
  v_audit_id npc_phase6_audit_log.audit_id%TYPE;
  v_operation VARCHAR2(10);
BEGIN
  IF INSERTING THEN
    v_operation := 'INSERT';
  ELSIF UPDATING THEN
    v_operation := 'UPDATE';
  ELSE
    v_operation := 'DELETE';
  END IF;
  npc_phase6_policy_pkg.guard_statement(
    'PAYMENT', v_operation, v_audit_id
  );
END;
/

CREATE OR REPLACE TRIGGER trg_p6_park_entry_guard
BEFORE INSERT OR UPDATE OR DELETE ON park_entry
DECLARE
  v_audit_id npc_phase6_audit_log.audit_id%TYPE;
  v_operation VARCHAR2(10);
BEGIN
  IF INSERTING THEN
    v_operation := 'INSERT';
  ELSIF UPDATING THEN
    v_operation := 'UPDATE';
  ELSE
    v_operation := 'DELETE';
  END IF;
  npc_phase6_policy_pkg.guard_statement(
    'PARK_ENTRY', v_operation, v_audit_id
  );
END;
/

CREATE OR REPLACE TRIGGER trg_p6_incident_guard
BEFORE INSERT OR UPDATE OR DELETE ON conservation_incident
DECLARE
  v_audit_id npc_phase6_audit_log.audit_id%TYPE;
  v_operation VARCHAR2(10);
BEGIN
  IF INSERTING THEN
    v_operation := 'INSERT';
  ELSIF UPDATING THEN
    v_operation := 'UPDATE';
  ELSE
    v_operation := 'DELETE';
  END IF;
  npc_phase6_policy_pkg.guard_statement(
    'CONSERVATION_INCIDENT', v_operation, v_audit_id
  );
END;
/

CREATE OR REPLACE TRIGGER trg_p6_observation_guard
BEFORE INSERT OR UPDATE OR DELETE ON conservation_observation
DECLARE
  v_audit_id npc_phase6_audit_log.audit_id%TYPE;
  v_operation VARCHAR2(10);
BEGIN
  IF INSERTING THEN
    v_operation := 'INSERT';
  ELSIF UPDATING THEN
    v_operation := 'UPDATE';
  ELSE
    v_operation := 'DELETE';
  END IF;
  npc_phase6_policy_pkg.guard_statement(
    'CONSERVATION_OBSERVATION', v_operation, v_audit_id
  );
END;
/
