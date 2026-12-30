-- Prevent, detect & reproduce ORA-00060 concurrent deadlock

-- Canonical Lock Ordering + WAIT + Retry
CREATE OR REPLACE PROCEDURE INTERNAL_TRANSFER_SAFE (
    P_SENDER_ACCOUNT   IN NUMBER,
    P_RECEIVER_ACCOUNT IN NUMBER,
    P_AMOUNT           IN NUMBER
)
IS
    E_DEADLOCK     EXCEPTION;
    E_BUSY_TIMEOUT EXCEPTION;
    PRAGMA EXCEPTION_INIT(E_DEADLOCK, -60);
    PRAGMA EXCEPTION_INIT(E_BUSY_TIMEOUT, -30006);

    V_FIRST_ID     NUMBER;
    V_SECOND_ID    NUMBER;
    V_FIRST_BAL    NUMBER;
    V_SECOND_BAL   NUMBER;
    V_SENDER_BAL   NUMBER;

    V_ATTEMPTS     PLS_INTEGER := 0;
    V_MAX_ATTEMPTS CONSTANT PLS_INTEGER := 3;
BEGIN
    IF P_AMOUNT IS NULL OR P_AMOUNT <= 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Transfer amount must be greater than zero.');
    END IF;

    IF P_SENDER_ACCOUNT = P_RECEIVER_ACCOUNT THEN
        RAISE_APPLICATION_ERROR(-20002, 'Sender and receiver accounts must be different.');
    END IF;

    -- Always lock accounts in ascending ACCOUNT_ID order to prevent circular wait
    V_FIRST_ID  := LEAST(P_SENDER_ACCOUNT, P_RECEIVER_ACCOUNT);
    V_SECOND_ID := GREATEST(P_SENDER_ACCOUNT, P_RECEIVER_ACCOUNT);

    LOOP
        V_ATTEMPTS := V_ATTEMPTS + 1;
        SAVEPOINT SP_TRANSFER_START;
        BEGIN

            BEGIN
                SELECT BALANCE
                INTO V_FIRST_BAL
                FROM ACCOUNT
                WHERE ACCOUNT_ID = V_FIRST_ID
                FOR UPDATE WAIT 5;
            EXCEPTION
                WHEN NO_DATA_FOUND THEN
                    RAISE_APPLICATION_ERROR(-20004, 'Account does not exist: ' || V_FIRST_ID);
            END;

            BEGIN
                SELECT BALANCE
                INTO V_SECOND_BAL
                FROM ACCOUNT
                WHERE ACCOUNT_ID = V_SECOND_ID
                FOR UPDATE WAIT 5;
            EXCEPTION
                WHEN NO_DATA_FOUND THEN
                    RAISE_APPLICATION_ERROR(-20004, 'Account does not exist: ' || V_SECOND_ID);
            END;

            V_SENDER_BAL := CASE
                WHEN P_SENDER_ACCOUNT = V_FIRST_ID THEN V_FIRST_BAL
                ELSE V_SECOND_BAL
            END;

            IF V_SENDER_BAL < P_AMOUNT THEN
                ROLLBACK TO SP_TRANSFER_START;
                RAISE_APPLICATION_ERROR(-20003, 'Insufficient account balance.');
            END IF;

            UPDATE ACCOUNT
            SET BALANCE = BALANCE - P_AMOUNT
            WHERE ACCOUNT_ID = P_SENDER_ACCOUNT;

            UPDATE ACCOUNT
            SET BALANCE = BALANCE + P_AMOUNT
            WHERE ACCOUNT_ID = P_RECEIVER_ACCOUNT;

            INSERT INTO TRANSACTION (
                TRANSACTION_ID, TRANSACTION_DATE, TRANSACTION_TYPE,
                AMOUNT, DESCRIPTION, SENDER_ACCOUNT_ID, RECEIVER_ACCOUNT_ID
            )
            VALUES (
                TRANSACTION_SEQ.NEXTVAL, SYSDATE, 'TRANSFER',
                P_AMOUNT, 'Safe internal account transfer',
                P_SENDER_ACCOUNT, P_RECEIVER_ACCOUNT
            );

            EXIT;


        EXCEPTION
            WHEN E_DEADLOCK OR E_BUSY_TIMEOUT THEN
                ROLLBACK TO SP_TRANSFER_START;
                IF V_ATTEMPTS >= V_MAX_ATTEMPTS THEN
                    RAISE_APPLICATION_ERROR(-20020,
                        'Transfer aborted after ' || V_MAX_ATTEMPTS ||
                        ' retries due to lock contention or deadlock.');
                END IF;
        END;
    END LOOP;
END;
/

SELECT LINE, POSITION, TEXT
FROM USER_ERRORS
WHERE NAME = 'INTERNAL_TRANSFER_SAFE'
ORDER BY SEQUENCE;

-- Quick single-session verification (DataGrip-compatible anonymous block)
BEGIN
    INTERNAL_TRANSFER_SAFE(101, 102, 500);
    INTERNAL_TRANSFER_SAFE(102, 101, 300);
END;
/

SELECT ACCOUNT_ID, BALANCE
FROM ACCOUNT
WHERE ACCOUNT_ID IN (101, 102)
ORDER BY ACCOUNT_ID;

ROLLBACK;

