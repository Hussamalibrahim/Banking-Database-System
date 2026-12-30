-- Auto remaining balance & deduct installment using Compound Trigger

DECLARE
    V_START_ID NUMBER;
BEGIN
    SELECT NVL(MAX(PAYMENT_ID), 0) + 1
    INTO V_START_ID
    FROM LOAN_PAYMENT;

    EXECUTE IMMEDIATE
        'CREATE SEQUENCE LOAN_PAYMENT_SEQ START WITH ' || V_START_ID || ' INCREMENT BY 1 NOCACHE';
END;
/

-- Context flag to prevent double deduction when Requirement 05 INSTEAD OF trigger runs

CREATE OR REPLACE PACKAGE PKG_LOAN_PAYMENT_CTX AS
    G_SKIP_TRIGGER BOOLEAN := FALSE;
END PKG_LOAN_PAYMENT_CTX;
/

CREATE OR REPLACE TRIGGER TRG_LOAN_PAYMENT_AUTO
    FOR INSERT ON LOAN_PAYMENT
    COMPOUND TRIGGER

    TYPE T_LOAN_BALANCE_MAP IS TABLE OF NUMBER INDEX BY PLS_INTEGER;
    G_LOAN_REMAINING_BALANCES T_LOAN_BALANCE_MAP;

BEFORE STATEMENT IS
BEGIN
    IF NOT PKG_LOAN_PAYMENT_CTX.G_SKIP_TRIGGER THEN
        FOR REC IN (
            SELECT
                L.LOAN_ID,
                NVL(LATEST_PAYMENT.REMAINING_BALANCE, L.LOAN_AMOUNT) AS CURRENT_BALANCE
            FROM LOAN L
                     LEFT JOIN (
                SELECT LOAN_ID, REMAINING_BALANCE
                FROM (
                         SELECT
                             LOAN_ID,
                             REMAINING_BALANCE,
                             ROW_NUMBER() OVER (
                                 PARTITION BY LOAN_ID
                                 ORDER BY PAYMENT_DATE DESC, PAYMENT_ID DESC
                                 ) AS ROW_NUM
                         FROM LOAN_PAYMENT
                     )
                WHERE ROW_NUM = 1
            ) LATEST_PAYMENT
                               ON L.LOAN_ID = LATEST_PAYMENT.LOAN_ID
            ) LOOP
                G_LOAN_REMAINING_BALANCES(REC.LOAN_ID) := REC.CURRENT_BALANCE;
            END LOOP;
    END IF;
