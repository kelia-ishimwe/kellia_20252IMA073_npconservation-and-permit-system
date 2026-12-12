-- National Parks Conservation and Permit System - PL/SQL package specification
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
CREATE OR REPLACE PACKAGE npc_pkg AS
  FUNCTION remaining_capacity(
    p_park_id NUMBER, p_permit_type_id NUMBER, p_visit_date DATE
  ) RETURN NUMBER;

  PROCEDURE submit_application(
    p_display_name VARCHAR2, p_email VARCHAR2,
    p_park_id NUMBER, p_permit_type_id NUMBER,
    p_visit_date DATE, p_group_size NUMBER,
    p_application_id OUT NUMBER
  );

  PROCEDURE review_application(
    p_application_id NUMBER, p_decision VARCHAR2,
    p_reviewer VARCHAR2, p_note VARCHAR2 DEFAULT NULL
  );

  PROCEDURE record_payment(
    p_permit_id NUMBER, p_status VARCHAR2, p_reference VARCHAR2 DEFAULT NULL
  );

  PROCEDURE verify_entry(
    p_permit_code VARCHAR2, p_verified_by VARCHAR2
  );

  PROCEDURE record_incident(
    p_park_id NUMBER, p_category VARCHAR2, p_description VARCHAR2,
    p_reported_by NUMBER DEFAULT NULL
  );

  PROCEDURE park_summary(p_from_year NUMBER, p_to_year NUMBER);
END npc_pkg;
/
