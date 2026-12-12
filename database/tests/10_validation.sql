-- National Parks Conservation and Permit System - Phase IV validation
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run after staging, cleaning, loading, constraint and delete-rule tests.

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON
SET PAGESIZE 100
SET LINESIZE 200

PROMPT === CONNECTED PDB ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

PROMPT === ROW COUNTS: SOURCE, CLEAN STAGING AND TARGET ===
SELECT 'NISR raw annual rows' dataset, COUNT(*) row_count FROM stg_nisr_visit_raw
UNION ALL
SELECT 'NISR cleaned park-year rows', COUNT(*) FROM stg_nisr_visit_clean
UNION ALL
SELECT 'NISR target park-year rows', COUNT(*)
FROM annual_park_visit a
JOIN data_source d ON d.source_id = a.source_id
WHERE d.source_url LIKE 'https://statistics.gov.rw/%'
UNION ALL
SELECT 'GBIF raw rows', COUNT(*) FROM stg_gbif_occurrence_raw
UNION ALL
SELECT 'GBIF cleaned rows', COUNT(*) FROM stg_gbif_occurrence_clean
UNION ALL
SELECT 'GBIF target occurrences', COUNT(*)
FROM occurrence o
JOIN data_source d ON d.source_id = o.source_id
WHERE d.source_url LIKE 'https://doi.org/%';

PROMPT === YEARLY NISR SOURCE TOTALS VERSUS LOADED PARK-YEAR TOTALS ===
SELECT c.visit_year_text,
       MAX(TO_NUMBER(c.reported_total_text)) AS reported_total,
       SUM(TO_NUMBER(c.visitor_count_text)) AS loaded_total,
       SUM(TO_NUMBER(c.visitor_count_text))
         - MAX(TO_NUMBER(c.reported_total_text)) AS difference
FROM stg_nisr_visit_clean c
GROUP BY c.visit_year_text
ORDER BY TO_NUMBER(c.visit_year_text);

PROMPT === ORPHAN CHECKS FOR ALL OPTIONAL AND REQUIRED FOREIGN KEYS ===
SELECT fk_name, orphan_count
FROM (
  SELECT 'fk_annual_park_visit_park' fk_name, COUNT(*) orphan_count
  FROM annual_park_visit c LEFT JOIN park p ON p.park_id = c.park_id
  WHERE p.park_id IS NULL
  UNION ALL
  SELECT 'fk_annual_park_visit_data_source', COUNT(*)
  FROM annual_park_visit c LEFT JOIN data_source p ON p.source_id = c.source_id
  WHERE p.source_id IS NULL
  UNION ALL
  SELECT 'fk_park_capacity_park', COUNT(*)
  FROM park_capacity c LEFT JOIN park p ON p.park_id = c.park_id
  WHERE p.park_id IS NULL
  UNION ALL
  SELECT 'fk_park_capacity_permit_type', COUNT(*)
  FROM park_capacity c LEFT JOIN permit_type p ON p.permit_type_id = c.permit_type_id
  WHERE p.permit_type_id IS NULL
  UNION ALL
  SELECT 'fk_permit_application_visitor', COUNT(*)
  FROM permit_application c LEFT JOIN visitor p ON p.visitor_id = c.visitor_id
  WHERE p.visitor_id IS NULL
  UNION ALL
  SELECT 'fk_permit_application_park', COUNT(*)
  FROM permit_application c LEFT JOIN park p ON p.park_id = c.park_id
  WHERE p.park_id IS NULL
  UNION ALL
  SELECT 'fk_permit_application_permit_type', COUNT(*)
  FROM permit_application c LEFT JOIN permit_type p ON p.permit_type_id = c.permit_type_id
  WHERE p.permit_type_id IS NULL
  UNION ALL
  SELECT 'fk_permit_permit_application', COUNT(*)
  FROM permit c LEFT JOIN permit_application p ON p.application_id = c.application_id
  WHERE p.application_id IS NULL
  UNION ALL
  SELECT 'fk_payment_permit', COUNT(*)
  FROM payment c LEFT JOIN permit p ON p.permit_id = c.permit_id
  WHERE p.permit_id IS NULL
  UNION ALL
  SELECT 'fk_park_entry_permit', COUNT(*)
  FROM park_entry c LEFT JOIN permit p ON p.permit_id = c.permit_id
  WHERE p.permit_id IS NULL
  UNION ALL
  SELECT 'fk_conservation_incident_park', COUNT(*)
  FROM conservation_incident c LEFT JOIN park p ON p.park_id = c.park_id
  WHERE p.park_id IS NULL
  UNION ALL
  SELECT 'fk_conservation_incident_staff_user', COUNT(*)
  FROM conservation_incident c LEFT JOIN staff_user p ON p.staff_id = c.reported_by
  WHERE c.reported_by IS NOT NULL AND p.staff_id IS NULL
  UNION ALL
  SELECT 'fk_conservation_observation_park', COUNT(*)
  FROM conservation_observation c LEFT JOIN park p ON p.park_id = c.park_id
  WHERE p.park_id IS NULL
  UNION ALL
  SELECT 'fk_conservation_observation_taxon', COUNT(*)
  FROM conservation_observation c LEFT JOIN taxon p ON p.taxon_id = c.taxon_id
  WHERE c.taxon_id IS NOT NULL AND p.taxon_id IS NULL
  UNION ALL
  SELECT 'fk_conservation_observation_staff_user', COUNT(*)
  FROM conservation_observation c LEFT JOIN staff_user p ON p.staff_id = c.recorded_by
  WHERE c.recorded_by IS NOT NULL AND p.staff_id IS NULL
  UNION ALL
  SELECT 'fk_occurrence_taxon', COUNT(*)
  FROM occurrence c LEFT JOIN taxon p ON p.taxon_id = c.taxon_id
  WHERE c.taxon_id IS NOT NULL AND p.taxon_id IS NULL
  UNION ALL
  SELECT 'fk_occurrence_data_source', COUNT(*)
  FROM occurrence c LEFT JOIN data_source p ON p.source_id = c.source_id
  WHERE p.source_id IS NULL
  UNION ALL
  SELECT 'fk_occurrence_location', COUNT(*)
  FROM occurrence c LEFT JOIN location p ON p.location_id = c.location_id
  WHERE c.location_id IS NOT NULL AND p.location_id IS NULL
);

