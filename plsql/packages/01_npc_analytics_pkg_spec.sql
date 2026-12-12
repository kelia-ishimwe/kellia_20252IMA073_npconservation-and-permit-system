-- National Parks Conservation and Permit System - Phase V package specification
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Public API for park-visit totals and batched capacity reporting.
CREATE OR REPLACE PACKAGE npc_analytics_pkg AS
  FUNCTION annual_visit_total (
    p_park_id IN park.park_id%TYPE,
    p_from_year IN annual_park_visit.visit_year%TYPE,
    p_to_year IN annual_park_visit.visit_year%TYPE
  ) RETURN NUMBER;

  PROCEDURE report_capacity (
    p_capacity_date IN park_capacity.capacity_date%TYPE
  );

  -- Bulk-creates the missing daily capacity rows for every active park and permit type
  -- (BULK COLLECT from a cursor, then FORALL INSERT). Does not COMMIT: the caller decides.
  PROCEDURE open_capacity_window (
    p_start_date IN park_capacity.capacity_date%TYPE,
    p_days IN PLS_INTEGER,
    p_max_visitors IN park_capacity.max_visitors%TYPE,
    p_rows_added OUT PLS_INTEGER
  );
END npc_analytics_pkg;
/
