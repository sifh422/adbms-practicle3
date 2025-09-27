-- =====================================================
-- SETUP: Create table and insert test data
-- =====================================================

DROP TABLE IF EXISTS StudentEnrollments;

CREATE TABLE StudentEnrollments (
    student_id INT PRIMARY KEY,
    student_name VARCHAR(100) NOT NULL,
    course_id VARCHAR(10) NOT NULL,
    enrollment_date DATE NOT NULL
);

INSERT INTO StudentEnrollments VALUES
(1, 'Aditya', 'CSE201', '2025-07-01'),
(2, 'Neha', 'CSE202', '2025-07-01'),
(3, 'Vikram', 'CSE203', '2025-07-01');

SELECT 'Initial Table:' AS Status;
SELECT * FROM StudentEnrollments;

-- =====================================================
-- PART A: DEADLOCK SIMULATION
-- =====================================================
-- SESSION 1 (User A) - Run in first session
START TRANSACTION;

UPDATE StudentEnrollments 
SET enrollment_date = '2025-08-01' 
WHERE student_id = 1;
SELECT 'Session 1: Locked student_id = 1' AS Status;
SELECT * FROM StudentEnrollments WHERE student_id = 1;

-- Wait for Session 2 to lock student_id=2
UPDATE StudentEnrollments 
SET enrollment_date = '2025-08-02' 
WHERE student_id = 2;
SELECT 'Session 1: Trying to lock student_id = 2' AS Status;
SELECT * FROM StudentEnrollments WHERE student_id IN (1,2);

COMMIT;

-- SESSION 2 (User B) - Run in second session
START TRANSACTION;

UPDATE StudentEnrollments 
SET enrollment_date = '2025-09-01' 
WHERE student_id = 2;
SELECT 'Session 2: Locked student_id = 2' AS Status;
SELECT * FROM StudentEnrollments WHERE student_id = 2;

-- Wait for Session 1 to lock student_id=1
UPDATE StudentEnrollments 
SET enrollment_date = '2025-09-02' 
WHERE student_id = 1;
SELECT 'Session 2: Trying to lock student_id = 1' AS Status;
SELECT * FROM StudentEnrollments WHERE student_id IN (1,2);

COMMIT;

-- =====================================================
-- PART B: MVCC DEMONSTRATION
-- =====================================================
-- Reset data
UPDATE StudentEnrollments 
SET enrollment_date = '2025-07-01' 
WHERE student_id = 1;

-- SESSION 1 (Reader)
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
START TRANSACTION;

SELECT student_id, student_name, course_id, enrollment_date, 
       'Initial read by User A' AS Action
FROM StudentEnrollments 
WHERE student_id = 1;

-- Pause here, let Session 2 update before continuing

SELECT student_id, student_name, course_id, enrollment_date, 
       'Second read by User A (before commit of Session 2)' AS Action
FROM StudentEnrollments 
WHERE student_id = 1;

COMMIT;

-- SESSION 2 (Writer)
START TRANSACTION;
UPDATE StudentEnrollments 
SET enrollment_date = '2025-08-10' 
WHERE student_id = 1;

SELECT student_id, student_name, course_id, enrollment_date, 
       'Updated by User B' AS Action
FROM StudentEnrollments 
WHERE student_id = 1;
COMMIT;

-- Read after commit
SELECT student_id, student_name, course_id, enrollment_date, 
       'Read after Session 2 commit' AS Action
FROM StudentEnrollments 
WHERE student_id = 1;

-- =====================================================
-- PART C: COMPARISON WITH AND WITHOUT MVCC
-- =====================================================
-- Reset data
UPDATE StudentEnrollments 
SET enrollment_date = '2025-07-01' 
WHERE student_id = 1;

-- SCENARIO 1: With locking (Non-MVCC)
START TRANSACTION;
SELECT student_id, student_name, course_id, enrollment_date, 
       'User A: Locked read' AS Action
FROM StudentEnrollments 
WHERE student_id = 1
FOR UPDATE;

SELECT 'User A: Holding lock...' AS Status;
SELECT * FROM StudentEnrollments WHERE student_id = 1;
COMMIT;

-- SESSION 2
START TRANSACTION;
SELECT 'User B: Attempting update (may be blocked)' AS Status;
UPDATE StudentEnrollments 
SET enrollment_date = '2025-08-15' 
WHERE student_id = 1;
SELECT * FROM StudentEnrollments WHERE student_id = 1;
COMMIT;

-- SCENARIO 2: MVCC (Non-blocking reads)
UPDATE StudentEnrollments 
SET enrollment_date = '2025-07-01' 
WHERE student_id = 1;

SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
START TRANSACTION;

SELECT student_id, student_name, course_id, enrollment_date, 
       'User A: Non-locking read (MVCC)' AS Action
FROM StudentEnrollments 
WHERE student_id = 1;

SELECT 'User A: Still sees old snapshot' AS Status;

SELECT student_id, student_name, course_id, enrollment_date, 
       'User A: Second read (consistent snapshot)' AS Action
FROM StudentEnrollments 
WHERE student_id = 1;
COMMIT;

-- SESSION 2
START TRANSACTION;
UPDATE StudentEnrollments 
SET enrollment_date = '2025-09-20' 
WHERE student_id = 1;

SELECT student_id, student_name, course_id, enrollment_date, 
       'User B: Update completed' AS Action
FROM StudentEnrollments 
WHERE student_id = 1;
COMMIT;

-- =====================================================
-- FINAL OUTPUT
-- =====================================================
SELECT 'Final Table:' AS Status;
SELECT * FROM StudentEnrollments ORDER BY student_id;

-- Show current transaction isolation level
SELECT @@transaction_isolation;
SHOW VARIABLES LIKE 'transaction_isolation';
SHOW VARIABLES LIKE 'innodb_lock_wait_timeout';
