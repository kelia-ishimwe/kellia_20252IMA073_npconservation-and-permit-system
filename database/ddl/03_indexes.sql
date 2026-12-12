-- National Parks Conservation and Permit System - Phase IV indexes
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run once after 02_constraints.sql and after loading occurrence rows.
-- Do not rerun after completion; the CREATE INDEX statements are not idempotent.

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET DEFINE ON
SET PAGESIZE 100
SET LINESIZE 180

PROMPT === CONNECTED PDB ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

PROMPT === EXECUTION PLAN BEFORE THE TAXON/DATE INDEX ===
COLUMN selected_taxon NEW_VALUE selected_taxon NOPRINT
SELECT taxon_id AS selected_taxon
FROM (
  SELECT taxon_id, COUNT(*) AS occurrence_count
  FROM occurrence
  WHERE taxon_id IS NOT NULL
  GROUP BY taxon_id
  ORDER BY occurrence_count, taxon_id
)
WHERE ROWNUM = 1;
EXPLAIN PLAN SET STATEMENT_ID = 'PHASE4_BEFORE' FOR
SELECT o.gbif_id, o.event_date
FROM occurrence o
WHERE o.taxon_id = &selected_taxon
  AND o.event_date >= DATE '2020-01-01'
  AND o.event_date < DATE '2021-01-01';
SELECT plan_table_output
FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'PHASE4_BEFORE', 'BASIC +PREDICATE'));

CREATE INDEX idx_annual_park_visit_source_id
  ON annual_park_visit (source_id) TABLESPACE NPC_IDX;
CREATE INDEX idx_park_capacity_permit_type
  ON park_capacity (permit_type_id) TABLESPACE NPC_IDX;
CREATE INDEX idx_permit_application_visitor
  ON permit_application (visitor_id) TABLESPACE NPC_IDX;
CREATE INDEX idx_permit_application_permit_type
  ON permit_application (permit_type_id) TABLESPACE NPC_IDX;
CREATE INDEX idx_permit_application_park_date_status
  ON permit_application (park_id, visit_date, application_status) TABLESPACE NPC_IDX;
CREATE INDEX idx_payment_permit
  ON payment (permit_id) TABLESPACE NPC_IDX;
CREATE INDEX idx_incident_park_date
  ON conservation_incident (park_id, incident_date) TABLESPACE NPC_IDX;
CREATE INDEX idx_incident_reported_by
  ON conservation_incident (reported_by) TABLESPACE NPC_IDX;
CREATE INDEX idx_observation_park_date
  ON conservation_observation (park_id, observation_date) TABLESPACE NPC_IDX;
CREATE INDEX idx_observation_taxon
  ON conservation_observation (taxon_id) TABLESPACE NPC_IDX;
CREATE INDEX idx_observation_recorded_by
  ON conservation_observation (recorded_by) TABLESPACE NPC_IDX;
CREATE INDEX idx_occurrence_source
  ON occurrence (source_id) TABLESPACE NPC_IDX;
CREATE INDEX idx_occurrence_location
  ON occurrence (location_id) TABLESPACE NPC_IDX;
CREATE INDEX idx_occurrence_taxon_date
  ON occurrence (taxon_id, event_date) TABLESPACE NPC_IDX;

CREATE UNIQUE INDEX uq_visitor_contact_email_lc
  ON visitor (LOWER(TRIM(contact_email))) TABLESPACE NPC_IDX;

BEGIN
  DBMS_STATS.GATHER_TABLE_STATS(USER, 'OCCURRENCE', cascade => TRUE);
END;
/

PROMPT === EXECUTION PLAN AFTER THE TAXON/DATE INDEX ===
EXPLAIN PLAN SET STATEMENT_ID = 'PHASE4_AFTER' FOR
SELECT o.gbif_id, o.event_date
FROM occurrence o
WHERE o.taxon_id = &selected_taxon
  AND o.event_date >= DATE '2020-01-01'
  AND o.event_date < DATE '2021-01-01';
SELECT plan_table_output
FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'PHASE4_AFTER', 'BASIC +PREDICATE'));

PROMPT === INDEXES CREATED IN NPC_IDX ===
SELECT index_name, table_name, uniqueness, tablespace_name
FROM user_indexes
WHERE tablespace_name = 'NPC_IDX'
ORDER BY table_name, index_name;
