-- National Parks Conservation and Permit System - NISR SQL*Loader control
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
OPTIONS (SKIP=1)
LOAD DATA
CHARACTERSET AL32UTF8
INFILE 'data/raw/Rwanda_National_Park_Visits_2005_2024.csv'
APPEND INTO TABLE stg_nisr_visit_raw
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  year_text CHAR(4000),
  volcanoes_visits_text CHAR(4000),
  akagera_visits_text CHAR(4000),
  nyungwe_visits_text CHAR(4000),
  total_visits_text CHAR(4000),
  source_text CHAR(4000)
)
