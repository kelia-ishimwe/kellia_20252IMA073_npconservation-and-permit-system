-- National Parks Conservation and Permit System - Phase V analytics
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Four window-function questions over real annual park-visit aggregates.
SET PAGESIZE 100
SET LINESIZE 180
SPOOL tests/phase5_analytics_results.txt

PROMPT === CONNECTED PDB ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

-- Business question 1: How did each park's visits change from its previous reported year?
PROMPT === YEAR-OVER-YEAR CHANGE BY PARK ===
WITH annual AS (
  SELECT p.park_id, p.park_name, a.visit_year, SUM(a.visitor_count) annual_visitors
  FROM park p
  JOIN annual_park_visit a ON a.park_id = p.park_id
  GROUP BY p.park_id, p.park_name, a.visit_year
)
SELECT park_name,
       visit_year,
       annual_visitors,
       LAG(annual_visitors) OVER (
         PARTITION BY park_id ORDER BY visit_year
       ) previous_year_visitors,
       annual_visitors - LAG(annual_visitors) OVER (
         PARTITION BY park_id ORDER BY visit_year
       ) change_from_previous_year
FROM annual
ORDER BY park_name, visit_year;

-- Business question 2: Which parks rank highest in visitation in each reported year?
PROMPT === PARK VISITATION RANK WITHIN EACH YEAR ===
WITH annual AS (
  SELECT p.park_id, p.park_name, a.visit_year, SUM(a.visitor_count) annual_visitors
  FROM park p
  JOIN annual_park_visit a ON a.park_id = p.park_id
  GROUP BY p.park_id, p.park_name, a.visit_year
)
SELECT visit_year,
       park_name,
       annual_visitors,
       RANK() OVER (
         PARTITION BY visit_year ORDER BY annual_visitors DESC
       ) visitation_rank
FROM annual
ORDER BY visit_year, visitation_rank, park_name;

-- Business question 3: What is each park's cumulative reported visitation over time?
PROMPT === CUMULATIVE VISITS BY PARK ===
WITH annual AS (
  SELECT p.park_id, p.park_name, a.visit_year, SUM(a.visitor_count) annual_visitors
  FROM park p
  JOIN annual_park_visit a ON a.park_id = p.park_id
  GROUP BY p.park_id, p.park_name, a.visit_year
)
SELECT park_name,
       visit_year,
       annual_visitors,
       SUM(annual_visitors) OVER (
         PARTITION BY park_id
         ORDER BY visit_year
         ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) cumulative_visitors
FROM annual
ORDER BY park_name, visit_year;

-- Business question 4: What is the rolling three-year average for each park?
PROMPT === ROLLING THREE-REPORTED-YEAR AVERAGE ===
WITH annual AS (
  SELECT p.park_id, p.park_name, a.visit_year, SUM(a.visitor_count) annual_visitors
  FROM park p
  JOIN annual_park_visit a ON a.park_id = p.park_id
  GROUP BY p.park_id, p.park_name, a.visit_year
)
SELECT park_name,
       visit_year,
       annual_visitors,
       ROUND(AVG(annual_visitors) OVER (
         PARTITION BY park_id
         ORDER BY visit_year
         ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
       ), 2) rolling_three_year_average
FROM annual
ORDER BY park_name, visit_year;
SPOOL OFF
