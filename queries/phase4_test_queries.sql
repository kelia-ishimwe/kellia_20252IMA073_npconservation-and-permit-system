-- National Parks Conservation and Permit System - Phase IV query evidence
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run in SQL*Plus or SQL Developer while connected to the project PDB.

SET PAGESIZE 100
SET LINESIZE 200

PROMPT === CONNECTED PDB ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

PROMPT === JOIN: OCCURRENCE, TAXON AND DATASET PROVENANCE ===
SELECT o.gbif_id,
       t.scientific_name,
       o.event_date,
       o.country_code,
       d.source_title,
       o.license
FROM occurrence o
JOIN taxon t ON t.taxon_id = o.taxon_id
JOIN data_source d ON d.source_id = o.source_id
WHERE ROWNUM <= 20
ORDER BY o.gbif_id;

PROMPT === GROUP BY: VISITS BY PARK AND YEAR ===
SELECT park_name, visit_year, annual_visitors, source_rows
FROM vw_annual_visit_summary
ORDER BY visit_year, park_name;

PROMPT === SUBQUERY: PARKS WITH ABOVE-AVERAGE TOTAL ANNUAL VISITS ===
SELECT p.park_name, SUM(a.visitor_count) total_visits
FROM park p
JOIN annual_park_visit a ON a.park_id = p.park_id
GROUP BY p.park_name
HAVING SUM(a.visitor_count) >
  (SELECT AVG(park_total)
   FROM (
     SELECT SUM(visitor_count) AS park_total
     FROM annual_park_visit
     GROUP BY park_id
   ))
ORDER BY total_visits DESC;

PROMPT === REPORTING VIEW ===
-- No real permit/application data was supplied; the view is correctly empty
-- until authorized operational records are available.
SELECT * FROM vw_permit_reporting
FETCH FIRST 20 ROWS ONLY;

PROMPT === OCCURRENCE CATALOG VIEW ===
SELECT * FROM vw_occurrence_catalog
FETCH FIRST 20 ROWS ONLY;

PROMPT === PROTECTED READ-ONLY VIEW ===
SELECT * FROM vw_park_directory
ORDER BY park_name;

PROMPT === GROUPED VISITOR SUMMARY VIEW ===
SELECT * FROM vw_annual_visit_summary
ORDER BY visit_year, park_name;
