-- National Parks Conservation and Permit System - January 2027 holiday data
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Owner: verify dates against the current official notice before running.
-- Cross-checked public calendars, accessed 2026-12-07:
-- https://www.timeanddate.com/holidays/rwanda/2027?hol=1
-- https://www.officeholidays.com/countries/rwanda/2027
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET DEFINE OFF
SET FEEDBACK ON

MERGE INTO holidays h
USING (
  SELECT DATE '2027-01-01' AS holiday_date,
         'New Year''s Day' AS holiday_name,
         'Rwanda' AS jurisdiction
    FROM dual
  UNION ALL
  SELECT DATE '2027-01-02',
         'Day After New Year''s Day',
         'Rwanda'
    FROM dual
  UNION ALL
  SELECT DATE '2027-01-04',
         'Day After New Year''s Day (observed)',
         'Rwanda'
    FROM dual
) src
ON (h.holiday_date = src.holiday_date)
WHEN NOT MATCHED THEN
  INSERT (holiday_date, holiday_name, jurisdiction, source_reference)
  VALUES (
    src.holiday_date,
    src.holiday_name,
    src.jurisdiction,
    'Timeanddate Rwanda 2027 and Office Holidays Rwanda 2027; accessed 2026-12-07'
  );

COMMIT;

PROMPT === UPCOMING-MONTH HOLIDAYS LOADED; VERIFY WITH THE HOLIDAY QUERY ===
