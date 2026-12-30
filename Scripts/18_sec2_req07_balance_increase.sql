-- Find balance increases > 10,000

WITH ACCOUNT_CHANGES AS (
    SELECT
        AUDIT_ID,
        RECORD_PK AS ACCOUNT_ID,
        OPERATION_DATE,
        CHANGED_BY,
        TO_NUMBER(
                SUBSTR(
                        OLD_VALUES_JSON,
                        INSTR(OLD_VALUES_JSON, '"BALANCE":') + 10,
                        INSTR(OLD_VALUES_JSON, ',"OPENING_DATE"') - (INSTR(OLD_VALUES_JSON, '"BALANCE":') + 10)
                ),
                '9999999999990D9999',
                'NLS_NUMERIC_CHARACTERS=''.,'''
        ) AS OLD_BALANCE,
        TO_NUMBER(
                SUBSTR(
                        NEW_VALUES_JSON,
                        INSTR(NEW_VALUES_JSON, '"BALANCE":') + 10,
                        INSTR(NEW_VALUES_JSON, ',"OPENING_DATE"') - (INSTR(NEW_VALUES_JSON, '"BALANCE":') + 10)
                ),
                '9999999999990D9999',
                'NLS_NUMERIC_CHARACTERS=''.,'''
        ) AS NEW_BALANCE
    FROM AUDIT_LOG
    WHERE TABLE_NAME = 'ACCOUNT'
      AND OPERATION_TYPE = 'UPDATE'
)
SELECT
    AUDIT_ID,
    ACCOUNT_ID,
    OLD_BALANCE,
    NEW_BALANCE,
    (NEW_BALANCE - OLD_BALANCE) AS INCREASE_AMOUNT,
    CHANGED_BY,
    TO_CHAR(OPERATION_DATE, 'YYYY-MM-DD HH24:MI:SS') AS OPERATION_TIME
FROM ACCOUNT_CHANGES
WHERE (NEW_BALANCE - OLD_BALANCE) > 10000
ORDER BY OPERATION_DATE DESC;

