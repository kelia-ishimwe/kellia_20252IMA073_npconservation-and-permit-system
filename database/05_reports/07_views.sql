-- National Parks Conservation and Permit System - operational reporting views
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
CREATE OR REPLACE VIEW vw_application_status AS
SELECT a.application_id, v.display_name, p.park_name, t.type_name,
       a.visit_date, a.group_size, a.application_status, a.submitted_at,
       a.reviewed_at, a.reviewed_by
  FROM permit_application a
  JOIN visitor v ON v.visitor_id = a.visitor_id
  JOIN park p ON p.park_id = a.park_id
  JOIN permit_type t ON t.permit_type_id = a.permit_type_id;

CREATE OR REPLACE VIEW vw_permit_payment_status AS
SELECT pm.permit_id, pm.permit_code, pm.valid_on, pm.permit_status,
       a.application_id, v.display_name, p.park_name,
       py.amount, py.payment_status
  FROM permit pm
  JOIN permit_application a ON a.application_id = pm.application_id
  JOIN visitor v ON v.visitor_id = a.visitor_id
  JOIN park p ON p.park_id = a.park_id
  LEFT JOIN payment py ON py.permit_id = pm.permit_id;

CREATE OR REPLACE VIEW vw_capacity_usage AS
SELECT c.capacity_date, p.park_name, t.type_name, c.max_visitors,
       NVL(SUM(CASE WHEN a.application_status='APPROVED' THEN a.group_size ELSE 0 END),0) approved_visitors,
       c.max_visitors - NVL(SUM(CASE WHEN a.application_status='APPROVED' THEN a.group_size ELSE 0 END),0) remaining_visitors
  FROM park_capacity c
  JOIN park p ON p.park_id = c.park_id
  JOIN permit_type t ON t.permit_type_id = c.permit_type_id
  LEFT JOIN permit_application a
    ON a.park_id = c.park_id
   AND a.permit_type_id = c.permit_type_id
   AND a.visit_date = c.capacity_date
  GROUP BY c.capacity_date, p.park_name, t.type_name, c.max_visitors;

CREATE OR REPLACE VIEW vw_dashboard_summary AS
SELECT
 (SELECT COUNT(*) FROM permit_application) total_applications,
 (SELECT COUNT(*) FROM permit_application WHERE application_status='PENDING') pending_applications,
 (SELECT COUNT(*) FROM permit WHERE permit_status='ACTIVE') active_permits,
 (SELECT COUNT(*) FROM payment WHERE payment_status='PAID') paid_demo_payments,
 (SELECT COUNT(*) FROM conservation_incident WHERE incident_status <> 'RESOLVED') open_conservation_records
FROM dual;
