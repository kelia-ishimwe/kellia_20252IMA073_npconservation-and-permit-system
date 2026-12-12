-- National Parks Conservation and Permit System - reporting queries
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Read-only queries on the reporting views. Run as KELLIA_ADMIN.
-- Dashboard cards
SELECT * FROM vw_dashboard_summary;

-- Applications by status
SELECT application_status, COUNT(*) application_count
FROM permit_application
GROUP BY application_status
ORDER BY application_status;

-- Historical annual visits by park
SELECT p.park_name, a.visit_year, a.visitor_count
FROM annual_park_visit a JOIN park p ON p.park_id = a.park_id
ORDER BY a.visit_year, p.park_name;

-- Capacity slots
SELECT * FROM vw_capacity_usage ORDER BY capacity_date, park_name;

-- Conservation records by park and status
SELECT p.park_name, c.incident_status, COUNT(*) record_count
FROM conservation_incident c JOIN park p ON p.park_id = c.park_id
GROUP BY p.park_name, c.incident_status
ORDER BY p.park_name, c.incident_status;

-- Audit history
SELECT audit_id, table_name, record_key, action_name, changed_by, action_at, details
FROM audit_log ORDER BY action_at DESC;
