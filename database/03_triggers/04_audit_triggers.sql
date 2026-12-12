-- National Parks Conservation and Permit System - audit triggers
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
CREATE OR REPLACE TRIGGER trg_app_audit
AFTER UPDATE OF application_status ON permit_application
FOR EACH ROW
BEGIN
  INSERT INTO audit_log(table_name, record_key, action_name, details)
  VALUES ('PERMIT_APPLICATION', TO_CHAR(:NEW.application_id), 'UPDATE',
          'Status changed from ' || :OLD.application_status || ' to ' || :NEW.application_status);
END;
/

CREATE OR REPLACE TRIGGER trg_payment_audit
AFTER INSERT OR UPDATE OF payment_status ON payment
FOR EACH ROW
DECLARE
  v_action VARCHAR2(10);
BEGIN
  IF INSERTING THEN
    v_action := 'INSERT';
  ELSE
    v_action := 'UPDATE';
  END IF;
  INSERT INTO audit_log(table_name, record_key, action_name, details)
  VALUES ('PAYMENT', TO_CHAR(:NEW.payment_id),
          v_action,
          'Payment status=' || :NEW.payment_status);
END;
/

CREATE OR REPLACE TRIGGER trg_incident_audit
AFTER INSERT OR UPDATE ON conservation_incident
FOR EACH ROW
DECLARE
  v_action VARCHAR2(10);
BEGIN
  IF INSERTING THEN
    v_action := 'INSERT';
  ELSE
    v_action := 'UPDATE';
  END IF;
  INSERT INTO audit_log(table_name, record_key, action_name, details)
  VALUES ('CONSERVATION_INCIDENT', TO_CHAR(:NEW.incident_id),
          v_action,
          'Conservation incident recorded/updated');
END;
/
