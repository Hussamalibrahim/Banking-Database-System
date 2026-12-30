--  Switch redo log and verify status

-- Uncomment to force Oracle to switch to the next Redo Log group:
ALTER SYSTEM SWITCH LOGFILE;

SELECT
    GROUP#,
    SEQUENCE#,
    BYTES / 1024 / 1024 AS SIZE_MB,
    STATUS,
    ARCHIVED
FROM V$LOG
ORDER BY GROUP#;

SELECT
    GROUP#,
    MEMBER,
    STATUS
FROM V$LOGFILE
ORDER BY GROUP#, MEMBER;
