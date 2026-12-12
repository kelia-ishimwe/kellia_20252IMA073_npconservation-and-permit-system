-- National Parks Conservation and Permit System - tablespaces
-- Student: ISHIMWE HAKORIMANA Kellia | ID: 20252IMA073 | Group: B
-- Project: National Parks Conservation and Permit System (NPC)
-- Run as kellia_admin in b_20252ima073_kellia_npc_db after confirming the datafile directory exists.

WHENEVER SQLERROR EXIT SQL.SQLCODE
SET ECHO ON

ALTER SESSION SET CONTAINER = b_20252ima073_kellia_npc_db;

CREATE TABLESPACE npc_data
  DATAFILE 'D:\APP\ORACLE\ORADATA\ORCL\B_20252IMA073_KELLIA_NPC_DB\npc_data01.dbf'
  SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

CREATE TABLESPACE npc_idx
  DATAFILE 'D:\APP\ORACLE\ORADATA\ORCL\B_20252IMA073_KELLIA_NPC_DB\npc_idx01.dbf'
  SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

CREATE TEMPORARY TABLESPACE npc_temp
  TEMPFILE 'D:\APP\ORACLE\ORADATA\ORCL\B_20252IMA073_KELLIA_NPC_DB\npc_temp01.dbf'
  SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

ALTER USER kellia_admin
  DEFAULT TABLESPACE npc_data
  TEMPORARY TABLESPACE npc_temp
  QUOTA UNLIMITED ON npc_data
  QUOTA UNLIMITED ON npc_idx;

SELECT username, default_tablespace, temporary_tablespace
FROM user_users;