PROMPT === CONSTRAINT STATUS: ALL MUST BE ENABLED AND VALIDATED ===
SELECT constraint_name, constraint_type, table_name, status, validated, delete_rule
FROM user_constraints
WHERE constraint_type IN ('P','U','R','C')
ORDER BY table_name, constraint_type, constraint_name;

PROMPT === INDEXES IN NPC_IDX ===
SELECT index_name, table_name, uniqueness, tablespace_name
FROM user_indexes
WHERE tablespace_name = 'NPC_IDX'
ORDER BY table_name, index_name;

PROMPT === FOREIGN KEYS WITHOUT A LEADING NPC_IDX INDEX (MUST RETURN NO ROWS) ===
SELECT c.constraint_name, c.table_name, cc.column_name
FROM user_constraints c
JOIN user_cons_columns cc
  ON cc.constraint_name = c.constraint_name
 AND cc.table_name = c.table_name
WHERE c.constraint_type = 'R'
  AND NOT EXISTS (
    SELECT 1
    FROM user_ind_columns ic
    JOIN user_indexes i ON i.index_name = ic.index_name
    WHERE ic.table_name = c.table_name
      AND ic.column_name = cc.column_name
      AND ic.column_position = 1
      AND i.tablespace_name = 'NPC_IDX'
  )
ORDER BY c.table_name, c.constraint_name;

PROMPT === VIEWS ===
SELECT view_name FROM user_views
WHERE view_name IN (
  'VW_PERMIT_REPORTING',
  'VW_ANNUAL_VISIT_SUMMARY',
  'VW_OCCURRENCE_CATALOG',
  'VW_PARK_DIRECTORY'
)
ORDER BY view_name;

