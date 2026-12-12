-- National Parks Conservation and Permit System - Phase IV cleaning
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run after importing both raw CSV files into their text-only staging tables.

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SET DEFINE OFF
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

PROMPT === CONNECTED PDB ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

DECLARE
  v_nisr_rows NUMBER;
  v_gbif_rows NUMBER;
  v_trimmed_nisr_cells NUMBER;
  v_trimmed_gbif_rows NUMBER;
  v_duplicate_years NUMBER;
  v_invalid_nisr_rows NUMBER;
  v_total_mismatch_years NUMBER;
  v_missing_gbif_id NUMBER;
  v_duplicate_gbif_rows NUMBER;
  v_cleaned_gbif_rows NUMBER;
  v_missing_scientific_name NUMBER;
  v_invalid_coordinates NUMBER;
  v_invalid_dates NUMBER;
  v_invalid_years NUMBER;
  v_location_rows NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_nisr_rows FROM stg_nisr_visit_raw;
  SELECT COUNT(*) INTO v_gbif_rows FROM stg_gbif_occurrence_raw;

  IF v_nisr_rows = 0 THEN
    RAISE_APPLICATION_ERROR(-20101, 'NISR raw staging is empty; import the official CSV first.');
  END IF;

  IF v_gbif_rows = 0 THEN
    RAISE_APPLICATION_ERROR(-20102, 'GBIF raw staging is empty; import data/raw/Rwanda_GBIF_Biodiversity.csv before Phase IV cleaning.');
  END IF;

  SELECT COUNT(*)
    INTO v_duplicate_years
    FROM (
      SELECT TRIM(year_text)
      FROM stg_nisr_visit_raw
      GROUP BY TRIM(year_text)
      HAVING COUNT(*) > 1
    );

  SELECT COUNT(*)
    INTO v_invalid_nisr_rows
    FROM stg_nisr_visit_raw
   WHERE year_text IS NULL
      OR volcanoes_visits_text IS NULL
      OR akagera_visits_text IS NULL
      OR nyungwe_visits_text IS NULL
      OR total_visits_text IS NULL
      OR VALIDATE_CONVERSION(TRIM(year_text) AS NUMBER) = 0
      OR VALIDATE_CONVERSION(TRIM(volcanoes_visits_text) AS NUMBER) = 0
      OR VALIDATE_CONVERSION(TRIM(akagera_visits_text) AS NUMBER) = 0
      OR VALIDATE_CONVERSION(TRIM(nyungwe_visits_text) AS NUMBER) = 0
      OR VALIDATE_CONVERSION(TRIM(total_visits_text) AS NUMBER) = 0;

  SELECT COUNT(*)
    INTO v_total_mismatch_years
    FROM stg_nisr_visit_raw
   WHERE CASE
     WHEN VALIDATE_CONVERSION(TRIM(volcanoes_visits_text) AS NUMBER) = 1
      AND VALIDATE_CONVERSION(TRIM(akagera_visits_text) AS NUMBER) = 1
      AND VALIDATE_CONVERSION(TRIM(nyungwe_visits_text) AS NUMBER) = 1
      AND VALIDATE_CONVERSION(TRIM(total_visits_text) AS NUMBER) = 1
     THEN CASE
       WHEN TO_NUMBER(TRIM(volcanoes_visits_text))
          + TO_NUMBER(TRIM(akagera_visits_text))
          + TO_NUMBER(TRIM(nyungwe_visits_text))
          <> TO_NUMBER(TRIM(total_visits_text))
       THEN 1 ELSE 0
     END
     ELSE 0
   END = 1;

  IF v_duplicate_years > 0 OR v_invalid_nisr_rows > 0 OR v_total_mismatch_years > 0 THEN
    RAISE_APPLICATION_ERROR(-20103,
      'NISR validation failed: duplicate years=' || v_duplicate_years ||
      ', invalid rows=' || v_invalid_nisr_rows ||
      ', total mismatches=' || v_total_mismatch_years || '.');
  END IF;

  SELECT NVL(SUM(
      CASE WHEN year_text <> TRIM(year_text) THEN 1 ELSE 0 END
    + CASE WHEN volcanoes_visits_text <> TRIM(volcanoes_visits_text) THEN 1 ELSE 0 END
    + CASE WHEN akagera_visits_text <> TRIM(akagera_visits_text) THEN 1 ELSE 0 END
    + CASE WHEN nyungwe_visits_text <> TRIM(nyungwe_visits_text) THEN 1 ELSE 0 END
    + CASE WHEN total_visits_text <> TRIM(total_visits_text) THEN 1 ELSE 0 END
    + CASE WHEN source_text <> TRIM(source_text) THEN 1 ELSE 0 END
  ), 0)
    INTO v_trimmed_nisr_cells
    FROM stg_nisr_visit_raw;

  DELETE FROM stg_nisr_visit_clean;
  INSERT INTO stg_nisr_visit_clean (
    visit_year_text, park_name_text, visitor_count_text,
    reported_total_text, source_text
  )
  SELECT NULLIF(TRIM(year_text), ''),
         park_name_text,
         NULLIF(TRIM(annual_visits_text), ''),
         NULLIF(TRIM(total_visits_text), ''),
         NULLIF(TRIM(source_text), '')
  FROM stg_nisr_visit_raw
  UNPIVOT INCLUDE NULLS (
    annual_visits_text FOR park_name_text IN (
      volcanoes_visits_text AS 'Volcanoes National Park',
      akagera_visits_text AS 'Akagera National Park',
      nyungwe_visits_text AS 'Nyungwe National Park'
    )
  );

  SELECT COUNT(*)
    INTO v_missing_gbif_id
    FROM stg_gbif_occurrence_raw
   WHERE NULLIF(TRIM(gbif_id_text), '') IS NULL;

  SELECT COUNT(*)
    INTO v_missing_scientific_name
    FROM stg_gbif_occurrence_raw
   WHERE NULLIF(TRIM(scientific_name_text), '') IS NULL;

  SELECT NVL(SUM(duplicate_count - 1), 0)
    INTO v_duplicate_gbif_rows
    FROM (
      SELECT COUNT(*) AS duplicate_count
      FROM stg_gbif_occurrence_raw
      WHERE NULLIF(TRIM(gbif_id_text), '') IS NOT NULL
      GROUP BY NULLIF(TRIM(gbif_id_text), '')
      HAVING COUNT(*) > 1
    );

  SELECT COUNT(*)
    INTO v_invalid_coordinates
    FROM stg_gbif_occurrence_raw
   WHERE CASE
     WHEN NULLIF(TRIM(decimal_latitude_text), '') IS NOT NULL THEN
       CASE
         WHEN VALIDATE_CONVERSION(TRIM(decimal_latitude_text) AS NUMBER) = 1
         THEN CASE WHEN ABS(TO_NUMBER(TRIM(decimal_latitude_text))) > 90 THEN 1 ELSE 0 END
         ELSE 1
       END
     ELSE 0
   END
   + CASE
     WHEN NULLIF(TRIM(decimal_longitude_text), '') IS NOT NULL THEN
       CASE
         WHEN VALIDATE_CONVERSION(TRIM(decimal_longitude_text) AS NUMBER) = 1
         THEN CASE WHEN ABS(TO_NUMBER(TRIM(decimal_longitude_text))) > 180 THEN 1 ELSE 0 END
         ELSE 1
       END
     ELSE 0
   END
   + CASE
     WHEN NULLIF(TRIM(coordinate_uncertainty_text), '') IS NOT NULL THEN
       CASE
         WHEN VALIDATE_CONVERSION(TRIM(coordinate_uncertainty_text) AS NUMBER) = 1
         THEN CASE WHEN TO_NUMBER(TRIM(coordinate_uncertainty_text)) < 0 THEN 1 ELSE 0 END
         ELSE 1
       END
     ELSE 0
   END > 0;

  SELECT COUNT(*)
    INTO v_invalid_dates
    FROM stg_gbif_occurrence_raw
   WHERE NULLIF(TRIM(event_date_text), '') IS NOT NULL
     AND VALIDATE_CONVERSION(SUBSTR(TRIM(event_date_text), 1, 10) AS DATE, 'YYYY-MM-DD') = 0;

  SELECT COUNT(*)
    INTO v_invalid_years
    FROM stg_gbif_occurrence_raw
   WHERE NULLIF(TRIM(year_text), '') IS NOT NULL
     AND CASE
       WHEN VALIDATE_CONVERSION(TRIM(year_text) AS NUMBER) = 1
       THEN CASE WHEN TO_NUMBER(TRIM(year_text)) BETWEEN 1600 AND 2100 THEN 0 ELSE 1 END
       ELSE 1
     END = 1;

  SELECT COUNT(*)
    INTO v_trimmed_gbif_rows
    FROM stg_gbif_occurrence_raw
   WHERE gbif_id_text <> TRIM(gbif_id_text)
      OR occurrence_id_text <> TRIM(occurrence_id_text)
      OR basis_of_record_text <> TRIM(basis_of_record_text)
      OR scientific_name_text <> TRIM(scientific_name_text)
      OR taxon_rank_text <> TRIM(taxon_rank_text)
      OR kingdom_text <> TRIM(kingdom_text)
      OR phylum_text <> TRIM(phylum_text)
      OR class_text <> TRIM(class_text)
      OR order_text <> TRIM(order_text)
      OR family_text <> TRIM(family_text)
      OR genus_text <> TRIM(genus_text)
      OR species_text <> TRIM(species_text)
      OR event_date_text <> TRIM(event_date_text)
      OR year_text <> TRIM(year_text)
      OR country_code_text <> TRIM(country_code_text)
      OR country_code_text <> UPPER(TRIM(country_code_text))
      OR locality_text <> TRIM(locality_text)
      OR decimal_latitude_text <> TRIM(decimal_latitude_text)
      OR decimal_longitude_text <> TRIM(decimal_longitude_text)
      OR coordinate_uncertainty_text <> TRIM(coordinate_uncertainty_text)
      OR institution_code_text <> TRIM(institution_code_text)
      OR collection_code_text <> TRIM(collection_code_text)
      OR dataset_name_text <> TRIM(dataset_name_text)
      OR license_text <> TRIM(license_text);

  DELETE FROM stg_gbif_occurrence_clean;
  INSERT INTO stg_gbif_occurrence_clean (
    gbif_id_text, occurrence_id_text, basis_of_record_text,
    scientific_name_text, taxon_rank_text, kingdom_text, phylum_text,
    class_text, order_text, family_text, genus_text, species_text,
    event_date_text, year_text, country_code_text, locality_text,
    decimal_latitude_text, decimal_longitude_text,
    coordinate_uncertainty_text, institution_code_text,
    collection_code_text, dataset_name_text, license_text,
    location_fingerprint
  )
  SELECT gbif_id_text, occurrence_id_text, basis_of_record_text,
         scientific_name_text, taxon_rank_text, kingdom_text, phylum_text,
         class_text, order_text, family_text, genus_text, species_text,
         event_date_text, year_text, country_code_text, locality_text,
         CASE
           WHEN VALIDATE_CONVERSION(decimal_latitude_text AS NUMBER) = 1
           THEN CASE WHEN ABS(TO_NUMBER(decimal_latitude_text)) <= 90
                     THEN decimal_latitude_text END
         END,
         CASE
           WHEN VALIDATE_CONVERSION(decimal_longitude_text AS NUMBER) = 1
           THEN CASE WHEN ABS(TO_NUMBER(decimal_longitude_text)) <= 180
                     THEN decimal_longitude_text END
         END,
         CASE
           WHEN VALIDATE_CONVERSION(coordinate_uncertainty_text AS NUMBER) = 1
           THEN CASE WHEN TO_NUMBER(coordinate_uncertainty_text) >= 0
                     THEN coordinate_uncertainty_text END
         END,
         institution_code_text, collection_code_text,
         dataset_name_text, license_text,
         CASE
           WHEN NULLIF(locality_text, '') IS NULL
            AND NULLIF(decimal_latitude_text, '') IS NULL
            AND NULLIF(decimal_longitude_text, '') IS NULL
            AND NULLIF(coordinate_uncertainty_text, '') IS NULL
           THEN NULL
           ELSE RAWTOHEX(STANDARD_HASH(
             UPPER(NVL(locality_text, '')) || '|' ||
             NVL(decimal_latitude_text, '') || '|' ||
             NVL(decimal_longitude_text, '') || '|' ||
             NVL(coordinate_uncertainty_text, ''),
             'SHA256'))
         END
  FROM (
    SELECT NULLIF(TRIM(gbif_id_text), '') AS gbif_id_text,
           NULLIF(TRIM(occurrence_id_text), '') AS occurrence_id_text,
           NULLIF(TRIM(basis_of_record_text), '') AS basis_of_record_text,
           NULLIF(TRIM(scientific_name_text), '') AS scientific_name_text,
           NULLIF(TRIM(taxon_rank_text), '') AS taxon_rank_text,
           NULLIF(TRIM(kingdom_text), '') AS kingdom_text,
           NULLIF(TRIM(phylum_text), '') AS phylum_text,
           NULLIF(TRIM(class_text), '') AS class_text,
           NULLIF(TRIM(order_text), '') AS order_text,
           NULLIF(TRIM(family_text), '') AS family_text,
           NULLIF(TRIM(genus_text), '') AS genus_text,
           NULLIF(TRIM(species_text), '') AS species_text,
           NULLIF(TRIM(event_date_text), '') AS event_date_text,
           NULLIF(TRIM(year_text), '') AS year_text,
           UPPER(NULLIF(TRIM(country_code_text), '')) AS country_code_text,
           NULLIF(TRIM(locality_text), '') AS locality_text,
           NULLIF(TRIM(decimal_latitude_text), '') AS decimal_latitude_text,
           NULLIF(TRIM(decimal_longitude_text), '') AS decimal_longitude_text,
           NULLIF(TRIM(coordinate_uncertainty_text), '') AS coordinate_uncertainty_text,
           NULLIF(TRIM(institution_code_text), '') AS institution_code_text,
           NULLIF(TRIM(collection_code_text), '') AS collection_code_text,
           NULLIF(TRIM(dataset_name_text), '') AS dataset_name_text,
           NULLIF(TRIM(license_text), '') AS license_text,
           ROW_NUMBER() OVER (
             PARTITION BY NULLIF(TRIM(gbif_id_text), '')
             ORDER BY NULLIF(TRIM(gbif_id_text), '')
           ) AS duplicate_number
    FROM stg_gbif_occurrence_raw
    WHERE NULLIF(TRIM(gbif_id_text), '') IS NOT NULL
      AND NULLIF(TRIM(scientific_name_text), '') IS NOT NULL
  )
  WHERE duplicate_number = 1;
  v_cleaned_gbif_rows := SQL%ROWCOUNT;

  SELECT COUNT(*) INTO v_location_rows
  FROM stg_gbif_occurrence_clean
  WHERE location_fingerprint IS NOT NULL;

  DBMS_OUTPUT.PUT_LINE('NISR raw rows inspected: ' || v_nisr_rows);
  DBMS_OUTPUT.PUT_LINE('NISR trimmed non-null cells: ' || v_trimmed_nisr_cells);
  DBMS_OUTPUT.PUT_LINE('NISR rows with invalid values: ' || v_invalid_nisr_rows);
  DBMS_OUTPUT.PUT_LINE('NISR duplicate year groups: ' || v_duplicate_years);
  DBMS_OUTPUT.PUT_LINE('NISR reported-total mismatches: ' || v_total_mismatch_years);
  DBMS_OUTPUT.PUT_LINE('NISR normalized park-year staging rows: ' ||
    (v_nisr_rows * 3) || ' (3 measures per source year)');
  DBMS_OUTPUT.PUT_LINE('GBIF raw rows inspected: ' || v_gbif_rows);
  DBMS_OUTPUT.PUT_LINE('GBIF rows with trimmed values: ' || v_trimmed_gbif_rows);
  DBMS_OUTPUT.PUT_LINE('GBIF rows missing gbifID (excluded): ' || v_missing_gbif_id);
  DBMS_OUTPUT.PUT_LINE('GBIF rows missing scientific name (excluded): ' || v_missing_scientific_name);
  DBMS_OUTPUT.PUT_LINE('GBIF duplicate gbifID rows to remove: ' || v_duplicate_gbif_rows);
  DBMS_OUTPUT.PUT_LINE('GBIF rows with invalid coordinates (coordinates nulled): ' || v_invalid_coordinates);
  DBMS_OUTPUT.PUT_LINE('GBIF rows with unparseable eventDate (date nulled; year retained): ' || v_invalid_dates);
  DBMS_OUTPUT.PUT_LINE('GBIF rows with invalid year values (eventDate fallback used when valid): ' || v_invalid_years);
  DBMS_OUTPUT.PUT_LINE('GBIF cleaned occurrence staging rows: ' || v_cleaned_gbif_rows);
  DBMS_OUTPUT.PUT_LINE('GBIF cleaned rows with a deduplicated location candidate: ' || v_location_rows);
END;
/

COMMIT;
PROMPT === CLEANING COMPLETE. REVIEW COUNTS, THEN RUN 07_LOAD_TABLES.SQL ===
