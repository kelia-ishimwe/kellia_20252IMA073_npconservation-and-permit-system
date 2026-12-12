-- National Parks Conservation and Permit System - index plan evidence
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Non-mutating Phase IV access-plan comparison.
-- Does not create, drop, or change the visibility of any index.

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET DEFINE ON
SET PAGESIZE 100
SET LINESIZE 180

PROMPT === CONNECTED PDB ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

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

PROMPT === FULL-SCAN BASELINE ===
EXPLAIN PLAN SET STATEMENT_ID = 'PHASE4_FULL_SCAN' FOR
SELECT /*+ FULL(o) */ o.gbif_id, o.event_date
FROM occurrence o
WHERE o.taxon_id = &selected_taxon
  AND o.event_date >= DATE '2020-01-01'
  AND o.event_date < DATE '2021-01-01';
SELECT plan_table_output
FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'PHASE4_FULL_SCAN', 'BASIC +PREDICATE'));

PROMPT === INDEXED ACCESS PLAN ===
EXPLAIN PLAN SET STATEMENT_ID = 'PHASE4_INDEXED_ACCESS' FOR
SELECT /*+ INDEX(o IDX_OCCURRENCE_TAXON_DATE) */ o.gbif_id, o.event_date
FROM occurrence o
WHERE o.taxon_id = &selected_taxon
  AND o.event_date >= DATE '2020-01-01'
  AND o.event_date < DATE '2021-01-01';
SELECT plan_table_output
FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'PHASE4_INDEXED_ACCESS', 'BASIC +PREDICATE'));

PROMPT === INDEX VISIBILITY ===
SELECT index_name, visibility
FROM user_indexes
WHERE index_name = 'IDX_OCCURRENCE_TAXON_DATE';
