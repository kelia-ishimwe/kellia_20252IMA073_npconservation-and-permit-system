-- National Parks Conservation and Permit System - Phase VI policy package
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Employee roles receive no EXECUTE privilege on this administrative package.
CREATE OR REPLACE PACKAGE npc_phase6_policy_pkg AS
  PROCEDURE guard_statement (
    p_table_name IN VARCHAR2,
    p_operation IN VARCHAR2,
    p_audit_id OUT npc_phase6_audit_log.audit_id%TYPE
  );

  PROCEDURE complete_statement (
    p_audit_id IN npc_phase6_audit_log.audit_id%TYPE,
    p_rows_affected IN PLS_INTEGER
  );

  PROCEDURE set_test_date (p_date IN DATE);
  PROCEDURE clear_test_date;
END npc_phase6_policy_pkg;
/
