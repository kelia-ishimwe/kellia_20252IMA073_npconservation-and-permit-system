-- National Parks Conservation and Permit System - Phase VI audit tables
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run once as KELLIA_ADMIN after Phase V installation.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET DEFINE OFF

CREATE TABLE holidays (
  holiday_date DATE
    CONSTRAINT nn_holidays_holiday_date NOT NULL,
  holiday_name VARCHAR2(160)
    CONSTRAINT nn_holidays_holiday_name NOT NULL,
  jurisdiction VARCHAR2(80) DEFAULT 'RWANDA'
    CONSTRAINT nn_holidays_jurisdiction NOT NULL,
  source_reference VARCHAR2(500),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP
    CONSTRAINT nn_holidays_created_at NOT NULL,
  created_by VARCHAR2(128) DEFAULT SYS_CONTEXT('USERENV', 'SESSION_USER')
    CONSTRAINT nn_holidays_created_by NOT NULL,
  CONSTRAINT pk_holidays PRIMARY KEY (holiday_date)
    USING INDEX TABLESPACE NPC_IDX,
  CONSTRAINT ck_holidays_midnight CHECK (holiday_date = TRUNC(holiday_date))
) TABLESPACE NPC_DATA;

CREATE TABLE npc_phase6_audit_log (
  audit_id NUMBER GENERATED ALWAYS AS IDENTITY
    CONSTRAINT nn_p6_audit_id NOT NULL,
  username VARCHAR2(128)
    CONSTRAINT nn_p6_audit_username NOT NULL,
  event_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP
    CONSTRAINT nn_p6_audit_event_at NOT NULL,
  policy_date DATE
    CONSTRAINT nn_p6_audit_policy_date NOT NULL,
  table_name VARCHAR2(30)
    CONSTRAINT nn_p6_audit_table_name NOT NULL,
  operation_name VARCHAR2(10)
    CONSTRAINT nn_p6_audit_operation NOT NULL,
  result VARCHAR2(7)
    CONSTRAINT nn_p6_audit_result NOT NULL,
  reason VARCHAR2(80)
    CONSTRAINT nn_p6_audit_reason NOT NULL,
  request_id VARCHAR2(64),
  rows_affected NUMBER(10),
  CONSTRAINT pk_npc_phase6_audit_log PRIMARY KEY (audit_id)
    USING INDEX TABLESPACE NPC_IDX,
  CONSTRAINT ck_p6_audit_operation
    CHECK (operation_name IN ('INSERT', 'UPDATE', 'DELETE')),
  CONSTRAINT ck_p6_audit_result
    CHECK (result IN ('ALLOWED', 'DENIED')),
  CONSTRAINT ck_p6_audit_rows
    CHECK (rows_affected IS NULL OR rows_affected >= 0)
) TABLESPACE NPC_DATA;

CREATE INDEX ix_p6_audit_request
  ON npc_phase6_audit_log (request_id, event_at)
  TABLESPACE NPC_IDX;

CREATE INDEX ix_p6_audit_date
  ON npc_phase6_audit_log (policy_date, table_name, operation_name)
  TABLESPACE NPC_IDX;

PROMPT === PHASE VI HOLIDAYS AND AUDIT TABLES CREATED ===
