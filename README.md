# Banking Database System & Performance Optimization (Oracle 11g XE)

A comprehensive banking database project built on **Oracle Database 11g Express Edition**, featuring relational schema design, PL/SQL business logic, security/auditing triggers, query optimization with composite & covering indexes, and deadlock-safe concurrent transactions.

---

## 🛠️ Tech Stack
- **Database:** Oracle Database 11g Express Edition (XE)
- **Language:** SQL & PL/SQL
- **Client / IDE:** DataGrip
- **Schema Owner:** `HOMEWORKU`

---

## 🗂️ Database Schema
Core banking entities and relationships:
- `CUSTOMER` — Customer profiles and contact details
- `ACCOUNT` — Bank accounts and live balances
- `CUSTOMER_ACCOUNT` — Bridge table linking customers and accounts
- `LOAN` — Issued loans and amounts
- `LOAN_PAYMENT` — Installment payments, statuses, and late fees
- `CARD` — Issued banking cards
- `EXTERNAL_CUSTOMER` — External transfer parties
- `TRANSACTION` — Financial transfer & transaction ledger

---

## ✨ Key Features & Requirements

### 1. Complex Views & Auditing
- **`V_CUSTOMER_LOAN_PAYMENTS`:** Unified view combining customers, loans, and payment history with an `INSTEAD OF` trigger for safe DML operations.
- **JSON Balance Audit Logs:** Tracks `OLD_BALANCE` and `NEW_BALANCE` changes with flag control (`G_SKIP_TRIGGER`) to prevent recursive or unwanted trigger firing.

### 2. Query Optimization & Indexing (`EXPLAIN PLAN`)
- **Composite B-Tree Index (`IDX_LP_CUST_PAYDATE`):**
  - Built on `LOAN_PAYMENT (CUSTOMER_ID, PAYMENT_DATE DESC)` to optimize customer payment history lookups matching both `WHERE` and `ORDER BY DESC`.
  - Updated optimizer statistics via `DBMS_STATS.GATHER_TABLE_STATS(..., CASCADE => TRUE)`.
- **Risk & Collection Report — Covering Indexes (`22_sec2_req10_risk_report_covering.sql`):**
  - Daily report identifying the top 15 late loans (`LATE_FEE > 0`) ranked by total late fees.
  - Designed 3 covering indexes for **Index-Only** access:
    | Index Name | Columns | Purpose |
    | :--- | :--- | :--- |
    | `IDX_LP_COV_LATE` | `(LATE_FEE, LOAN_ID, PAYMENT_DATE)` | Covers `WHERE LATE_FEE > 0`, join key, and aggregations |
    | `IDX_LOAN_COV_CUST_AMT` | `(LOAN_ID, CUSTOMER_ID, LOAN_AMOUNT)` | Covers join keys and loan amount projection |
    | `IDX_CUST_COV_NAME` | `(CUSTOMER_ID, FIRST_NAME, LAST_NAME)` | Covers join key and full name concatenation |
  - Compared execution plans across `REQ10_BEFORE`, `REQ10_AFTER` (CBO auto-selection), and `REQ10_AFTER_FFS` (hinted `INDEX` + `INDEX_FFS` verification on small tables).

### 3. Deadlock Prevention (`INTERNAL_TRANSFER_SAFE`)
- Solves **`ORA-00060: deadlock detected while waiting for resource`** during concurrent opposite-direction transfers (e.g., `101 → 102` and `102 → 101`).
- **Techniques used:**
  - **Canonical Lock Ordering:** Locks accounts in ascending `ACCOUNT_ID` order using `LEAST()` and `GREATEST()` to eliminate circular wait.
  - **Lock Timeout:** Uses `FOR UPDATE WAIT 5` to prevent indefinite blocking (`ORA-30006`).
  - **Savepoint & Retry Loop:** Uses `SAVEPOINT SP_TRANSFER_START` with up to 3 automatic retries on deadlock or timeout exceptions (`PRAGMA EXCEPTION_INIT`).
  - **Input & Balance Validation:** Custom application errors (`-20001` to `-20004`, `-20020`).

### 4. Oracle Architecture & Administration
- Tablespace management (`Permanent`, `Undo`, `Temporary` — `Smallfile` / `Locally Managed`)
- User security via `PROFILE` (password & resource limits) and concurrent `ROLE` assignments
- Dynamic `SGA` & `CBO` statistics management

---

## 🚀 How to Run
1. Connect to your **Oracle 11g XE** instance as `HOMEWORKU` (using DataGrip or SQL*Plus).
2. Run the schema creation and sample data scripts first.
3. Execute the PL/SQL procedures and triggers scripts.
4. Run `22_sec2_req10_risk_report_covering.sql` **section by section** to observe the `EXPLAIN PLAN` differences before and after creating the indexes:
   - First verify `REQ10_BEFORE` (before indexes exist).
   - Create the indexes and gather table stats with `DBMS_STATS`.
   - Compare `REQ10_AFTER` and `REQ10_AFTER_FFS`.
5. Test `INTERNAL_TRANSFER_SAFE` using the verification block at the end of the procedure script (includes `ROLLBACK;` to keep balances clean).

---

## 👨‍💻 Author
Developed as part of an Oracle Database Administration & PL/SQL hands-on project.
