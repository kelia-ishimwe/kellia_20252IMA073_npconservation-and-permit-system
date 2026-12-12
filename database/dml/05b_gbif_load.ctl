-- National Parks Conservation and Permit System - GBIF SQL*Loader control
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
OPTIONS (SKIP=1)
LOAD DATA
CHARACTERSET AL32UTF8
INFILE 'data/raw/Rwanda_GBIF_Biodiversity.csv'
APPEND INTO TABLE stg_gbif_occurrence_raw
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  gbif_id_text CHAR(4000),
  occurrence_id_text CHAR(4000),
  basis_of_record_text CHAR(4000),
  scientific_name_text CHAR(4000),
  taxon_rank_text CHAR(4000),
  kingdom_text CHAR(4000),
  phylum_text CHAR(4000),
  class_text CHAR(4000),
  order_text CHAR(4000),
  family_text CHAR(4000),
  genus_text CHAR(4000),
  species_text CHAR(4000),
  event_date_text CHAR(4000),
  year_text CHAR(4000),
  country_code_text CHAR(4000),
  locality_text CHAR(4000),
  decimal_latitude_text CHAR(4000),
  decimal_longitude_text CHAR(4000),
  coordinate_uncertainty_text CHAR(4000),
  institution_code_text CHAR(4000),
  collection_code_text CHAR(4000),
  dataset_name_text CHAR(4000),
  license_text CHAR(4000)
)
