-- National Parks Conservation and Permit System - Phase V package body
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Private capacity arithmetic is shared only inside this reporting package.
CREATE OR REPLACE PACKAGE BODY npc_analytics_pkg AS
  c_batch_size CONSTANT PLS_INTEGER := 100;

  TYPE t_capacity_row IS RECORD (
    park_name park.park_name%TYPE,
    permit_type_name permit_type.type_name%TYPE,
    max_visitors park_capacity.max_visitors%TYPE,
    approved_visitors NUMBER
  );
  TYPE t_capacity_batch IS TABLE OF t_capacity_row;

  CURSOR c_capacity(p_date DATE) IS
    SELECT p.park_name,
           pt.type_name,
           pc.max_visitors,
           NVL(SUM(
             CASE
               WHEN a.application_status = 'APPROVED' THEN a.group_size
               ELSE 0
             END
           ), 0) AS approved_visitors
      FROM park_capacity pc
      JOIN park p ON p.park_id = pc.park_id
      JOIN permit_type pt ON pt.permit_type_id = pc.permit_type_id
      LEFT JOIN permit_application a
        ON a.park_id = pc.park_id
       AND a.permit_type_id = pc.permit_type_id
       AND a.visit_date = pc.capacity_date
     WHERE pc.capacity_date = p_date
     GROUP BY p.park_name, pt.type_name, pc.max_visitors
     ORDER BY p.park_name, pt.type_name;

  FUNCTION remaining_after_reservations (
    p_max_visitors IN park_capacity.max_visitors%TYPE,
    p_approved_visitors IN NUMBER
  ) RETURN NUMBER
  IS
  BEGIN
    RETURN GREATEST(p_max_visitors - p_approved_visitors, 0);
  EXCEPTION
    WHEN VALUE_ERROR THEN
      RAISE_APPLICATION_ERROR(-20582, 'Capacity report values are outside the supported range.');
    WHEN OTHERS THEN
      RAISE;
  END remaining_after_reservations;

  FUNCTION annual_visit_total (
    p_park_id IN park.park_id%TYPE,
    p_from_year IN annual_park_visit.visit_year%TYPE,
    p_to_year IN annual_park_visit.visit_year%TYPE
  ) RETURN NUMBER
  IS
    v_existing_park_id park.park_id%TYPE;
    v_total NUMBER;
  BEGIN
    IF p_park_id IS NULL OR p_from_year IS NULL OR p_to_year IS NULL
       OR p_from_year > p_to_year THEN
      RAISE_APPLICATION_ERROR(-20581, 'Park and an ordered inclusive year range are required.');
    END IF;

    BEGIN
      SELECT p.park_id
        INTO v_existing_park_id
        FROM park p
       WHERE p.park_id = p_park_id;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20581, 'The selected park does not exist.');
    END;

    SELECT NVL(SUM(a.visitor_count), 0)
      INTO v_total
      FROM annual_park_visit a
     WHERE a.park_id = p_park_id
       AND a.visit_year BETWEEN p_from_year AND p_to_year;

    RETURN v_total;
  EXCEPTION
    WHEN VALUE_ERROR THEN
      RAISE_APPLICATION_ERROR(-20581, 'Year range input is invalid.');
    WHEN OTHERS THEN
      RAISE;
  END annual_visit_total;

  PROCEDURE report_capacity (
    p_capacity_date IN park_capacity.capacity_date%TYPE
  )
  IS
    v_batch t_capacity_batch;
    v_rows_reported PLS_INTEGER := 0;
  BEGIN
    IF p_capacity_date IS NULL THEN
      RAISE_APPLICATION_ERROR(-20582, 'A capacity date is required.');
    END IF;

    OPEN c_capacity(TRUNC(p_capacity_date));
    LOOP
      FETCH c_capacity BULK COLLECT INTO v_batch LIMIT c_batch_size;
      EXIT WHEN v_batch.COUNT = 0;

      FOR i IN 1 .. v_batch.COUNT LOOP
        v_rows_reported := v_rows_reported + 1;
        DBMS_OUTPUT.PUT_LINE(
          v_batch(i).park_name || ' / ' || v_batch(i).permit_type_name ||
          ': max=' || v_batch(i).max_visitors ||
          ', approved=' || v_batch(i).approved_visitors ||
          ', remaining=' || remaining_after_reservations(
            v_batch(i).max_visitors,
            v_batch(i).approved_visitors
          )
        );
      END LOOP;
    END LOOP;
    CLOSE c_capacity;

    IF v_rows_reported = 0 THEN
      RAISE_APPLICATION_ERROR(-20583, 'No capacity slots are configured for this date.');
    END IF;
  EXCEPTION
    WHEN VALUE_ERROR THEN
      IF c_capacity%ISOPEN THEN
        CLOSE c_capacity;
      END IF;
      RAISE_APPLICATION_ERROR(-20582, 'Capacity date or report value is invalid.');
    WHEN OTHERS THEN
      IF c_capacity%ISOPEN THEN
        CLOSE c_capacity;
      END IF;
      RAISE;
  END report_capacity;

  PROCEDURE open_capacity_window (
    p_start_date IN park_capacity.capacity_date%TYPE,
    p_days IN PLS_INTEGER,
    p_max_visitors IN park_capacity.max_visitors%TYPE,
    p_rows_added OUT PLS_INTEGER
  )
  IS
    TYPE t_id_tab   IS TABLE OF park_capacity.park_id%TYPE;
    TYPE t_type_tab IS TABLE OF park_capacity.permit_type_id%TYPE;
    TYPE t_date_tab IS TABLE OF park_capacity.capacity_date%TYPE;
    v_parks t_id_tab;
    v_types t_type_tab;
    v_dates t_date_tab;

    CURSOR c_missing(p_start DATE, p_n PLS_INTEGER) IS
      SELECT p.park_id, t.permit_type_id, p_start + d.n - 1
        FROM park p
        CROSS JOIN permit_type t
        CROSS JOIN (SELECT LEVEL AS n FROM dual CONNECT BY LEVEL <= p_n) d
       WHERE p.status = 'ACTIVE'
         AND t.status = 'ACTIVE'
         AND NOT EXISTS (SELECT 1
                           FROM park_capacity c
                          WHERE c.park_id = p.park_id
                            AND c.permit_type_id = t.permit_type_id
                            AND c.capacity_date = p_start + d.n - 1);
  BEGIN
    p_rows_added := 0;
    SAVEPOINT sp_open_capacity_window;

    IF p_start_date IS NULL OR p_days IS NULL OR p_days NOT BETWEEN 1 AND 366
       OR p_max_visitors IS NULL OR p_max_visitors < 1 THEN
      RAISE_APPLICATION_ERROR(-20584,
        'A start date, 1 to 366 days and a positive visitor limit are required.');
    END IF;

    OPEN c_missing(TRUNC(p_start_date), p_days);
    LOOP
      FETCH c_missing BULK COLLECT INTO v_parks, v_types, v_dates LIMIT c_batch_size;
      EXIT WHEN v_parks.COUNT = 0;

      FORALL i IN 1 .. v_parks.COUNT
        INSERT INTO park_capacity (park_id, permit_type_id, capacity_date, max_visitors)
        VALUES (v_parks(i), v_types(i), v_dates(i), p_max_visitors);

      p_rows_added := p_rows_added + SQL%ROWCOUNT;
    END LOOP;
    CLOSE c_missing;
  EXCEPTION
    WHEN OTHERS THEN
      IF c_missing%ISOPEN THEN
        CLOSE c_missing;
      END IF;
      ROLLBACK TO sp_open_capacity_window;
      p_rows_added := 0;
      IF SQLCODE = -20584 THEN
        RAISE;
      ELSE
        RAISE_APPLICATION_ERROR(-20585,
          'Capacity window could not be created; no rows were added. ' || SQLERRM);
      END IF;
  END open_capacity_window;
END npc_analytics_pkg;
/
