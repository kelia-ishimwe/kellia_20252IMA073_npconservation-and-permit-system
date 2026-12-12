-- National Parks Conservation and Permit System - Phase VI compound trigger
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Enforces once per statement and records affected-row count after bulk DML.
CREATE OR REPLACE TRIGGER trg_p6_application_guard
FOR INSERT OR UPDATE OR DELETE ON permit_application
COMPOUND TRIGGER
  v_audit_id npc_phase6_audit_log.audit_id%TYPE;
  v_rows_affected PLS_INTEGER := 0;

  BEFORE STATEMENT IS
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
      'PERMIT_APPLICATION', v_operation, v_audit_id
    );
  END BEFORE STATEMENT;

  AFTER EACH ROW IS
  BEGIN
    v_rows_affected := v_rows_affected + 1;
  END AFTER EACH ROW;

  AFTER STATEMENT IS
  BEGIN
    npc_phase6_policy_pkg.complete_statement(v_audit_id, v_rows_affected);
  END AFTER STATEMENT;
END trg_p6_application_guard;
/
