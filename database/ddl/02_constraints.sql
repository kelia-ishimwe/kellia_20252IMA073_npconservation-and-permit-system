-- National Parks Conservation and Permit System - Phase IV constraints
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- NOT NULL constraints are named nn_<table>_<column> in 01_create_tables.sql.

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET DEFINE OFF

ALTER TABLE data_source ADD CONSTRAINT pk_data_source
  PRIMARY KEY (source_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE data_source ADD CONSTRAINT uq_data_source_source_url
  UNIQUE (source_url) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;

ALTER TABLE park ADD CONSTRAINT pk_park
  PRIMARY KEY (park_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE park ADD CONSTRAINT uq_park_park_name
  UNIQUE (park_name) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE park ADD CONSTRAINT ck_park_status
  CHECK (status IN ('ACTIVE','INACTIVE')) ENABLE VALIDATE;

ALTER TABLE visitor ADD CONSTRAINT pk_visitor
  PRIMARY KEY (visitor_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;

ALTER TABLE permit_type ADD CONSTRAINT pk_permit_type
  PRIMARY KEY (permit_type_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE permit_type ADD CONSTRAINT uq_permit_type_type_name
  UNIQUE (type_name) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE permit_type ADD CONSTRAINT ck_permit_type_fee_amount
  CHECK (fee_amount >= 0) ENABLE VALIDATE;
ALTER TABLE permit_type ADD CONSTRAINT ck_permit_type_status
  CHECK (status IN ('ACTIVE','INACTIVE')) ENABLE VALIDATE;

ALTER TABLE staff_user ADD CONSTRAINT pk_staff_user
  PRIMARY KEY (staff_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE staff_user ADD CONSTRAINT uq_staff_user_username
  UNIQUE (username) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE staff_user ADD CONSTRAINT ck_staff_user_role_name
  CHECK (role_name IN
    ('ADMIN','PERMIT_OFFICER','PARK_MANAGER','CONSERVATION_OFFICER','ENTRY_OFFICER'))
  ENABLE VALIDATE;

ALTER TABLE location ADD CONSTRAINT pk_location
  PRIMARY KEY (location_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE location ADD CONSTRAINT uq_location_fingerprint
  UNIQUE (location_fingerprint) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE location ADD CONSTRAINT ck_location_latitude
  CHECK (decimal_latitude IS NULL OR decimal_latitude BETWEEN -90 AND 90)
  ENABLE VALIDATE;
ALTER TABLE location ADD CONSTRAINT ck_location_longitude
  CHECK (decimal_longitude IS NULL OR decimal_longitude BETWEEN -180 AND 180)
  ENABLE VALIDATE;
ALTER TABLE location ADD CONSTRAINT ck_location_uncertainty
  CHECK (coordinate_uncertainty_m IS NULL OR coordinate_uncertainty_m >= 0)
  ENABLE VALIDATE;

ALTER TABLE taxon ADD CONSTRAINT pk_taxon
  PRIMARY KEY (taxon_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE taxon ADD CONSTRAINT uq_taxon_gbif_key
  UNIQUE (gbif_taxon_key) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE taxon ADD CONSTRAINT uq_taxon_scientific_name
  UNIQUE (scientific_name) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;

ALTER TABLE annual_park_visit ADD CONSTRAINT pk_annual_park_visit
  PRIMARY KEY (park_id, visit_year) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE annual_park_visit ADD CONSTRAINT ck_annual_park_visit_year
  CHECK (visit_year BETWEEN 1900 AND 2100) ENABLE VALIDATE;
ALTER TABLE annual_park_visit ADD CONSTRAINT ck_annual_park_visit_count
  CHECK (visitor_count >= 0) ENABLE VALIDATE;
ALTER TABLE annual_park_visit ADD CONSTRAINT fk_annual_park_visit_park
  FOREIGN KEY (park_id) REFERENCES park (park_id) ENABLE VALIDATE;
ALTER TABLE annual_park_visit ADD CONSTRAINT fk_annual_park_visit_data_source
  FOREIGN KEY (source_id) REFERENCES data_source (source_id) ENABLE VALIDATE;

ALTER TABLE park_capacity ADD CONSTRAINT pk_park_capacity
  PRIMARY KEY (capacity_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE park_capacity ADD CONSTRAINT uq_park_capacity_slot
  UNIQUE (park_id, permit_type_id, capacity_date)
  USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE park_capacity ADD CONSTRAINT ck_park_capacity_max_visitors
  CHECK (max_visitors > 0) ENABLE VALIDATE;
ALTER TABLE park_capacity ADD CONSTRAINT fk_park_capacity_park
  FOREIGN KEY (park_id) REFERENCES park (park_id) ON DELETE CASCADE ENABLE VALIDATE;
ALTER TABLE park_capacity ADD CONSTRAINT fk_park_capacity_permit_type
  FOREIGN KEY (permit_type_id) REFERENCES permit_type (permit_type_id) ENABLE VALIDATE;

ALTER TABLE permit_application ADD CONSTRAINT pk_permit_application
  PRIMARY KEY (application_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE permit_application ADD CONSTRAINT ck_permit_application_group_size
  CHECK (group_size BETWEEN 1 AND 50) ENABLE VALIDATE;
ALTER TABLE permit_application ADD CONSTRAINT ck_permit_application_status
  CHECK (application_status IN ('PENDING','APPROVED','REJECTED','CANCELLED'))
  ENABLE VALIDATE;
ALTER TABLE permit_application ADD CONSTRAINT fk_permit_application_visitor
  FOREIGN KEY (visitor_id) REFERENCES visitor (visitor_id) ENABLE VALIDATE;
ALTER TABLE permit_application ADD CONSTRAINT fk_permit_application_park
  FOREIGN KEY (park_id) REFERENCES park (park_id) ENABLE VALIDATE;
ALTER TABLE permit_application ADD CONSTRAINT fk_permit_application_permit_type
  FOREIGN KEY (permit_type_id) REFERENCES permit_type (permit_type_id) ENABLE VALIDATE;

ALTER TABLE permit ADD CONSTRAINT pk_permit
  PRIMARY KEY (permit_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE permit ADD CONSTRAINT uq_permit_application
  UNIQUE (application_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE permit ADD CONSTRAINT uq_permit_permit_code
  UNIQUE (permit_code) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE permit ADD CONSTRAINT ck_permit_status
  CHECK (permit_status IN ('ACTIVE','USED','CANCELLED','EXPIRED')) ENABLE VALIDATE;
ALTER TABLE permit ADD CONSTRAINT fk_permit_permit_application
  FOREIGN KEY (application_id) REFERENCES permit_application (application_id) ENABLE VALIDATE;

ALTER TABLE payment ADD CONSTRAINT pk_payment
  PRIMARY KEY (payment_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE payment ADD CONSTRAINT uq_payment_reference
  UNIQUE (payment_reference) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE payment ADD CONSTRAINT ck_payment_amount
  CHECK (amount >= 0) ENABLE VALIDATE;
ALTER TABLE payment ADD CONSTRAINT ck_payment_status
  CHECK (payment_status IN ('PENDING','PAID','FAILED','REFUNDED')) ENABLE VALIDATE;
ALTER TABLE payment ADD CONSTRAINT fk_payment_permit
  FOREIGN KEY (permit_id) REFERENCES permit (permit_id) ENABLE VALIDATE;

ALTER TABLE park_entry ADD CONSTRAINT pk_park_entry
  PRIMARY KEY (entry_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE park_entry ADD CONSTRAINT uq_park_entry_permit
  UNIQUE (permit_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE park_entry ADD CONSTRAINT ck_park_entry_status
  CHECK (entry_status IN ('ENTERED','DENIED','EXITED')) ENABLE VALIDATE;
ALTER TABLE park_entry ADD CONSTRAINT fk_park_entry_permit
  FOREIGN KEY (permit_id) REFERENCES permit (permit_id) ENABLE VALIDATE;

ALTER TABLE conservation_incident ADD CONSTRAINT pk_conservation_incident
  PRIMARY KEY (incident_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE conservation_incident ADD CONSTRAINT ck_conservation_incident_status
  CHECK (incident_status IN ('OPEN','UNDER_REVIEW','RESOLVED')) ENABLE VALIDATE;
ALTER TABLE conservation_incident ADD CONSTRAINT fk_conservation_incident_park
  FOREIGN KEY (park_id) REFERENCES park (park_id) ENABLE VALIDATE;
ALTER TABLE conservation_incident ADD CONSTRAINT fk_conservation_incident_staff_user
  FOREIGN KEY (reported_by) REFERENCES staff_user (staff_id) ON DELETE SET NULL ENABLE VALIDATE;

ALTER TABLE conservation_observation ADD CONSTRAINT pk_conservation_observation
  PRIMARY KEY (observation_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE conservation_observation ADD CONSTRAINT fk_conservation_observation_park
  FOREIGN KEY (park_id) REFERENCES park (park_id) ENABLE VALIDATE;
ALTER TABLE conservation_observation ADD CONSTRAINT fk_conservation_observation_taxon
  FOREIGN KEY (taxon_id) REFERENCES taxon (taxon_id) ENABLE VALIDATE;
ALTER TABLE conservation_observation ADD CONSTRAINT fk_conservation_observation_staff_user
  FOREIGN KEY (recorded_by) REFERENCES staff_user (staff_id) ON DELETE SET NULL ENABLE VALIDATE;

ALTER TABLE occurrence ADD CONSTRAINT pk_occurrence
  PRIMARY KEY (occurrence_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE occurrence ADD CONSTRAINT uq_occurrence_gbif_id
  UNIQUE (gbif_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE occurrence ADD CONSTRAINT ck_occurrence_year
  CHECK (event_year IS NULL OR event_year BETWEEN 1600 AND 2100) ENABLE VALIDATE;
ALTER TABLE occurrence ADD CONSTRAINT ck_occurrence_country_code
  CHECK (country_code IS NULL OR LENGTH(country_code) = 2) ENABLE VALIDATE;
ALTER TABLE occurrence ADD CONSTRAINT fk_occurrence_taxon
  FOREIGN KEY (taxon_id) REFERENCES taxon (taxon_id) ENABLE VALIDATE;
ALTER TABLE occurrence ADD CONSTRAINT fk_occurrence_data_source
  FOREIGN KEY (source_id) REFERENCES data_source (source_id) ENABLE VALIDATE;
ALTER TABLE occurrence ADD CONSTRAINT fk_occurrence_location
  FOREIGN KEY (location_id) REFERENCES location (location_id) ON DELETE SET NULL ENABLE VALIDATE;

ALTER TABLE audit_log ADD CONSTRAINT pk_audit_log
  PRIMARY KEY (audit_id) USING INDEX TABLESPACE NPC_IDX ENABLE VALIDATE;
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_action
  CHECK (action_name IN ('INSERT','UPDATE','DELETE')) ENABLE VALIDATE;

PROMPT === ALL PHASE IV CONSTRAINTS ENABLED AND VALIDATED ===
