-- National Parks Conservation and Permit System - Phase IV views
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET DEFINE OFF

CREATE OR REPLACE VIEW vw_permit_reporting AS
SELECT a.application_id,
       v.display_name AS applicant_name,
       p.park_name,
       pt.type_name AS permit_type,
       a.visit_date,
       a.group_size,
       a.application_status,
       pm.permit_code,
       pm.permit_status,
       py.payment_status,
       py.amount AS payment_amount
FROM permit_application a
JOIN visitor v ON v.visitor_id = a.visitor_id
JOIN park p ON p.park_id = a.park_id
JOIN permit_type pt ON pt.permit_type_id = a.permit_type_id
LEFT JOIN permit pm ON pm.application_id = a.application_id
LEFT JOIN payment py ON py.permit_id = pm.permit_id;

CREATE OR REPLACE VIEW vw_annual_visit_summary AS
SELECT p.park_id,
       p.park_name,
       a.visit_year,
       SUM(a.visitor_count) AS annual_visitors,
       COUNT(*) AS source_rows
FROM park p
JOIN annual_park_visit a ON a.park_id = p.park_id
GROUP BY p.park_id, p.park_name, a.visit_year;

-- Power BI application aggregate: expose counts, not visitor-level identity.
CREATE OR REPLACE VIEW vw_powerbi_application_summary AS
SELECT p.park_name,
       a.application_status,
       TRUNC(a.submitted_at) AS submitted_date,
       COUNT(*) AS application_count,
       SUM(a.group_size) AS visitor_count
FROM permit_application a
JOIN park p ON p.park_id = a.park_id
GROUP BY p.park_name, a.application_status, TRUNC(a.submitted_at);

CREATE OR REPLACE VIEW vw_occurrence_catalog AS
SELECT o.gbif_id,
       t.scientific_name,
       t.taxon_rank,
       o.event_date,
       o.event_year,
       o.basis_of_record,
       o.country_code,
       l.locality,
       l.decimal_latitude,
       l.decimal_longitude,
       l.coordinate_uncertainty_m,
       o.dataset_name,
       o.license
FROM occurrence o
LEFT JOIN taxon t ON t.taxon_id = o.taxon_id
LEFT JOIN location l ON l.location_id = o.location_id;

CREATE OR REPLACE VIEW vw_park_directory AS
SELECT park_id, park_name, district, status
FROM park
WITH READ ONLY;

PROMPT === PHASE IV VIEWS CREATED ===