DECLARE
  v_nisr_count NUMBER;
  v_gbif_source_count NUMBER;
  v_gbif_stage_count NUMBER;
  v_nisr_target_count NUMBER;
  v_orphan_count NUMBER;
  v_bad_constraint_count NUMBER;
  v_missing_fk_index_count NUMBER;
  v_missing_view_count NUMBER;
  v_legacy_taxon_column_count NUMBER;
  v_bad_taxon_link_count NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_nisr_count FROM stg_nisr_visit_clean;
  IF v_nisr_count <> 60 THEN
    RAISE_APPLICATION_ERROR(-20501, 'Expected 60 cleaned NISR rows; found ' || v_nisr_count || '.');
  END IF;

  SELECT COUNT(*) INTO v_gbif_source_count
  FROM occurrence o
  JOIN data_source d ON d.source_id = o.source_id
  WHERE d.source_url LIKE 'https://doi.org/%';
  SELECT COUNT(*) INTO v_gbif_stage_count FROM stg_gbif_occurrence_clean;
  IF v_gbif_source_count < 500 THEN
    RAISE_APPLICATION_ERROR(-20502, 'GBIF source has fewer than 500 real occurrence records: ' || v_gbif_source_count || '.');
  END IF;
  IF v_gbif_source_count <> v_gbif_stage_count THEN
    RAISE_APPLICATION_ERROR(-20507,
      'GBIF cleaned stage/target row counts differ: stage=' || v_gbif_stage_count ||
      ', target=' || v_gbif_source_count || '.');
  END IF;

  SELECT COUNT(*) INTO v_nisr_target_count
  FROM annual_park_visit a
  JOIN data_source d ON d.source_id = a.source_id
  WHERE d.source_url LIKE 'https://statistics.gov.rw/%';
  IF v_nisr_target_count <> 60 THEN
    RAISE_APPLICATION_ERROR(-20508,
      'Expected 60 NISR target rows; found ' || v_nisr_target_count || '.');
  END IF;

  SELECT COUNT(*) INTO v_bad_constraint_count
  FROM user_constraints
  WHERE constraint_type IN ('P','U','R','C')
    AND (status <> 'ENABLED' OR validated <> 'VALIDATED');
  IF v_bad_constraint_count > 0 THEN
    RAISE_APPLICATION_ERROR(-20503, 'Disabled or unvalidated constraints found: ' || v_bad_constraint_count || '.');
  END IF;

  SELECT COUNT(*) INTO v_missing_fk_index_count
  FROM user_constraints c
  JOIN user_cons_columns cc
    ON cc.constraint_name = c.constraint_name
   AND cc.table_name = c.table_name
  WHERE c.constraint_type = 'R'
    AND NOT EXISTS (
      SELECT 1
      FROM user_ind_columns ic
      JOIN user_indexes i ON i.index_name = ic.index_name
      WHERE ic.table_name = c.table_name
        AND ic.column_name = cc.column_name
        AND ic.column_position = 1
        AND i.tablespace_name = 'NPC_IDX'
    );
  IF v_missing_fk_index_count > 0 THEN
    RAISE_APPLICATION_ERROR(-20505, 'Foreign keys missing a leading NPC_IDX index: ' || v_missing_fk_index_count || '.');
  END IF;

  SELECT COUNT(*) INTO v_missing_view_count
  FROM (
    SELECT 'VW_PERMIT_REPORTING' view_name FROM dual
    UNION ALL SELECT 'VW_ANNUAL_VISIT_SUMMARY' FROM dual
    UNION ALL SELECT 'VW_OCCURRENCE_CATALOG' FROM dual
    UNION ALL SELECT 'VW_PARK_DIRECTORY' FROM dual
  ) expected
  WHERE NOT EXISTS (
    SELECT 1 FROM user_views v WHERE v.view_name = expected.view_name
  );
  IF v_missing_view_count > 0 THEN
    RAISE_APPLICATION_ERROR(-20506, 'Expected Phase IV views missing: ' || v_missing_view_count || '.');
  END IF;

  SELECT COUNT(*) INTO v_orphan_count
  FROM (
    SELECT c.park_id
    FROM annual_park_visit c LEFT JOIN park p ON p.park_id = c.park_id
    WHERE p.park_id IS NULL
    UNION ALL
    SELECT c.source_id
    FROM occurrence c LEFT JOIN data_source p ON p.source_id = c.source_id
    WHERE p.source_id IS NULL
    UNION ALL
    SELECT c.taxon_id
    FROM occurrence c LEFT JOIN taxon p ON p.taxon_id = c.taxon_id
    WHERE c.taxon_id IS NOT NULL AND p.taxon_id IS NULL
    UNION ALL
    SELECT c.location_id
    FROM occurrence c LEFT JOIN location p ON p.location_id = c.location_id
    WHERE c.location_id IS NOT NULL AND p.location_id IS NULL
  );
  IF v_orphan_count > 0 THEN
    RAISE_APPLICATION_ERROR(-20504, 'Orphan rows found in core loaded tables: ' || v_orphan_count || '.');
  END IF;

  SELECT COUNT(*) INTO v_legacy_taxon_column_count
  FROM user_tab_columns
  WHERE table_name = 'TAXON'
    AND column_name IN ('KINGDOM', 'PHYLUM', 'CLASS_NAME', 'ORDER_NAME',
                        'FAMILY', 'GENUS', 'SPECIES');
  IF v_legacy_taxon_column_count > 0 THEN
    RAISE_APPLICATION_ERROR(-20509, 'TAXON still has legacy classification columns; expected these fields only in staging.');
  END IF;

  SELECT COUNT(*) INTO v_bad_taxon_link_count
  FROM stg_gbif_occurrence_clean c
  WHERE NOT EXISTS (
    SELECT 1
    FROM occurrence o
    JOIN taxon t ON t.taxon_id = o.taxon_id
    WHERE o.gbif_id = c.gbif_id_text
      AND t.scientific_name = c.scientific_name_text
  );
  IF v_bad_taxon_link_count > 0 THEN
    RAISE_APPLICATION_ERROR(-20510, 'GBIF records missing the expected taxon link: ' || v_bad_taxon_link_count || '.');
  END IF;

  DBMS_OUTPUT.PUT_LINE('PASS: TAXON has no legacy classification columns and each staged GBIF record links to its expected taxon.');
  DBMS_OUTPUT.PUT_LINE('PASS: 60 NISR park-year rows, at least 500 GBIF records, all constraints ENABLED/VALIDATED, every FK indexed in NPC_IDX, all Phase IV views present, and no core-table orphans.');
END;
/

PROMPT === VALIDATION COMPLETE ===
