
-- PART 3: Proof Tests
-- 1. SELECT test (expect 3 rows)
SELECT * FROM otheru.test_permissions ORDER BY id;

-- 2. INSERT test
INSERT INTO otheru.test_permissions VALUES (4, 'Inserted by HOMEWORKU', 4000);
COMMIT;

-- 3. UPDATE test
UPDATE otheru.test_permissions SET amount = 4500 WHERE id = 4;
COMMIT;
SELECT * FROM otheru.test_permissions WHERE id = 4;

-- 4. DELETE test
DELETE FROM otheru.test_permissions WHERE id = 4;
COMMIT;
SELECT * FROM otheru.test_permissions WHERE id = 4; -- expect 0 rows

-- 5. Index creation test on HOMEWORKU's own table
CREATE TABLE index_test (
                            id   NUMBER,
                            name VARCHAR2(50)
);
CREATE INDEX idx_homework_test ON index_test (id);
