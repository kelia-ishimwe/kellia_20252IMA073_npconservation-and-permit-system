-- National Parks Conservation and Permit System - Power BI base-table read access
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run as KELLIA_ADMIN in B_20252IMA073_KELLIA_NPC_DB.
-- Power BI receives SELECT only. No INSERT, UPDATE, or DELETE privileges are granted.
-- Oracle does not support column-level SELECT grants, so identifying columns are masked in views.

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET ECHO ON
SET DEFINE OFF

CREATE OR REPLACE VIEW VW_POWERBI_VISITOR AS
SELECT visitor_id,
       'Visitor-' || TO_CHAR(visitor_id) AS display_name,
       CAST(NULL AS VARCHAR2(160)) AS contact_email,
       CAST(NULL AS VARCHAR2(30)) AS phone,
       created_at
FROM visitor;

CREATE OR REPLACE VIEW VW_POWERBI_STAFF_USER AS
SELECT staff_id,
       'Staff-' || TO_CHAR(staff_id) AS username,
       'Staff-' || TO_CHAR(staff_id) AS full_name,
       role_name
FROM staff_user;

GRANT SELECT ON data_source TO NPC_POWERBI_ROLE;
GRANT SELECT ON park TO NPC_POWERBI_ROLE;
GRANT SELECT ON VW_POWERBI_VISITOR TO NPC_POWERBI_ROLE;
GRANT SELECT ON permit_type TO NPC_POWERBI_ROLE;
GRANT SELECT ON VW_POWERBI_STAFF_USER TO NPC_POWERBI_ROLE;
GRANT SELECT ON location TO NPC_POWERBI_ROLE;
GRANT SELECT ON taxon TO NPC_POWERBI_ROLE;
GRANT SELECT ON annual_park_visit TO NPC_POWERBI_ROLE;
GRANT SELECT ON park_capacity TO NPC_POWERBI_ROLE;
GRANT SELECT ON permit_application TO NPC_POWERBI_ROLE;
GRANT SELECT ON permit TO NPC_POWERBI_ROLE;
GRANT SELECT ON payment TO NPC_POWERBI_ROLE;
GRANT SELECT ON park_entry TO NPC_POWERBI_ROLE;
GRANT SELECT ON conservation_incident TO NPC_POWERBI_ROLE;
GRANT SELECT ON conservation_observation TO NPC_POWERBI_ROLE;
GRANT SELECT ON occurrence TO NPC_POWERBI_ROLE;
GRANT SELECT ON audit_log TO NPC_POWERBI_ROLE;
GRANT SELECT ON holidays TO NPC_POWERBI_ROLE;
GRANT SELECT ON npc_phase6_audit_log TO NPC_POWERBI_ROLE;
GRANT SELECT ON stg_nisr_visit_raw TO NPC_POWERBI_ROLE;
GRANT SELECT ON stg_nisr_visit_clean TO NPC_POWERBI_ROLE;
GRANT SELECT ON stg_gbif_occurrence_raw TO NPC_POWERBI_ROLE;
GRANT SELECT ON stg_gbif_occurrence_clean TO NPC_POWERBI_ROLE;

PROMPT === POWER BI ROLE NOW HAS READ-ONLY ACCESS TO PROJECT TABLES ===