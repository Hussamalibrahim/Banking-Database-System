-- Create temporary tablespace
CREATE TEMPORARY TABLESPACE homeworktemp
    TEMPFILE
    'C:\ORACLEXE\APP\ORACLE\ORADATA\XE\HOMEWORKTEMP01.DBF'
    SIZE 200M;

-- Make it the main virtual temporary storage for the database
ALTER DATABASE DEFAULT TEMPORARY TABLESPACE homeworktemp;

-- Verify temporary tablespace exist
SELECT
    TABLESPACE_NAME,
    FILE_NAME,
    BYTES / 1024 / 1024 AS SIZE_MB
FROM DBA_TEMP_FILES
WHERE TABLESPACE_NAME = 'HOMEWORKTEMP';


-- Verify temporary tablespace is main temporary storage
SELECT
    PROPERTY_NAME,
    PROPERTY_VALUE
FROM DATABASE_PROPERTIES
WHERE PROPERTY_NAME = 'DEFAULT_TEMP_TABLESPACE';