END BEFORE STATEMENT;

    BEFORE EACH ROW IS
        V_LOAN_OWNER_ID         LOAN.CUSTOMER_ID%TYPE;
        V_LOAN_APPROVAL_STATUS  LOAN.APPROVAL_STATUS%TYPE;
        V_LOAN_AMOUNT           LOAN.LOAN_AMOUNT%TYPE;
        V_CURRENT_REMAINING     NUMBER;
        V_ACCOUNT_BALANCE       ACCOUNT.BALANCE%TYPE;
        V_ACCOUNT_OWNER_COUNT   NUMBER;
    BEGIN
        IF NOT PKG_LOAN_PAYMENT_CTX.G_SKIP_TRIGGER THEN

            -- if Client dont enter payment ID its inserted automatically using sequence
            IF :NEW.PAYMENT_ID IS NULL THEN
                :NEW.PAYMENT_ID := LOAN_PAYMENT_SEQ.NEXTVAL;
            END IF;


        -- Check the Mount of Payment is greater than zero
        IF :NEW.PAYMENT_AMOUNT IS NULL OR :NEW.PAYMENT_AMOUNT <= 0 THEN
            RAISE_APPLICATION_ERROR(-20021, 'Payment amount must be greater than zero.');
        END IF;

        -- Check if the Loan exists and get its details and lock it for update
        BEGIN
            SELECT CUSTOMER_ID, APPROVAL_STATUS, LOAN_AMOUNT
            INTO V_LOAN_OWNER_ID, V_LOAN_APPROVAL_STATUS, V_LOAN_AMOUNT
            FROM LOAN
            WHERE LOAN_ID = :NEW.LOAN_ID
                FOR UPDATE;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE_APPLICATION_ERROR(-20022, 'Loan ID ' || :NEW.LOAN_ID || ' does not exist.');
        END;

        -- Check if the Loan belongs to the Customer
        IF :NEW.CUSTOMER_ID IS NULL OR V_LOAN_OWNER_ID <> :NEW.CUSTOMER_ID THEN
            RAISE_APPLICATION_ERROR(-20023, 'Loan ' || :NEW.LOAN_ID ||
                                            ' does not belong to customer ' || :NEW.CUSTOMER_ID || '.');
        END IF;

        -- Check if the Loan is APPROVED
        IF UPPER(TRIM(NVL(V_LOAN_APPROVAL_STATUS, 'UNKNOWN'))) <> 'APPROVED' THEN
            RAISE_APPLICATION_ERROR(-20024, 'Loan ' || :NEW.LOAN_ID ||
                                            ' is not APPROVED (status: ' || V_LOAN_APPROVAL_STATUS || ').');
        END IF;

        -- Check if the Account belongs to the Customer
        SELECT COUNT(*)
        INTO V_ACCOUNT_OWNER_COUNT
        FROM CUSTOMER_ACCOUNT
        WHERE CUSTOMER_ID = :NEW.CUSTOMER_ID
          AND ACCOUNT_ID  = :NEW.ACCOUNT_ID;

        -- Check if client have Account
        IF V_ACCOUNT_OWNER_COUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20025, 'Account ' || :NEW.ACCOUNT_ID ||
                                            ' is not linked to customer ' || :NEW.CUSTOMER_ID || '.');
        END IF;

        -- Get the current remaining balance for the Loan
        IF G_LOAN_REMAINING_BALANCES.EXISTS(:NEW.LOAN_ID) THEN
            V_CURRENT_REMAINING := G_LOAN_REMAINING_BALANCES(:NEW.LOAN_ID);
        ELSE
            V_CURRENT_REMAINING := V_LOAN_AMOUNT;
        END IF;

        -- Check if the Payment Amount exceeds the current remaining balance
        IF :NEW.PAYMENT_AMOUNT > V_CURRENT_REMAINING THEN
            RAISE_APPLICATION_ERROR(-20026,'Payment amount (' || :NEW.PAYMENT_AMOUNT ||
                                           ') exceeds remaining loan balance (' || V_CURRENT_REMAINING || ').');
        END IF;

        -- Get the current balance of the Account
        BEGIN
            SELECT BALANCE
            INTO V_ACCOUNT_BALANCE
            FROM ACCOUNT
            WHERE ACCOUNT_ID = :NEW.ACCOUNT_ID
                FOR UPDATE;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE_APPLICATION_ERROR(-20027, 'Account ID ' || :NEW.ACCOUNT_ID || ' does not exist.');
        END;

        -- Check if the Account has enough money for the Payment Amount
        IF V_ACCOUNT_BALANCE < :NEW.PAYMENT_AMOUNT THEN
            RAISE_APPLICATION_ERROR(-20028, 'Insufficient balance in account '
                || :NEW.ACCOUNT_ID || '. Available: ' ||
                                            V_ACCOUNT_BALANCE || ', Required: ' ||
                                            :NEW.PAYMENT_AMOUNT);
        END IF;

        :NEW.REMAINING_BALANCE := V_CURRENT_REMAINING - :NEW.PAYMENT_AMOUNT;
        :NEW.PAYMENT_DATE := NVL(:NEW.PAYMENT_DATE, SYSDATE);
        :NEW.PAYMENT_STATUS := NVL(:NEW.PAYMENT_STATUS, 'PAID');
        :NEW.LATE_FEE := NVL(:NEW.LATE_FEE, 0);

        G_LOAN_REMAINING_BALANCES(:NEW.LOAN_ID) := :NEW.REMAINING_BALANCE;

        -- Deduct installment amount from paying account
        UPDATE ACCOUNT
        SET BALANCE = BALANCE - :NEW.PAYMENT_AMOUNT
        WHERE ACCOUNT_ID = :NEW.ACCOUNT_ID;
            END IF;

    END BEFORE EACH ROW;

    END TRG_LOAN_PAYMENT_AUTO;
/

SELECT LINE, POSITION, TEXT
FROM USER_ERRORS
WHERE NAME = 'TRG_LOAN_PAYMENT_AUTO'
ORDER BY SEQUENCE;

-- Test Cases (Before / After, then ROLLBACK)
INSERT INTO LOAN_PAYMENT (
    PAYMENT_ID, LOAN_ID, CUSTOMER_ID, ACCOUNT_ID,
    PAYMENT_DATE, PAYMENT_AMOUNT, PAYMENT_STATUS, LATE_FEE, ACCOUNT_CUT_OFF_DATE
)
VALUES (
           NULL, 201, 1, 101,
           SYSDATE, 2500, 'PAID', 0, SYSDATE
       );

SELECT PAYMENT_ID, LOAN_ID, PAYMENT_AMOUNT, REMAINING_BALANCE, PAYMENT_STATUS
FROM LOAN_PAYMENT
WHERE LOAN_ID = 201
ORDER BY PAYMENT_ID;

SELECT ACCOUNT_ID, BALANCE
FROM ACCOUNT
WHERE ACCOUNT_ID = 101;

ROLLBACK;
