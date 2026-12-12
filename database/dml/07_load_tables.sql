-- National Parks Conservation and Permit System - Phase IV production load
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run after 06_clean.sql. The GBIF source is the public Rwanda API extract of
-- EOD - eBird Observation Dataset, accessed 2026-12-02. Its DOI is the dataset
-- DOI, not a newly minted download DOI. Preserve record-level licence values.

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SET DEFINE OFF
SET VERIFY OFF
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

PROMPT === CONNECTED PDB ===
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

DECLARE
  v_nisr_clean_rows NUMBER;
  v_gbif_clean_rows NUMBER;
  v_nisr_source_id NUMBER;
  v_gbif_source_id NUMBER;
  v_rows NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_nisr_clean_rows FROM stg_nisr_visit_clean;
  SELECT COUNT(*) INTO v_gbif_clean_rows FROM stg_gbif_occurrence_clean;

  IF v_nisr_clean_rows <> 60 THEN
    RAISE_APPLICATION_ERROR(-20201,
      'Expected 60 normalized NISR park-year rows; found ' || v_nisr_clean_rows || '.');
  END IF;

  IF v_gbif_clean_rows < 500 THEN
    RAISE_APPLICATION_ERROR(-20202,
      'The Phase IV main occurrence table requires at least 500 cleaned real GBIF rows; found ' ||
      v_gbif_clean_rows || '.');
  END IF;

  MERGE INTO park p
  USING (
    SELECT 'Volcanoes National Park' park_name, 'Musanze' district FROM dual
    UNION ALL SELECT 'Akagera National Park', 'Eastern Province' FROM dual
    UNION ALL SELECT 'Nyungwe National Park', 'Nyamasheke' FROM dual
  ) s
  ON (p.park_name = s.park_name)
  WHEN MATCHED THEN UPDATE SET p.district = s.district
  WHEN NOT MATCHED THEN INSERT (park_name, district, status)
    VALUES (s.park_name, s.district, 'ACTIVE');

  MERGE INTO permit_type pt
  USING (
    SELECT 'GENERAL VISIT' type_name, 'Demonstration general park visit' description, 0 fee_amount FROM dual
    UNION ALL
    SELECT 'GUIDED EXPERIENCE', 'Demonstration guided experience', 0 FROM dual
  ) s
  ON (pt.type_name = s.type_name)
  WHEN NOT MATCHED THEN INSERT (type_name, description, fee_amount, status)
    VALUES (s.type_name, s.description, s.fee_amount, 'ACTIVE');

  MERGE INTO data_source d
  USING (
    SELECT 'NISR Rwanda Statistical Yearbook 2025, Table 9.1' source_title,
           'National Institute of Statistics of Rwanda; source data credited to RDB' publisher,
           'https://statistics.gov.rw/sites/default/files/documents/2025-12/RWANDA_STATISTICAL_YEARBOOK_2025.pdf' source_url
    FROM dual
  ) s
  ON (d.source_url = s.source_url)
  WHEN NOT MATCHED THEN INSERT (
    source_title, publisher, source_url, licence_note, date_collected
  ) VALUES (
    s.source_title, s.publisher, s.source_url,
    'Reuse terms were not confirmed in the project source notes; verify with NISR before redistribution.',
    TRUNC(SYSDATE)
  );

  MERGE INTO data_source d
  USING (
    SELECT 'EOD - eBird Observation Dataset (Rwanda API extract)' source_title,
           'Cornell Lab of Ornithology via GBIF.org' publisher,
           'https://doi.org/10.15468/aomfnb' source_url
    FROM dual
  ) s
  ON (d.source_url = s.source_url)
  WHEN MATCHED THEN UPDATE SET
    d.date_collected = DATE '2026-12-02',
    d.licence_note = 'Dataset-level licence: CC BY 4.0. GBIF occurrence/search API extract queried for country RW and this dataset on 2026-12-02. Dataset DOI, not a newly minted download DOI; per-record licences are preserved in OCCURRENCE.LICENSE.'
  WHEN NOT MATCHED THEN INSERT (
    source_title, publisher, source_url, licence_note, date_collected
  ) VALUES (
    s.source_title, s.publisher, s.source_url,
    'Dataset-level licence: CC BY 4.0. GBIF occurrence/search API extract queried for country RW and this dataset on 2026-12-02. Dataset DOI, not a newly minted download DOI; per-record licences are preserved in OCCURRENCE.LICENSE.',
    DATE '2026-12-02'
  );

  SELECT source_id INTO v_nisr_source_id
  FROM data_source
  WHERE source_url =
    'https://statistics.gov.rw/sites/default/files/documents/2025-12/RWANDA_STATISTICAL_YEARBOOK_2025.pdf';

  SELECT source_id INTO v_gbif_source_id
  FROM data_source
  WHERE source_url = 'https://doi.org/10.15468/aomfnb';

  MERGE INTO annual_park_visit a
  USING (
    SELECT p.park_id,
           TO_NUMBER(c.visit_year_text) visit_year,
           TO_NUMBER(c.visitor_count_text) visitor_count,
           v_nisr_source_id source_id
    FROM stg_nisr_visit_clean c
    JOIN park p ON p.park_name = c.park_name_text
  ) s
  ON (a.park_id = s.park_id AND a.visit_year = s.visit_year)
  WHEN MATCHED THEN UPDATE SET
    a.visitor_count = s.visitor_count,
    a.source_id = s.source_id
  WHEN NOT MATCHED THEN INSERT (park_id, visit_year, visitor_count, source_id)
    VALUES (s.park_id, s.visit_year, s.visitor_count, s.source_id);

  MERGE INTO taxon t
  USING (
    SELECT scientific_name_text scientific_name,
           taxon_rank_text taxon_rank
    FROM (
      SELECT scientific_name_text,
             taxon_rank_text,
             ROW_NUMBER() OVER (
               PARTITION BY scientific_name_text
               ORDER BY gbif_id_text
             ) AS name_number
      FROM stg_gbif_occurrence_clean
    )
    WHERE name_number = 1
  ) s
  ON (t.scientific_name = s.scientific_name)
  WHEN MATCHED THEN UPDATE SET
    t.taxon_rank = COALESCE(t.taxon_rank, s.taxon_rank)
  WHEN NOT MATCHED THEN INSERT (scientific_name, taxon_rank)
    VALUES (s.scientific_name, s.taxon_rank);

  MERGE INTO location l
  USING (
    SELECT location_fingerprint,
           MAX(locality_text) locality,
           MAX(CASE WHEN VALIDATE_CONVERSION(decimal_latitude_text AS NUMBER) = 1
                    THEN TO_NUMBER(decimal_latitude_text) END) decimal_latitude,
           MAX(CASE WHEN VALIDATE_CONVERSION(decimal_longitude_text AS NUMBER) = 1
                    THEN TO_NUMBER(decimal_longitude_text) END) decimal_longitude,
           MAX(CASE WHEN VALIDATE_CONVERSION(coordinate_uncertainty_text AS NUMBER) = 1
                    THEN TO_NUMBER(coordinate_uncertainty_text) END) coordinate_uncertainty_m
    FROM stg_gbif_occurrence_clean
    WHERE location_fingerprint IS NOT NULL
    GROUP BY location_fingerprint
  ) s
  ON (l.location_fingerprint = s.location_fingerprint)
  WHEN NOT MATCHED THEN INSERT (
    location_fingerprint, locality, decimal_latitude,
    decimal_longitude, coordinate_uncertainty_m
  ) VALUES (
    s.location_fingerprint, s.locality, s.decimal_latitude,
    s.decimal_longitude, s.coordinate_uncertainty_m
  );

  MERGE INTO occurrence o
  USING (
    SELECT c.gbif_id_text gbif_id,
           c.occurrence_id_text occurrence_id_source,
           t.taxon_id,
           v_gbif_source_id source_id,
           l.location_id,
           CASE
             WHEN VALIDATE_CONVERSION(SUBSTR(c.event_date_text, 1, 10) AS DATE, 'YYYY-MM-DD') = 1
             THEN TO_DATE(SUBSTR(c.event_date_text, 1, 10), 'YYYY-MM-DD')
           END event_date,
           COALESCE(
             CASE
               WHEN VALIDATE_CONVERSION(c.year_text AS NUMBER) = 1
               THEN CASE
                 WHEN TO_NUMBER(c.year_text) BETWEEN 1600 AND 2100
                 THEN TO_NUMBER(c.year_text)
               END
             END,
             CASE
               WHEN VALIDATE_CONVERSION(SUBSTR(c.event_date_text, 1, 4) AS NUMBER) = 1
               THEN CASE
                 WHEN TO_NUMBER(SUBSTR(c.event_date_text, 1, 4)) BETWEEN 1600 AND 2100
                 THEN TO_NUMBER(SUBSTR(c.event_date_text, 1, 4))
               END
             END
           ) event_year,
           c.basis_of_record_text basis_of_record,
           c.country_code_text country_code,
           c.dataset_name_text dataset_name,
           c.license_text license
    FROM stg_gbif_occurrence_clean c
    JOIN taxon t ON t.scientific_name = c.scientific_name_text
    LEFT JOIN location l ON l.location_fingerprint = c.location_fingerprint
  ) s
  ON (o.gbif_id = s.gbif_id)
  WHEN MATCHED THEN UPDATE SET
    o.occurrence_id_source = s.occurrence_id_source,
    o.taxon_id = s.taxon_id,
    o.source_id = s.source_id,
    o.location_id = s.location_id,
    o.event_date = s.event_date,
    o.event_year = s.event_year,
    o.basis_of_record = s.basis_of_record,
    o.country_code = s.country_code,
    o.dataset_name = s.dataset_name,
    o.license = s.license
  WHEN NOT MATCHED THEN INSERT (
    gbif_id, occurrence_id_source, taxon_id, source_id, location_id,
    event_date, event_year, basis_of_record, country_code, dataset_name, license
  ) VALUES (
    s.gbif_id, s.occurrence_id_source, s.taxon_id, s.source_id, s.location_id,
    s.event_date, s.event_year, s.basis_of_record, s.country_code,
    s.dataset_name, s.license
  );

  SELECT COUNT(*) INTO v_rows FROM annual_park_visit;
  DBMS_OUTPUT.PUT_LINE('Annual NISR park-year rows now loaded: ' || v_rows);
  SELECT COUNT(*) INTO v_rows FROM occurrence;
  DBMS_OUTPUT.PUT_LINE('GBIF occurrence records now loaded: ' || v_rows);
END;
/

COMMIT;
PROMPT === PHASE IV REAL-DATA LOAD COMPLETE ===
