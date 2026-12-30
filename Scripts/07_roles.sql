-- PART 1: Create Role & Test Table
CREATE ROLE homework_role;
GRANT CREATE SESSION TO homework_role;

-- Create second user OTHERU as owner of test table
CREATE USER otheru
    IDENTIFIED BY "otheru000"
    DEFAULT TABLESPACE users
    TEMPORARY TABLESPACE temp
    QUOTA 20M ON users;

GRANT CREATE SESSION, CREATE TABLE TO otheru;

-- Create test table inside OTHERU schema and insert sample rows
CREATE TABLE otheru.test_permissions (
                                         id          NUMBER PRIMARY KEY,
                                         description VARCHAR2(100),
                                         amount      NUMBER(10,2)
);

INSERT INTO otheru.test_permissions VALUES (1, 'First test record', 1000);
INSERT INTO otheru.test_permissions VALUES (2, 'Second test record', 2000);
INSERT INTO otheru.test_permissions VALUES (3, 'Third test record', 3000);
COMMIT;

-- Grant SELECT and DML on OTHERU.TEST_PERMISSIONS to HOMEWORK_ROLE
GRANT SELECT, INSERT, UPDATE, DELETE
    ON otheru.test_permissions
    TO homework_role;

-- Assign role to HOMEWORKU
GRANT homework_role TO homeworku;

-- PART 2: Verify Roles & Privileges
SELECT
    GRANTEE,
    GRANTED_ROLE
FROM DBA_ROLE_PRIVS
WHERE GRANTEE IN ('HOMEWORKU', 'OTHERU')
ORDER BY GRANTEE, GRANTED_ROLE;

SELECT
    GRANTEE,
    OWNER,
    TABLE_NAME,
    PRIVILEGE,
    GRANTABLE
FROM DBA_TAB_PRIVS
WHERE GRANTEE = 'HOMEWORK_ROLE'
ORDER BY OWNER, TABLE_NAME, PRIVILEGE;
