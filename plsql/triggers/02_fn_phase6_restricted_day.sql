-- National Parks Conservation and Permit System - Phase VI policy function
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Returns Y when a date is a Monday-Friday weekday or a stored public holiday.
CREATE OR REPLACE FUNCTION fn_phase6_restricted_day (
  p_date IN DATE DEFAULT TRUNC(SYSDATE)
) RETURN VARCHAR2
IS
  v_date DATE;
  v_holiday_count PLS_INTEGER;
BEGIN
  IF p_date IS NULL THEN
    RAISE_APPLICATION_ERROR(-20611, 'A policy date is required.');
  END IF;

  v_date := TRUNC(p_date);
  IF v_date - TRUNC(v_date, 'IW') BETWEEN 0 AND 4 THEN
    RETURN 'Y';
  END IF;

  SELECT COUNT(*)
    INTO v_holiday_count
    FROM holidays h
   WHERE h.holiday_date = v_date;

  RETURN CASE WHEN v_holiday_count > 0 THEN 'Y' ELSE 'N' END;
EXCEPTION
  WHEN VALUE_ERROR THEN
    RAISE_APPLICATION_ERROR(-20611, 'The policy date is invalid.');
  WHEN OTHERS THEN
    RAISE;
END fn_phase6_restricted_day;
/
