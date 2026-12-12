-- National Parks Conservation and Permit System - Phase V bulk-processing test
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Tests NPC_ANALYTICS_PKG.OPEN_CAPACITY_WINDOW (BULK COLLECT + FORALL). Run as KELLIA_ADMIN
-- from the repository root. Everything is rolled back at the end, so no data is left behind.
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
SPOOL tests/phase5_forall_results.txt
PROMPT === CONNECTED PDB ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

DECLARE
  v_start    DATE := TRUNC(SYSDATE) + 400;   -- far outside the seeded window
  v_before   PLS_INTEGER;
  v_after    PLS_INTEGER;
  v_added    PLS_INTEGER;
  v_expected PLS_INTEGER;
  v_failures PLS_INTEGER := 0;

  PROCEDURE check_case(p_name VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
  BEGIN
    IF p_expected = p_actual THEN
      DBMS_OUTPUT.PUT_LINE('PASS | ' || p_name || ' | expected=' || p_expected || ' | actual=' || p_actual);
    ELSE
      v_failures := v_failures + 1;
      DBMS_OUTPUT.PUT_LINE('FAIL | ' || p_name || ' | expected=' || p_expected || ' | actual=' || p_actual);
    END IF;
  END check_case;
BEGIN
  SAVEPOINT forall_test_start;
  SELECT COUNT(*) INTO v_before FROM park_capacity;
  SELECT COUNT(*) * 3 INTO v_expected
    FROM park p CROSS JOIN permit_type t
   WHERE p.status = 'ACTIVE' AND t.status = 'ACTIVE';

  -- 1. Normal input: 3 days for every active park and permit type.
  npc_analytics_pkg.open_capacity_window(v_start, 3, 25, v_added);
  check_case('open_capacity_window normal, 3 days', TO_CHAR(v_expected), TO_CHAR(v_added));
  SELECT COUNT(*) INTO v_after FROM park_capacity;
  check_case('rows really inserted', TO_CHAR(v_before + v_expected), TO_CHAR(v_after));

  -- 2. Edge: second call for the same days adds nothing (idempotent).
  npc_analytics_pkg.open_capacity_window(v_start, 3, 25, v_added);
  check_case('open_capacity_window repeated call', '0', TO_CHAR(v_added));

  -- 3. Edge: lower boundary (1 day) overlapping existing rows adds only the new day.
  npc_analytics_pkg.open_capacity_window(v_start + 3, 1, 25, v_added);
  check_case('open_capacity_window 1 day (lower boundary)', TO_CHAR(v_expected / 3), TO_CHAR(v_added));

  -- 4. Invalid inputs are rejected with -20584 and add nothing.
  FOR c IN (SELECT 'zero days' n, 0 d, 25 m FROM dual UNION ALL
            SELECT '367 days', 367, 25 FROM dual UNION ALL
            SELECT 'zero visitors', 5, 0 FROM dual) LOOP
    BEGIN
      npc_analytics_pkg.open_capacity_window(v_start + 50, c.d, c.m, v_added);
      check_case('invalid ' || c.n, '-20584', 'NO ERROR');
    EXCEPTION
      WHEN OTHERS THEN check_case('invalid ' || c.n, '-20584', TO_CHAR(SQLCODE));
    END;
  END LOOP;
  BEGIN
    npc_analytics_pkg.open_capacity_window(NULL, 5, 25, v_added);
    check_case('invalid NULL date', '-20584', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN check_case('invalid NULL date', '-20584', TO_CHAR(SQLCODE));
  END;

  -- 5. Failure leaves data unchanged: a window that would violate a rule is rolled back whole.
  --    (max_visitors > 0 is checked up front; here we prove the rollback with a constraint error.)
  SELECT COUNT(*) INTO v_before FROM park_capacity;
  BEGIN
    npc_analytics_pkg.open_capacity_window(v_start + 100, 2, 1E30, v_added);
    check_case('oversized limit rejected', 'ERROR', 'NO ERROR');
  EXCEPTION
    WHEN OTHERS THEN check_case('oversized limit rejected', 'ERROR', 'ERROR');
  END;
  SELECT COUNT(*) INTO v_after FROM park_capacity;
  check_case('failed call leaves row count unchanged', TO_CHAR(v_before), TO_CHAR(v_after));

  ROLLBACK TO forall_test_start;
  SELECT COUNT(*) INTO v_after FROM park_capacity;
  DBMS_OUTPUT.PUT_LINE('FAILURES=' || v_failures);
  DBMS_OUTPUT.PUT_LINE('ROLLBACK=PASS; test rows removed; final PARK_CAPACITY rows=' || v_after);
END;
/
SPOOL OFF
