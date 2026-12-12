-- National Parks Conservation and Permit System - Phase IV staging
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run once as KELLIA_ADMIN. Use SQL Developer Import Data to populate raw stages.
-- Map every imported CSV column as VARCHAR2/text; do not convert in the wizard.
-- Raw files remain unchanged under data/raw/.
-- SQL*Loader control files are also provided for repeatable staging imports:
-- From the project root, replace <password> locally; never save the credential:
-- sqlldr userid=KELLIA_ADMIN/<password>@//localhost:1521/B_20252IMA073_KELLIA_NPC_DB control=database/dml/05a_nisr_load.ctl
-- sqlldr userid=KELLIA_ADMIN/<password>@//localhost:1521/B_20252IMA073_KELLIA_NPC_DB control=database/dml/05b_gbif_load.ctl

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET DEFINE OFF

CREATE TABLE stg_nisr_visit_raw (
  year_text VARCHAR2(4000),
  volcanoes_visits_text VARCHAR2(4000),
  akagera_visits_text VARCHAR2(4000),
  nyungwe_visits_text VARCHAR2(4000),
  total_visits_text VARCHAR2(4000),
  source_text VARCHAR2(4000)
) TABLESPACE NPC_DATA;

CREATE TABLE stg_nisr_visit_clean (
  visit_year_text VARCHAR2(4000),
  park_name_text VARCHAR2(4000),
  visitor_count_text VARCHAR2(4000),
  reported_total_text VARCHAR2(4000),
  source_text VARCHAR2(4000)
) TABLESPACE NPC_DATA;

CREATE TABLE stg_gbif_occurrence_raw (
  gbif_id_text VARCHAR2(4000),
  occurrence_id_text VARCHAR2(4000),
  basis_of_record_text VARCHAR2(4000),
  scientific_name_text VARCHAR2(4000),
  taxon_rank_text VARCHAR2(4000),
  kingdom_text VARCHAR2(4000),
  phylum_text VARCHAR2(4000),
  class_text VARCHAR2(4000),
  order_text VARCHAR2(4000),
  family_text VARCHAR2(4000),
  genus_text VARCHAR2(4000),
  species_text VARCHAR2(4000),
  event_date_text VARCHAR2(4000),
  year_text VARCHAR2(4000),
  country_code_text VARCHAR2(4000),
  locality_text VARCHAR2(4000),
  decimal_latitude_text VARCHAR2(4000),
  decimal_longitude_text VARCHAR2(4000),
  coordinate_uncertainty_text VARCHAR2(4000),
  institution_code_text VARCHAR2(4000),
  collection_code_text VARCHAR2(4000),
  dataset_name_text VARCHAR2(4000),
  license_text VARCHAR2(4000)
) TABLESPACE NPC_DATA;

CREATE TABLE stg_gbif_occurrence_clean (
  gbif_id_text VARCHAR2(4000),
  occurrence_id_text VARCHAR2(4000),
  basis_of_record_text VARCHAR2(4000),
  scientific_name_text VARCHAR2(4000),
  taxon_rank_text VARCHAR2(4000),
  kingdom_text VARCHAR2(4000),
  phylum_text VARCHAR2(4000),
  class_text VARCHAR2(4000),
  order_text VARCHAR2(4000),
  family_text VARCHAR2(4000),
  genus_text VARCHAR2(4000),
  species_text VARCHAR2(4000),
  event_date_text VARCHAR2(4000),
  year_text VARCHAR2(4000),
  country_code_text VARCHAR2(4000),
  locality_text VARCHAR2(4000),
  decimal_latitude_text VARCHAR2(4000),
  decimal_longitude_text VARCHAR2(4000),
  coordinate_uncertainty_text VARCHAR2(4000),
  institution_code_text VARCHAR2(4000),
  collection_code_text VARCHAR2(4000),
  dataset_name_text VARCHAR2(4000),
  license_text VARCHAR2(4000),
  location_fingerprint VARCHAR2(64)
) TABLESPACE NPC_DATA;

PROMPT === IMPORT DATA IN SQL DEVELOPER ===
PROMPT Import data/raw/Rwanda_National_Park_Visits_2005_2024.csv into STG_NISR_VISIT_RAW.
PROMPT Import data/raw/Rwanda_GBIF_Biodiversity.csv into STG_GBIF_OCCURRENCE_RAW.
PROMPT Map the source header columns to the matching *_TEXT columns in order.
PROMPT Set every staging column to VARCHAR2/text. Preserve each raw CSV unchanged.
PROMPT Alternatively, from the project root run SQL*Loader with the control files documented in this script.
PROMPT After both imports, run database/dml/06_clean.sql.
