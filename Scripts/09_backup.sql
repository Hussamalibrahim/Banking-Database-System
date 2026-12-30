
-- Run as: Windows CMD (exp / expdp / dir)
--         SYSTEM / HOMEWORKU (SQL checks)
-- Full schema export commands with
--  log file + verification queries

-- NOTE: Run EXP, EXPDP, and DIR inside Windows Command Prompt (CMD) NOT inside Compiler
-- 1) Check tool availability in CMD:
--    exp HELP=Y
--
-- 2) Run full schema export (adjust folder path to an existing folder on your PC;
--    exp homeworku@XE OWNER=HOMEWORKU
--    FILE=C:\OracleBackup\HOMEWORKU_BACKUP.DMP
--    LOG=C:\OracleBackup\HOMEWORKU_BACKUP.LOG
--    GRANTS=Y INDEXES=Y ROWS=Y CONSTRAINTS=Y TRIGGERS=Y CONSISTENT=Y STATISTICS=NONE
--
--
-- 3) Verify generated files in CMD:
--    dir C:\OracleBackup\HOMEWORKU_BACKUP.*
