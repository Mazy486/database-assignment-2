-- ============================================================================
-- Assignment 2 - Database Systems (MS SQL Server)
-- Bakery Shop Management System (BakeryShopDB)
-- Comprehensive Verification & Demo Test Suite for All 4 Members
--
-- Aligned 100% with "Introduction of Ass2.docx" Grading Criteria:
--   - MEMBER 1: Section 1.1 (Tables, PK/FK/CHECK) & Section 2.1 (PRODUCT CRUD SPs)
--   - MEMBER 2: Section 1.2 Part 1 (First 10 Tables) & Section 2.2 (2 Trigger Sets)
--   - MEMBER 3: Section 1.2 Part 2 (Last 10 Tables)  & Section 2.3 (2 Query SPs)
--   - MEMBER 4: Section 2.4 (2 Scalar Functions with CURSOR + IF + WHILE)
--   - SECTION 3 (Application Implementation 3.1, 3.2, 3.3): Manual UI Checklist at EOF
--
-- Safety & Re-runnability:
--   * Uses dedicated TEST_* IDs and rolled-back / cleaned-up test blocks.
--   * Never alters or deletes real sample data (PRD001..PRD010, RECIPE_ITEM, etc.).
--   * Run AFTER all 7 setup/seed/code scripts in README.md.
-- ============================================================================
USE BakeryShopDB;
GO

SET NOCOUNT ON;
GO

-- ============================================================================
-- SETUP: Test Results Ledger & Pre-run Cleanup of Leftover TEST_* Records
-- ============================================================================
DROP TABLE IF EXISTS #TestResults;
CREATE TABLE #TestResults (
    Test_id      INT IDENTITY(1,1) PRIMARY KEY,
    Member       VARCHAR(20)   NOT NULL,
    Criterion    VARCHAR(40)   NOT NULL,
    Test_case    NVARCHAR(200) NOT NULL,
    Status       VARCHAR(10)   NOT NULL,   -- PASS / FAIL
    Detail       NVARCHAR(500) NULL
);

DELETE FROM dbo.ORDER_DISCOUNT   WHERE Order_discount_id LIKE 'TEST_%';
DELETE FROM dbo.ORDER_ITEM       WHERE Order_id LIKE 'TEST_%';
DELETE FROM dbo.SALE_ORDER       WHERE Order_id LIKE 'TEST_%';
DELETE FROM dbo.PROMOTION_CODE   WHERE Promotion_id LIKE 'TEST_%';
DELETE FROM dbo.DAILY_STOCK      WHERE Stock_id LIKE 'TEST_%';
DELETE FROM dbo.PRODUCT_ALLERGEN WHERE Product_id LIKE 'TEST_%';
DELETE FROM dbo.RECIPE_ITEM      WHERE Product_id LIKE 'TEST_%';
DELETE FROM dbo.PRODUCT          WHERE Product_id LIKE 'TEST_%';

-- Capture baseline ingredient stock to verify full restoration after Trigger tests
DROP TABLE IF EXISTS #BaselineIngredients;
SELECT Ingredient_id, Total_qty
INTO #BaselineIngredients
FROM dbo.INGREDIENT;

-- ============================================================================
-- ============================================================================
-- MEMBER 1: Tech Lead / DB Architect
--   - Section 1.1 (2 pts): All 20 Tables, PKs, FKs, UNIQUE, CHECK constraints
--   - Section 2.1 (1 pt) : sp_InsertProduct, sp_UpdateProduct, sp_DeleteProduct
-- ============================================================================
-- ============================================================================

-- M1-1.1a: Verify all 20 designed tables exist
DECLARE @TableCount INT;
SELECT @TableCount = COUNT(*)
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_TYPE = 'BASE TABLE'
  AND TABLE_NAME IN (
      'EMPLOYEE', 'EMPLOYEE_PHONE', 'CASHIER', 'KITCHEN_STAFF',
      'KITCHEN_MANAGER', 'ADMIN', 'ACTIVITY_LOG', 'SUPPLIER',
      'INGREDIENT', 'PRODUCT', 'PRODUCT_ALLERGEN', 'RECIPE_ITEM',
      'PURCHASE', 'PURCHASE_ITEM', 'DAILY_STOCK', 'PROMOTION_CODE',
      'COUNTER_POLICY', 'SALE_ORDER', 'ORDER_ITEM', 'ORDER_DISCOUNT'
  );

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 1', '1.1 Table Creation',
    N'All 20 designed tables exist in dbo schema',
    CASE WHEN @TableCount = 20 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'Found ', @TableCount, N'/20 tables')
);

-- M1-1.1b: Verify PK, FK, UNIQUE, CHECK constraints exist
DECLARE @CheckCount INT, @FkCount INT, @UqCount INT;
SELECT @CheckCount = COUNT(*) FROM sys.check_constraints WHERE is_ms_shipped = 0;
SELECT @FkCount    = COUNT(*) FROM sys.foreign_keys      WHERE is_ms_shipped = 0;
SELECT @UqCount    = COUNT(*) FROM sys.key_constraints   WHERE type = 'UQ';

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 1', '1.1 Constraints',
    N'PK, FK, UNIQUE, and CHECK constraints are defined in DDL',
    CASE WHEN @CheckCount >= 18 AND @FkCount >= 20 AND @UqCount >= 5 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'CHECK=', @CheckCount, N', FK=', @FkCount, N', UNIQUE=', @UqCount)
);

-- M1-1.1c: Static CHECK constraint enforcement (Role, NoSelfSupervision, PositivePrice, DailyStock Balance, ExclusiveOrigin)
DECLARE @ErrMsg NVARCHAR(500);

-- Check 1: CK_Employee_Role
BEGIN TRY
    INSERT INTO dbo.EMPLOYEE (Employee_id, User_id, Fullname, Username, Password, Role)
    VALUES ('TEST_EMP', 'TEST_USR', N'Invalid Role', 'test.role', 'HASH', 'Intern');
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '1.1 CHECK', N'CK_Employee_Role blocks invalid Role', 'FAIL', N'Insert succeeded unexpectedly');
END TRY
BEGIN CATCH
    SET @ErrMsg = ERROR_MESSAGE();
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '1.1 CHECK', N'CK_Employee_Role blocks invalid Role',
            CASE WHEN @ErrMsg LIKE '%CK_Employee_Role%' THEN 'PASS' ELSE 'FAIL' END, @ErrMsg);
END CATCH;

-- Check 2: CK_Employee_NoSelfSupervision
BEGIN TRY
    INSERT INTO dbo.EMPLOYEE (Employee_id, User_id, Fullname, Username, Password, Role, Super_id)
    VALUES ('TEST_EMP', 'TEST_USR', N'Self Super', 'test.self', 'HASH', 'Admin', 'TEST_EMP');
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '1.1 CHECK', N'CK_Employee_NoSelfSupervision blocks Super_id = Employee_id', 'FAIL', N'Insert succeeded unexpectedly');
END TRY
BEGIN CATCH
    SET @ErrMsg = ERROR_MESSAGE();
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '1.1 CHECK', N'CK_Employee_NoSelfSupervision blocks Super_id = Employee_id',
            CASE WHEN @ErrMsg LIKE '%CK_Employee_NoSelfSupervision%' THEN 'PASS' ELSE 'FAIL' END, @ErrMsg);
END CATCH;

-- Check 3: CK_DailyStock_Balance
BEGIN TRY
    INSERT INTO dbo.DAILY_STOCK (Stock_id, Stock_date, Stock_type, Qty_made, Qty_remain, Qty_held, Qty_discard, Qty_sold, Product_id, kitchen_staff_id)
    VALUES ('TEST_STK_BAD', '2026-12-01', 'Surplus', 10, 5, 0, 0, 0, 'PRD001', 'EMP016');
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '1.1 CHECK', N'CK_DailyStock_Balance blocks unbalanced quantities', 'FAIL', N'Insert succeeded unexpectedly');
END TRY
BEGIN CATCH
    SET @ErrMsg = ERROR_MESSAGE();
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '1.1 CHECK', N'CK_DailyStock_Balance blocks unbalanced quantities',
            CASE WHEN @ErrMsg LIKE '%CK_DailyStock_Balance%' THEN 'PASS' ELSE 'FAIL' END, @ErrMsg);
END CATCH;

-- Check 4: CK_OrderDiscount_ExclusiveOrigin (both Promotion_id & Policy_id NOT NULL)
BEGIN TRY
    INSERT INTO dbo.ORDER_DISCOUNT (Order_discount_id, Discount_amount, Promotion_id, Policy_id, Order_id)
    VALUES ('TEST_OD_BAD', 1000.00, 'PRM001', 'POL001', 'ORD001');
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '1.1 CHECK', N'CK_OrderDiscount_ExclusiveOrigin blocks dual discount origin', 'FAIL', N'Insert succeeded unexpectedly');
END TRY
BEGIN CATCH
    SET @ErrMsg = ERROR_MESSAGE();
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '1.1 CHECK', N'CK_OrderDiscount_ExclusiveOrigin blocks dual discount origin',
            CASE WHEN @ErrMsg LIKE '%CK_OrderDiscount_ExclusiveOrigin%' THEN 'PASS' ELSE 'FAIL' END, @ErrMsg);
END CATCH;

-- Clean up in case any check failed and inserted a row
DELETE FROM dbo.ORDER_DISCOUNT WHERE Order_discount_id = 'TEST_OD_BAD';
DELETE FROM dbo.DAILY_STOCK    WHERE Stock_id = 'TEST_STK_BAD';
DELETE FROM dbo.EMPLOYEE       WHERE Employee_id = 'TEST_EMP';

-- M1-2.1a: sp_InsertProduct valid insert
BEGIN TRY
    EXEC dbo.sp_InsertProduct 'TEST_PRD01', N'Test Matcha Croissant', N'Piece', N'Pastry', 35000.00;
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_InsertProduct', N'Valid insert creates TEST_PRD01',
            CASE WHEN EXISTS (SELECT 1 FROM dbo.PRODUCT WHERE Product_id = 'TEST_PRD01' AND List_price = 35000.00) THEN 'PASS' ELSE 'FAIL' END,
            N'Inserted TEST_PRD01 at 35000.00');
END TRY
BEGIN CATCH
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_InsertProduct', N'Valid insert creates TEST_PRD01', 'FAIL', ERROR_MESSAGE());
END CATCH;

-- M1-2.1b: sp_InsertProduct validation error cases (50001..50008)
DECLARE @ErrNum INT;

-- 50001: Empty ID
BEGIN TRY
    EXEC dbo.sp_InsertProduct '', N'Some Cake', N'Piece', N'Cake', 10000;
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_InsertProduct', N'Reject empty Product_id (50001)', 'FAIL', N'Expected 50001');
END TRY
BEGIN CATCH
    SELECT @ErrNum = ERROR_NUMBER(), @ErrMsg = ERROR_MESSAGE();
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_InsertProduct', N'Reject empty Product_id (50001)',
            CASE WHEN @ErrNum = 50001 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Err ', @ErrNum, N': ', @ErrMsg));
END CATCH;

-- 50002: Invalid characters in ID
BEGIN TRY
    EXEC dbo.sp_InsertProduct 'PRD BAD!', N'Some Cake', N'Piece', N'Cake', 10000;
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_InsertProduct', N'Reject invalid chars in Product_id (50002)', 'FAIL', N'Expected 50002');
END TRY
BEGIN CATCH
    SELECT @ErrNum = ERROR_NUMBER(), @ErrMsg = ERROR_MESSAGE();
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_InsertProduct', N'Reject invalid chars in Product_id (50002)',
            CASE WHEN @ErrNum = 50002 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Err ', @ErrNum, N': ', @ErrMsg));
END CATCH;

-- 50003: Duplicate Product_id
BEGIN TRY
    EXEC dbo.sp_InsertProduct 'TEST_PRD01', N'Unique Name', N'Piece', N'Cake', 10000;
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_InsertProduct', N'Reject duplicate Product_id (50003)', 'FAIL', N'Expected 50003');
END TRY
BEGIN CATCH
    SELECT @ErrNum = ERROR_NUMBER(), @ErrMsg = ERROR_MESSAGE();
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_InsertProduct', N'Reject duplicate Product_id (50003)',
            CASE WHEN @ErrNum = 50003 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Err ', @ErrNum, N': ', @ErrMsg));
END CATCH;

-- 50005: Duplicate Name
BEGIN TRY
    EXEC dbo.sp_InsertProduct 'TEST_PRD_DUPNAME', N'Test Matcha Croissant', N'Piece', N'Pastry', 10000;
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_InsertProduct', N'Reject duplicate product Name (50005)', 'FAIL', N'Expected 50005');
END TRY
BEGIN CATCH
    SELECT @ErrNum = ERROR_NUMBER(), @ErrMsg = ERROR_MESSAGE();
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_InsertProduct', N'Reject duplicate product Name (50005)',
            CASE WHEN @ErrNum = 50005 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Err ', @ErrNum, N': ', @ErrMsg));
END CATCH;

-- 50008: List_price <= 0
BEGIN TRY
    EXEC dbo.sp_InsertProduct 'TEST_PRD_BADP', N'Zero Price Cake', N'Piece', N'Cake', 0;
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_InsertProduct', N'Reject List_price <= 0 (50008)', 'FAIL', N'Expected 50008');
END TRY
BEGIN CATCH
    SELECT @ErrNum = ERROR_NUMBER(), @ErrMsg = ERROR_MESSAGE();
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_InsertProduct', N'Reject List_price <= 0 (50008)',
            CASE WHEN @ErrNum = 50008 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Err ', @ErrNum, N': ', @ErrMsg));
END CATCH;

-- M1-2.1c: sp_UpdateProduct valid update
BEGIN TRY
    EXEC dbo.sp_UpdateProduct 'TEST_PRD01', N'Test Butter Croissant', N'Box', N'Cake', 42000.00;
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_UpdateProduct', N'Valid update modifies Name, Unit, Group, and Price',
            CASE WHEN EXISTS (
                SELECT 1 FROM dbo.PRODUCT
                WHERE Product_id = 'TEST_PRD01' AND Name = N'Test Butter Croissant'
                  AND Unit = N'Box' AND Product_group = N'Cake' AND List_price = 42000.00
            ) THEN 'PASS' ELSE 'FAIL' END,
            N'Updated TEST_PRD01 -> Box / Cake / 42000.00');
END TRY
BEGIN CATCH
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_UpdateProduct', N'Valid update modifies Name, Unit, Group, and Price', 'FAIL', ERROR_MESSAGE());
END CATCH;

-- M1-2.1d: sp_UpdateProduct error cases (50012 non-existent ID, 50014 duplicate Name, 50017 invalid price)
BEGIN TRY
    EXEC dbo.sp_UpdateProduct 'PRD_NOT_EXIST', N'Any Name', N'Piece', N'Cake', 10000;
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_UpdateProduct', N'Reject non-existent Product_id (50012)', 'FAIL', N'Expected 50012');
END TRY
BEGIN CATCH
    SELECT @ErrNum = ERROR_NUMBER(), @ErrMsg = ERROR_MESSAGE();
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_UpdateProduct', N'Reject non-existent Product_id (50012)',
            CASE WHEN @ErrNum = 50012 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Err ', @ErrNum, N': ', @ErrMsg));
END CATCH;

BEGIN TRY
    EXEC dbo.sp_UpdateProduct 'TEST_PRD01', N'Classic French Baguette', N'Box', N'Cake', 42000;
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_UpdateProduct', N'Reject Name used by another product (50014)', 'FAIL', N'Expected 50014');
END TRY
BEGIN CATCH
    SELECT @ErrNum = ERROR_NUMBER(), @ErrMsg = ERROR_MESSAGE();
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_UpdateProduct', N'Reject Name used by another product (50014)',
            CASE WHEN @ErrNum = 50014 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Err ', @ErrNum, N': ', @ErrMsg));
END CATCH;

BEGIN TRY
    EXEC dbo.sp_UpdateProduct 'TEST_PRD01', N'Test Butter Croissant', N'Box', N'Cake', -500;
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_UpdateProduct', N'Reject List_price <= 0 (50017)', 'FAIL', N'Expected 50017');
END TRY
BEGIN CATCH
    SELECT @ErrNum = ERROR_NUMBER(), @ErrMsg = ERROR_MESSAGE();
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_UpdateProduct', N'Reject List_price <= 0 (50017)',
            CASE WHEN @ErrNum = 50017 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Err ', @ErrNum, N': ', @ErrMsg));
END CATCH;

-- M1-2.1e: sp_DeleteProduct blocks product referenced in ORDER_ITEM (50023)
BEGIN TRY
    EXEC dbo.sp_DeleteProduct 'PRD001';
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_DeleteProduct', N'Block delete if referenced in ORDER_ITEM (50023)', 'FAIL', N'Expected 50023');
END TRY
BEGIN CATCH
    SELECT @ErrNum = ERROR_NUMBER(), @ErrMsg = ERROR_MESSAGE();
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_DeleteProduct', N'Block delete if referenced in ORDER_ITEM (50023)',
            CASE WHEN @ErrNum = 50023 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Err ', @ErrNum, N': ', @ErrMsg));
END CATCH;

-- M1-2.1f: sp_DeleteProduct blocks product referenced in DAILY_STOCK (50024), then allows draft delete with cascade
INSERT INTO dbo.DAILY_STOCK (Stock_id, Stock_date, Stock_type, Qty_made, Qty_remain, Qty_held, Qty_discard, Qty_sold, Product_id, kitchen_staff_id)
VALUES ('TEST_STK_DEL', '2026-12-01', 'Surplus', 5, 5, 0, 0, 0, 'TEST_PRD01', 'EMP016');

BEGIN TRY
    EXEC dbo.sp_DeleteProduct 'TEST_PRD01';
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_DeleteProduct', N'Block delete if referenced in DAILY_STOCK (50024)', 'FAIL', N'Expected 50024');
END TRY
BEGIN CATCH
    SELECT @ErrNum = ERROR_NUMBER(), @ErrMsg = ERROR_MESSAGE();
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_DeleteProduct', N'Block delete if referenced in DAILY_STOCK (50024)',
            CASE WHEN @ErrNum = 50024 THEN 'PASS' ELSE 'FAIL' END, CONCAT(N'Err ', @ErrNum, N': ', @ErrMsg));
END CATCH;

-- Remove batch & attach draft RECIPE_ITEM + PRODUCT_ALLERGEN to prove allowed delete + ON DELETE CASCADE
DELETE FROM dbo.DAILY_STOCK WHERE Stock_id = 'TEST_STK_DEL';
INSERT INTO dbo.RECIPE_ITEM      (Product_id, Ingredient_id, Qty_per_unit) VALUES ('TEST_PRD01', 'ING001', 0.100);
INSERT INTO dbo.PRODUCT_ALLERGEN (Product_id, Allergen)                    VALUES ('TEST_PRD01', N'Gluten');

BEGIN TRY
    EXEC dbo.sp_DeleteProduct 'TEST_PRD01';
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_DeleteProduct', N'Allow delete for draft product + cascade RECIPE_ITEM & PRODUCT_ALLERGEN',
            CASE WHEN NOT EXISTS (SELECT 1 FROM dbo.PRODUCT          WHERE Product_id = 'TEST_PRD01')
                  AND NOT EXISTS (SELECT 1 FROM dbo.RECIPE_ITEM      WHERE Product_id = 'TEST_PRD01')
                  AND NOT EXISTS (SELECT 1 FROM dbo.PRODUCT_ALLERGEN WHERE Product_id = 'TEST_PRD01')
                 THEN 'PASS' ELSE 'FAIL' END,
            N'TEST_PRD01 and cascaded draft children deleted cleanly');
END TRY
BEGIN CATCH
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 1', '2.1 sp_DeleteProduct', N'Allow delete for draft product + cascade RECIPE_ITEM & PRODUCT_ALLERGEN', 'FAIL', ERROR_MESSAGE());
END CATCH;

-- ============================================================================
-- ============================================================================
-- MEMBER 2: Trigger & Data Engineer
--   - Section 1.2 Part 1 (0.5 pt): Sample data >= 5 rows for first 10 tables
--   - Section 2.2 (1 pt): Trigger 1 (Ingredient Consumption) & Trigger 2 (B -> A)
-- ============================================================================
-- ============================================================================

-- M2-1.2a: Row count >= 5 for all 10 tables assigned to Member 2
DECLARE @M2MinRows INT;
SELECT @M2MinRows = MIN(C) FROM (
    SELECT COUNT(*) AS C FROM dbo.EMPLOYEE
    UNION ALL SELECT COUNT(*) FROM dbo.EMPLOYEE_PHONE
    UNION ALL SELECT COUNT(*) FROM dbo.CASHIER
    UNION ALL SELECT COUNT(*) FROM dbo.KITCHEN_STAFF
    UNION ALL SELECT COUNT(*) FROM dbo.KITCHEN_MANAGER
    UNION ALL SELECT COUNT(*) FROM dbo.ADMIN
    UNION ALL SELECT COUNT(*) FROM dbo.SUPPLIER
    UNION ALL SELECT COUNT(*) FROM dbo.INGREDIENT
    UNION ALL SELECT COUNT(*) FROM dbo.PRODUCT
    UNION ALL SELECT COUNT(*) FROM dbo.ACTIVITY_LOG
) AS T;

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 2', '1.2 Sample Data (1-10)',
    N'First 10 tables all have >= 5 rows',
    CASE WHEN @M2MinRows >= 5 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'Minimum row count across first 10 tables = ', @M2MinRows)
);

-- M2-1.2b: Edge cases in sample data (inactive staff, zero stock ING012, low stock ING011, NULL Reason)
INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 2', '1.2 Sample Data (1-10)',
    N'Boundary cases present (inactive staff, low/zero ingredient stock, NULL log reason)',
    CASE WHEN EXISTS (SELECT 1 FROM dbo.EMPLOYEE WHERE Is_active = 0)
          AND EXISTS (SELECT 1 FROM dbo.INGREDIENT WHERE Ingredient_id = 'ING012' AND Total_qty = 0)
          AND EXISTS (SELECT 1 FROM dbo.INGREDIENT WHERE Ingredient_id = 'ING011' AND Total_qty > 0 AND Total_qty < 1)
          AND EXISTS (SELECT 1 FROM dbo.ACTIVITY_LOG WHERE Reason IS NULL)
         THEN 'PASS' ELSE 'FAIL' END,
    N'Checked inactive staff, ING011/ING012 stock levels, and ACTIVITY_LOG.Reason'
);

-- Prepare isolated test products & recipes for Trigger 1 (leaving PRD001..PRD010 untouched!)
EXEC dbo.sp_InsertProduct 'TEST_PRD_BREAD', N'Trigger Test Bread',  N'Loaf', N'Bread',    20000;
EXEC dbo.sp_InsertProduct 'TEST_PRD_LOW',   N'Trigger Test Matcha', N'Cup',  N'Beverage', 40000;

INSERT INTO dbo.RECIPE_ITEM (Product_id, Ingredient_id, Qty_per_unit)
VALUES
    ('TEST_PRD_BREAD', 'ING001', 0.250),
    ('TEST_PRD_BREAD', 'ING010', 0.005),
    ('TEST_PRD_LOW',   'ING011', 0.020);  -- ING011 currently has 0.250 kg -> max 12 cups

DECLARE @BeforeIng1 DECIMAL(18,3), @BeforeIng10 DECIMAL(18,3), @BeforeIng11 DECIMAL(18,3);
SELECT @BeforeIng1  = Total_qty FROM dbo.INGREDIENT WHERE Ingredient_id = 'ING001';
SELECT @BeforeIng10 = Total_qty FROM dbo.INGREDIENT WHERE Ingredient_id = 'ING010';
SELECT @BeforeIng11 = Total_qty FROM dbo.INGREDIENT WHERE Ingredient_id = 'ING011';

-- M2-2.2.1a: INSERT Fresh batch deducts ingredients
INSERT INTO dbo.DAILY_STOCK (Stock_id, Stock_date, Stock_type, Qty_made, Qty_remain, Qty_held, Qty_discard, Qty_sold, Product_id, kitchen_staff_id)
VALUES ('TEST_STK01', '2026-12-01', 'Fresh', 20, 20, 0, 0, 0, 'TEST_PRD_BREAD', 'EMP016');

DECLARE @AfterIns1 DECIMAL(18,3), @AfterIns10 DECIMAL(18,3);
SELECT @AfterIns1  = Total_qty FROM dbo.INGREDIENT WHERE Ingredient_id = 'ING001';
SELECT @AfterIns10 = Total_qty FROM dbo.INGREDIENT WHERE Ingredient_id = 'ING010';

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 2', '2.2.1 Trigger 1 (INSERT)',
    N'INSERT Fresh batch (20 units) deducts 5.000 kg ING001 and 0.100 kg ING010',
    CASE WHEN @AfterIns1 = @BeforeIng1 - 5.000 AND @AfterIns10 = @BeforeIng10 - 0.100 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'ING001: ', @BeforeIng1, N' -> ', @AfterIns1, N'; ING010: ', @BeforeIng10, N' -> ', @AfterIns10)
);

-- M2-2.2.1b: INSERT Surplus batch does NOT deduct ingredients
INSERT INTO dbo.DAILY_STOCK (Stock_id, Stock_date, Stock_type, Qty_made, Qty_remain, Qty_held, Qty_discard, Qty_sold, Product_id, kitchen_staff_id)
VALUES ('TEST_STK02', '2026-12-01', 'Surplus', 5, 5, 0, 0, 0, 'TEST_PRD_BREAD', 'EMP016');

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 2', '2.2.1 Trigger 1 (Surplus)',
    N'INSERT Surplus batch does NOT deduct ingredients again',
    CASE WHEN (SELECT Total_qty FROM dbo.INGREDIENT WHERE Ingredient_id = 'ING001') = @AfterIns1 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'ING001 remained ', @AfterIns1)
);

-- M2-2.2.1c: UPDATE Fresh Qty_made (20 -> 30) deducts only difference (+10), and non-Qty_made update is no-op
UPDATE dbo.DAILY_STOCK SET Qty_made = 30, Qty_remain = 30 WHERE Stock_id = 'TEST_STK01';
DECLARE @AfterUpd1 DECIMAL(18,3) = (SELECT Total_qty FROM dbo.INGREDIENT WHERE Ingredient_id = 'ING001');

UPDATE dbo.DAILY_STOCK SET Qty_remain = 25, Qty_sold = 5 WHERE Stock_id = 'TEST_STK01';
DECLARE @AfterSaleUpd1 DECIMAL(18,3) = (SELECT Total_qty FROM dbo.INGREDIENT WHERE Ingredient_id = 'ING001');

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 2', '2.2.1 Trigger 1 (UPDATE)',
    N'UPDATE Qty_made (20->30) adjusts delta (-2.500 kg); Qty_sold update leaves stock unchanged',
    CASE WHEN @AfterUpd1 = @BeforeIng1 - 7.500 AND @AfterSaleUpd1 = @AfterUpd1 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'After Qty_made=30: ', @AfterUpd1, N'; After Qty_sold=5: ', @AfterSaleUpd1)
);

-- Reset TEST_STK01 balance before cleanup/further tests
UPDATE dbo.DAILY_STOCK SET Qty_remain = 30, Qty_sold = 0 WHERE Stock_id = 'TEST_STK01';

-- M2-2.2.1d: INSERT Fresh batch exceeding stock (20 cups need 0.400 kg > 0.250 kg) must THROW 50010 & rollback
BEGIN TRY
    INSERT INTO dbo.DAILY_STOCK (Stock_id, Stock_date, Stock_type, Qty_made, Qty_remain, Qty_held, Qty_discard, Qty_sold, Product_id, kitchen_staff_id)
    VALUES ('TEST_STK_FAIL', '2026-12-01', 'Fresh', 20, 20, 0, 0, 0, 'TEST_PRD_LOW', 'EMP017');
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 2', '2.2.1 Trigger 1 (Block)', N'INSERT Fresh exceeding stock throws 50010 & rolls back', 'FAIL', N'Insert succeeded unexpectedly');
END TRY
BEGIN CATCH
    SELECT @ErrNum = ERROR_NUMBER(), @ErrMsg = ERROR_MESSAGE();
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 2', '2.2.1 Trigger 1 (Block)', N'INSERT Fresh exceeding stock throws 50010 & rolls back',
            CASE WHEN @ErrNum = 50010 AND (SELECT Total_qty FROM dbo.INGREDIENT WHERE Ingredient_id = 'ING011') = @BeforeIng11 THEN 'PASS' ELSE 'FAIL' END,
            CONCAT(N'Err ', @ErrNum, N': ', @ErrMsg));
END CATCH;

-- M2-2.2.1e: UPDATE Fresh batch exceeding stock must THROW 50010 & rollback
INSERT INTO dbo.DAILY_STOCK (Stock_id, Stock_date, Stock_type, Qty_made, Qty_remain, Qty_held, Qty_discard, Qty_sold, Product_id, kitchen_staff_id)
VALUES ('TEST_STK03', '2026-12-01', 'Fresh', 5, 5, 0, 0, 0, 'TEST_PRD_LOW', 'EMP017'); -- consumes 0.100 kg (0.150 left)

BEGIN TRY
    UPDATE dbo.DAILY_STOCK SET Qty_made = 20, Qty_remain = 20 WHERE Stock_id = 'TEST_STK03';
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 2', '2.2.1 Trigger 1 (Block)', N'UPDATE Fresh exceeding stock throws 50010 & rolls back', 'FAIL', N'Update succeeded unexpectedly');
END TRY
BEGIN CATCH
    SELECT @ErrNum = ERROR_NUMBER(), @ErrMsg = ERROR_MESSAGE();
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 2', '2.2.1 Trigger 1 (Block)', N'UPDATE Fresh exceeding stock throws 50010 & rolls back',
            CASE WHEN @ErrNum = 50010 AND (SELECT Total_qty FROM dbo.INGREDIENT WHERE Ingredient_id = 'ING011') = @BeforeIng11 - 0.100 THEN 'PASS' ELSE 'FAIL' END,
            CONCAT(N'Err ', @ErrNum, N': ', @ErrMsg));
END CATCH;

-- M2-2.2.1f: DELETE Fresh batches restores exact original stock
DELETE FROM dbo.DAILY_STOCK WHERE Stock_id IN ('TEST_STK01', 'TEST_STK02', 'TEST_STK03');

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 2', '2.2.1 Trigger 1 (DELETE)',
    N'DELETE Fresh batches restores all ingredient quantities to baseline',
    CASE WHEN (SELECT Total_qty FROM dbo.INGREDIENT WHERE Ingredient_id = 'ING001') = @BeforeIng1
          AND (SELECT Total_qty FROM dbo.INGREDIENT WHERE Ingredient_id = 'ING010') = @BeforeIng10
          AND (SELECT Total_qty FROM dbo.INGREDIENT WHERE Ingredient_id = 'ING011') = @BeforeIng11
         THEN 'PASS' ELSE 'FAIL' END,
    N'ING001, ING010, and ING011 restored to exact pre-test levels'
);

-- M2-2.2.2: Derived Attribute Chain B -> A (ORDER_ITEM.Final_price -> SALE_ORDER.Total_amount)
INSERT INTO dbo.PROMOTION_CODE (Promotion_id, Code, Discount_type, Discount_value, Valid_from, Valid_to, Product_scope, Status, admin_id)
VALUES ('TEST_PRM01', 'TEST_PROMO', 'Fixed', 15000.00, '2026-01-01', '2026-12-31', N'Storewide', 'Active', 'EMP001');

INSERT INTO dbo.DAILY_STOCK (Stock_id, Stock_date, Stock_type, Qty_made, Qty_remain, Qty_held, Qty_discard, Qty_sold, Product_id, kitchen_staff_id)
VALUES
    ('TEST_STK04A', '2026-12-01', 'Surplus', 10, 10, 0, 0, 0, 'TEST_PRD_BREAD', 'EMP016'),
    ('TEST_STK04B', '2026-12-01', 'Surplus', 10, 10, 0, 0, 0, 'TEST_PRD_LOW',   'EMP017');

INSERT INTO dbo.SALE_ORDER (Order_id, Customer_name, Customer_phone, Order_type, Status, Payment_method, cashier_id)
VALUES ('TEST_ORD01', N'Trigger Test Buyer', '0909998877', 'Walk-in', 'New', 'Cash', 'EMP011');

-- 2.2.2a: INSERT ORDER_ITEM passing Final_price = 0.00 -> must compute Final_price FIRST, then Total_amount
INSERT INTO dbo.ORDER_ITEM (Order_id, Line_no, Qty, Unit_price, Final_price, Product_id, Stock_id)
VALUES
    ('TEST_ORD01', 1, 2, 25000.00, 0.00, 'TEST_PRD_BREAD', 'TEST_STK04A'), -- B1 = 50,000
    ('TEST_ORD01', 2, 1, 48000.00, 0.00, 'TEST_PRD_LOW',   'TEST_STK04B'); -- B2 = 48,000 -> A = 98,000

DECLARE @FP1 DECIMAL(18,2) = (SELECT Final_price FROM dbo.ORDER_ITEM WHERE Order_id = 'TEST_ORD01' AND Line_no = 1);
DECLARE @FP2 DECIMAL(18,2) = (SELECT Final_price FROM dbo.ORDER_ITEM WHERE Order_id = 'TEST_ORD01' AND Line_no = 2);
DECLARE @Tot DECIMAL(18,2) = (SELECT Total_amount FROM dbo.SALE_ORDER WHERE Order_id = 'TEST_ORD01');

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 2', '2.2.2 Trigger 2 (INSERT)',
    N'INSERT ORDER_ITEM computes Final_price (B) first, then Total_amount (A = 98,000)',
    CASE WHEN @FP1 = 50000.00 AND @FP2 = 48000.00 AND @Tot = 98000.00 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'B1=', @FP1, N', B2=', @FP2, N', A=', @Tot)
);

-- 2.2.2b: INSERT ORDER_DISCOUNT (15,000) -> Total_amount = 83,000
INSERT INTO dbo.ORDER_DISCOUNT (Order_discount_id, Discount_amount, Promotion_id, Policy_id, Order_id)
VALUES ('TEST_OD01', 15000.00, 'TEST_PRM01', NULL, 'TEST_ORD01');
SET @Tot = (SELECT Total_amount FROM dbo.SALE_ORDER WHERE Order_id = 'TEST_ORD01');

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 2', '2.2.2 Trigger 2 (Discount)',
    N'INSERT ORDER_DISCOUNT (15,000) updates Total_amount to 83,000',
    CASE WHEN @Tot = 83000.00 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'Total_amount=', @Tot)
);

-- 2.2.2c: UPDATE ORDER_ITEM Qty (2 -> 4) -> B1 = 100,000, A = 133,000
UPDATE dbo.ORDER_ITEM SET Qty = 4 WHERE Order_id = 'TEST_ORD01' AND Line_no = 1;
SET @FP1 = (SELECT Final_price FROM dbo.ORDER_ITEM WHERE Order_id = 'TEST_ORD01' AND Line_no = 1);
SET @Tot = (SELECT Total_amount FROM dbo.SALE_ORDER WHERE Order_id = 'TEST_ORD01');

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 2', '2.2.2 Trigger 2 (UPDATE Item)',
    N'UPDATE ORDER_ITEM Qty (2->4) updates Final_price=100,000 and Total_amount=133,000',
    CASE WHEN @FP1 = 100000.00 AND @Tot = 133000.00 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'B1=', @FP1, N', A=', @Tot)
);

-- 2.2.2d: UPDATE ORDER_DISCOUNT (15,000 -> 20,000) -> A = 128,000
UPDATE dbo.ORDER_DISCOUNT SET Discount_amount = 20000.00 WHERE Order_discount_id = 'TEST_OD01';
SET @Tot = (SELECT Total_amount FROM dbo.SALE_ORDER WHERE Order_id = 'TEST_ORD01');

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 2', '2.2.2 Trigger 2 (UPDATE Disc)',
    N'UPDATE ORDER_DISCOUNT (15,000->20,000) updates Total_amount=128,000',
    CASE WHEN @Tot = 128000.00 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'Total_amount=', @Tot)
);

-- 2.2.2e: DELETE ORDER_ITEM Line 2 (48,000) -> A = 80,000
DELETE FROM dbo.ORDER_ITEM WHERE Order_id = 'TEST_ORD01' AND Line_no = 2;
SET @Tot = (SELECT Total_amount FROM dbo.SALE_ORDER WHERE Order_id = 'TEST_ORD01');

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 2', '2.2.2 Trigger 2 (DELETE Item)',
    N'DELETE ORDER_ITEM (48,000) updates Total_amount=80,000',
    CASE WHEN @Tot = 80000.00 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'Total_amount=', @Tot)
);

-- 2.2.2f: DELETE ORDER_DISCOUNT -> A = 100,000
DELETE FROM dbo.ORDER_DISCOUNT WHERE Order_discount_id = 'TEST_OD01';
SET @Tot = (SELECT Total_amount FROM dbo.SALE_ORDER WHERE Order_id = 'TEST_ORD01');

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 2', '2.2.2 Trigger 2 (DELETE Disc)',
    N'DELETE ORDER_DISCOUNT restores Total_amount=100,000',
    CASE WHEN @Tot = 100000.00 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'Total_amount=', @Tot)
);

-- Clean up Member 2 test fixtures
DELETE FROM dbo.ORDER_ITEM     WHERE Order_id LIKE 'TEST_%';
DELETE FROM dbo.SALE_ORDER     WHERE Order_id LIKE 'TEST_%';
DELETE FROM dbo.PROMOTION_CODE WHERE Promotion_id LIKE 'TEST_%';
DELETE FROM dbo.DAILY_STOCK    WHERE Stock_id LIKE 'TEST_%';
DELETE FROM dbo.RECIPE_ITEM    WHERE Product_id LIKE 'TEST_%';
DELETE FROM dbo.PRODUCT        WHERE Product_id LIKE 'TEST_%';

-- ============================================================================
-- ============================================================================
-- MEMBER 3: Query & List UI Dev
--   - Section 1.2 Part 2 (0.5 pt): Sample data >= 5 rows for last 10 tables
--   - Section 2.3 (1 pt): sp_SearchProductStock & sp_RevenueByProductGroup
-- ============================================================================
-- ============================================================================

-- M3-1.2a: Row count >= 5 for all 10 tables assigned to Member 3
DECLARE @M3MinRows INT;
SELECT @M3MinRows = MIN(C) FROM (
    SELECT COUNT(*) AS C FROM dbo.RECIPE_ITEM
    UNION ALL SELECT COUNT(*) FROM dbo.PRODUCT_ALLERGEN
    UNION ALL SELECT COUNT(*) FROM dbo.PURCHASE
    UNION ALL SELECT COUNT(*) FROM dbo.PURCHASE_ITEM
    UNION ALL SELECT COUNT(*) FROM dbo.PROMOTION_CODE
    UNION ALL SELECT COUNT(*) FROM dbo.COUNTER_POLICY
    UNION ALL SELECT COUNT(*) FROM dbo.DAILY_STOCK
    UNION ALL SELECT COUNT(*) FROM dbo.SALE_ORDER
    UNION ALL SELECT COUNT(*) FROM dbo.ORDER_ITEM
    UNION ALL SELECT COUNT(*) FROM dbo.ORDER_DISCOUNT
) AS T;

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 3', '1.2 Sample Data (11-20)',
    N'Last 10 tables all have >= 5 rows',
    CASE WHEN @M3MinRows >= 5 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'Minimum row count across last 10 tables = ', @M3MinRows)
);

-- M3-1.2b: Cross-table consistency checks (0 anomalies allowed)
DECLARE @OrderTotalMismatch INT, @ProductStockMismatch INT, @QtySoldMismatch INT;

SELECT @OrderTotalMismatch = COUNT(*)
FROM dbo.SALE_ORDER so
LEFT JOIN (SELECT Order_id, SUM(Final_price) AS S FROM dbo.ORDER_ITEM GROUP BY Order_id) i ON i.Order_id = so.Order_id
LEFT JOIN (SELECT Order_id, SUM(Discount_amount) AS S FROM dbo.ORDER_DISCOUNT GROUP BY Order_id) d ON d.Order_id = so.Order_id
WHERE so.Total_amount <> ISNULL(i.S, 0) - ISNULL(d.S, 0);

SELECT @ProductStockMismatch = COUNT(*)
FROM dbo.ORDER_ITEM oi
JOIN dbo.DAILY_STOCK ds ON ds.Stock_id = oi.Stock_id
WHERE ds.Product_id <> oi.Product_id;

SELECT @QtySoldMismatch = COUNT(*)
FROM dbo.DAILY_STOCK ds
LEFT JOIN (
    SELECT oi.Stock_id, SUM(oi.Qty) AS Q
    FROM dbo.ORDER_ITEM oi
    JOIN dbo.SALE_ORDER so ON so.Order_id = oi.Order_id
    WHERE so.Status = 'Completed'
    GROUP BY oi.Stock_id
) x ON x.Stock_id = ds.Stock_id
WHERE ds.Qty_sold <> ISNULL(x.Q, 0);

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 3', '1.2 Consistency',
    N'Zero mismatches in SALE_ORDER.Total_amount, Stock_id->Product_id, and Qty_sold',
    CASE WHEN @OrderTotalMismatch = 0 AND @ProductStockMismatch = 0 AND @QtySoldMismatch = 0 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'TotalMismatch=', @OrderTotalMismatch, N', StockProdMismatch=', @ProductStockMismatch, N', QtySoldMismatch=', @QtySoldMismatch)
);

-- Capture output of Proc 1 & Proc 2 into temp tables to assert exact results
DROP TABLE IF EXISTS #SearchOut;
CREATE TABLE #SearchOut (
    Product_id    VARCHAR(20),
    Name          NVARCHAR(120),
    Unit          NVARCHAR(30),
    Product_group NVARCHAR(50),
    List_price    DECIMAL(18, 2),
    Stock_id      VARCHAR(20),
    Stock_date    DATE,
    Stock_type    VARCHAR(20),
    Qty_made      INT,
    Qty_sold      INT,
    Qty_remain    INT
);

-- M3-2.3a: sp_SearchProductStock default (all products & batches)
INSERT INTO #SearchOut EXEC dbo.sp_SearchProductStock;
INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 3', '2.3 sp_SearchProductStock',
    N'Default query returns 12 batch rows across 10 products',
    CASE WHEN (SELECT COUNT(*) FROM #SearchOut) = 12
          AND (SELECT COUNT(DISTINCT Product_id) FROM #SearchOut) = 10 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'Rows=', (SELECT COUNT(*) FROM #SearchOut), N', DistinctProducts=', (SELECT COUNT(DISTINCT Product_id) FROM #SearchOut))
);

-- M3-2.3b: Filter by Product_group = 'Cake' & sort by price DESC
TRUNCATE TABLE #SearchOut;
INSERT INTO #SearchOut EXEC dbo.sp_SearchProductStock @Product_group = N'Cake', @Sort_by = 'price', @Sort_desc = 1;
DECLARE @TopCake VARCHAR(20) = (SELECT TOP (1) Product_id FROM #SearchOut);
INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 3', '2.3 sp_SearchProductStock',
    N'Filter Cake + Sort price DESC returns 3 items starting with PRD007 (380k)',
    CASE WHEN (SELECT COUNT(*) FROM #SearchOut) = 3 AND @TopCake = 'PRD007' THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'Rows=', (SELECT COUNT(*) FROM #SearchOut), N', First=', @TopCake)
);

-- M3-2.3c: Keyword + Date range filter ('Baguette' on 2026-11-30 -> STK003, STK010)
TRUNCATE TABLE #SearchOut;
INSERT INTO #SearchOut EXEC dbo.sp_SearchProductStock
    @Keyword = N'Baguette', @From_date = '2026-11-30', @To_date = '2026-11-30', @Sort_by = 'date', @Sort_desc = 1;
INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 3', '2.3 sp_SearchProductStock',
    N'Keyword Baguette + Date 2026-11-30 returns STK003 & STK010',
    CASE WHEN (SELECT COUNT(*) FROM #SearchOut) = 2
          AND NOT EXISTS (SELECT 1 FROM #SearchOut WHERE Stock_id NOT IN ('STK003', 'STK010')) THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'Rows=', (SELECT COUNT(*) FROM #SearchOut))
);

-- M3-2.3d: sp_SearchProductStock parameter validation (50031, 50032, 50033, 50034)
BEGIN TRY
    EXEC dbo.sp_SearchProductStock @Min_price = -1;
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 3', '2.3 sp_SearchProductStock', N'Reject negative Min_price (50031)', 'FAIL', N'Expected 50031');
END TRY
BEGIN CATCH
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 3', '2.3 sp_SearchProductStock', N'Reject negative Min_price (50031)',
            CASE WHEN ERROR_NUMBER() = 50031 THEN 'PASS' ELSE 'FAIL' END, ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.sp_SearchProductStock @Min_price = 100000, @Max_price = 50000;
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 3', '2.3 sp_SearchProductStock', N'Reject Min_price > Max_price (50032)', 'FAIL', N'Expected 50032');
END TRY
BEGIN CATCH
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 3', '2.3 sp_SearchProductStock', N'Reject Min_price > Max_price (50032)',
            CASE WHEN ERROR_NUMBER() = 50032 THEN 'PASS' ELSE 'FAIL' END, ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.sp_SearchProductStock @From_date = '2026-12-01', @To_date = '2026-11-01';
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 3', '2.3 sp_SearchProductStock', N'Reject From_date > To_date (50033)', 'FAIL', N'Expected 50033');
END TRY
BEGIN CATCH
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 3', '2.3 sp_SearchProductStock', N'Reject From_date > To_date (50033)',
            CASE WHEN ERROR_NUMBER() = 50033 THEN 'PASS' ELSE 'FAIL' END, ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.sp_SearchProductStock @Sort_by = 'invalid_col';
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 3', '2.3 sp_SearchProductStock', N'Reject invalid Sort_by (50034)', 'FAIL', N'Expected 50034');
END TRY
BEGIN CATCH
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 3', '2.3 sp_SearchProductStock', N'Reject invalid Sort_by (50034)',
            CASE WHEN ERROR_NUMBER() = 50034 THEN 'PASS' ELSE 'FAIL' END, ERROR_MESSAGE());
END CATCH;

DROP TABLE IF EXISTS #RevOut;
CREATE TABLE #RevOut (
    Product_group    NVARCHAR(50),
    Total_orders     INT,
    Total_qty_sold   INT,
    Total_revenue    DECIMAL(18, 2),
    Avg_line_revenue DECIMAL(18, 2)
);

-- M3-2.3e: sp_RevenueByProductGroup default ('Completed')
INSERT INTO #RevOut EXEC dbo.sp_RevenueByProductGroup;
INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 3', '2.3 sp_RevenueByProductGroup',
    N'Default Completed revenue aggregates 4 product groups accurately',
    CASE WHEN (SELECT COUNT(*) FROM #RevOut) = 4
          AND (SELECT Total_revenue FROM #RevOut WHERE Product_group = N'Cake')     = 895000.00
          AND (SELECT Total_revenue FROM #RevOut WHERE Product_group = N'Bread')    = 440000.00
          AND (SELECT Total_revenue FROM #RevOut WHERE Product_group = N'Pastry')   = 244000.00
          AND (SELECT Total_revenue FROM #RevOut WHERE Product_group = N'Beverage') = 112000.00
         THEN 'PASS' ELSE 'FAIL' END,
    N'Cake=895k, Bread=440k, Pastry=244k, Beverage=112k'
);

-- M3-2.3f: sp_RevenueByProductGroup HAVING & WHERE filters
TRUNCATE TABLE #RevOut;
INSERT INTO #RevOut EXEC dbo.sp_RevenueByProductGroup @Min_revenue = 300000, @Min_orders = 3;
INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 3', '2.3 sp_RevenueByProductGroup',
    N'HAVING Min_revenue=300k AND Min_orders=3 filters to Cake & Bread only',
    CASE WHEN (SELECT COUNT(*) FROM #RevOut) = 2
          AND NOT EXISTS (SELECT 1 FROM #RevOut WHERE Product_group NOT IN (N'Cake', N'Bread')) THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'Groups returned=', (SELECT COUNT(*) FROM #RevOut))
);

TRUNCATE TABLE #RevOut;
INSERT INTO #RevOut EXEC dbo.sp_RevenueByProductGroup @Status = 'Cancelled';
INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 3', '2.3 sp_RevenueByProductGroup',
    N'WHERE Status=Cancelled returns Pastry (ORD009 = 170,000)',
    CASE WHEN (SELECT COUNT(*) FROM #RevOut) = 1
          AND EXISTS (SELECT 1 FROM #RevOut WHERE Product_group = N'Pastry' AND Total_revenue = 170000.00) THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'Groups returned=', (SELECT COUNT(*) FROM #RevOut))
);

-- M3-2.3g: sp_RevenueByProductGroup parameter validation (50041..50044)
BEGIN TRY
    EXEC dbo.sp_RevenueByProductGroup @Status = 'Done';
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 3', '2.3 sp_RevenueByProductGroup', N'Reject invalid Status (50041)', 'FAIL', N'Expected 50041');
END TRY
BEGIN CATCH
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 3', '2.3 sp_RevenueByProductGroup', N'Reject invalid Status (50041)',
            CASE WHEN ERROR_NUMBER() = 50041 THEN 'PASS' ELSE 'FAIL' END, ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.sp_RevenueByProductGroup @From_date = '2026-12-01', @To_date = '2026-11-01';
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 3', '2.3 sp_RevenueByProductGroup', N'Reject From_date > To_date (50042)', 'FAIL', N'Expected 50042');
END TRY
BEGIN CATCH
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 3', '2.3 sp_RevenueByProductGroup', N'Reject From_date > To_date (50042)',
            CASE WHEN ERROR_NUMBER() = 50042 THEN 'PASS' ELSE 'FAIL' END, ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.sp_RevenueByProductGroup @Min_revenue = -10;
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 3', '2.3 sp_RevenueByProductGroup', N'Reject negative Min_revenue (50043)', 'FAIL', N'Expected 50043');
END TRY
BEGIN CATCH
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 3', '2.3 sp_RevenueByProductGroup', N'Reject negative Min_revenue (50043)',
            CASE WHEN ERROR_NUMBER() = 50043 THEN 'PASS' ELSE 'FAIL' END, ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    EXEC dbo.sp_RevenueByProductGroup @Min_orders = -1;
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 3', '2.3 sp_RevenueByProductGroup', N'Reject negative Min_orders (50044)', 'FAIL', N'Expected 50044');
END TRY
BEGIN CATCH
    INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
    VALUES ('Member 3', '2.3 sp_RevenueByProductGroup', N'Reject negative Min_orders (50044)',
            CASE WHEN ERROR_NUMBER() = 50044 THEN 'PASS' ELSE 'FAIL' END, ERROR_MESSAGE());
END CATCH;

-- ============================================================================
-- ============================================================================
-- MEMBER 4: Function & Analytics Dev
--   - Section 2.4 (1 pt): fn_MaxBakeableQty & fn_ProductSellThroughRate
--                         (CURSOR + IF + WHILE + SQL Query + Input Validation)
-- ============================================================================
-- ============================================================================

-- M4-2.4a: Cross-check fn_MaxBakeableQty against set-based MIN(FLOOR(...)) for all products with recipes
DECLARE @BakeMismatch INT;
SELECT @BakeMismatch = COUNT(*)
FROM (
    SELECT r.Product_id,
           CAST(MIN(FLOOR(i.Total_qty / r.Qty_per_unit)) AS INT) AS ExpectedQty,
           dbo.fn_MaxBakeableQty(r.Product_id) AS ActualQty
    FROM dbo.RECIPE_ITEM AS r
    JOIN dbo.INGREDIENT  AS i ON i.Ingredient_id = r.Ingredient_id
    GROUP BY r.Product_id
) AS cmp
WHERE cmp.ExpectedQty <> cmp.ActualQty;

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 4', '2.4 fn_MaxBakeableQty',
    N'Cursor output matches set-based MIN(FLOOR(Stock/Qty_per_unit)) for all recipes (PRD007=82)',
    CASE WHEN @BakeMismatch = 0 AND dbo.fn_MaxBakeableQty('PRD007') = 82 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'Mismatches=', @BakeMismatch, N', PRD007=', dbo.fn_MaxBakeableQty('PRD007'))
);

-- M4-2.4b: Out-of-stock bottleneck returns 0 (using temporary TEST_PRD_OOS with ING012 = 0.000)
EXEC dbo.sp_InsertProduct 'TEST_PRD_OOS', N'Test Almond Tart', N'Piece', N'Pastry', 35000;
INSERT INTO dbo.RECIPE_ITEM (Product_id, Ingredient_id, Qty_per_unit)
VALUES ('TEST_PRD_OOS', 'ING002', 0.050),
       ('TEST_PRD_OOS', 'ING012', 0.020); -- ING012 has 0.000 kg

DECLARE @OosQty INT = dbo.fn_MaxBakeableQty('TEST_PRD_OOS');
INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 4', '2.4 fn_MaxBakeableQty',
    N'Out-of-stock ingredient (ING012 = 0) breaks loop and returns 0',
    CASE WHEN @OosQty = 0 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'Returned ', @OosQty)
);
EXEC dbo.sp_DeleteProduct 'TEST_PRD_OOS';

-- M4-2.4c: fn_MaxBakeableQty input validation codes (-1, -2, -3)
INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 4', '2.4 fn_MaxBakeableQty',
    N'Input validation returns -1 (empty/NULL), -2 (missing ID), -3 (no recipe)',
    CASE WHEN dbo.fn_MaxBakeableQty('')       = -1
          AND dbo.fn_MaxBakeableQty(NULL)     = -1
          AND dbo.fn_MaxBakeableQty('PRD999') = -2
          AND dbo.fn_MaxBakeableQty('PRD009') = -3
         THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'empty=', dbo.fn_MaxBakeableQty(''), N', null=', dbo.fn_MaxBakeableQty(NULL),
           N', missing=', dbo.fn_MaxBakeableQty('PRD999'), N', no_recipe=', dbo.fn_MaxBakeableQty('PRD009'))
);

-- M4-2.4d: fn_ProductSellThroughRate normal cases (2026-11-29..2026-11-30)
DECLARE @R1 DECIMAL(6,2) = dbo.fn_ProductSellThroughRate('PRD001', '2026-11-29', '2026-11-30'); -- (3+10+6)/42 = 45.24
DECLARE @R7 DECIMAL(6,2) = dbo.fn_ProductSellThroughRate('PRD007', '2026-11-29', '2026-11-30'); -- (1+2)/4     = 75.00
DECLARE @R9 DECIMAL(6,2) = dbo.fn_ProductSellThroughRate('PRD009', '2026-11-29', '2026-11-30'); -- 2/40        =  5.00

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 4', '2.4 fn_SellThroughRate',
    N'Sell-through rate matches Fresh+Surplus math (PRD001=45.24%, PRD007=75.00%, PRD009=5.00%)',
    CASE WHEN @R1 = 45.24 AND @R7 = 75.00 AND @R9 = 5.00 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'PRD001=', @R1, N'%, PRD007=', @R7, N'%, PRD009=', @R9, N'%')
);

-- M4-2.4e: fn_ProductSellThroughRate caps rate at 100.00% when Surplus pushes Sold > Fresh Made
EXEC dbo.sp_InsertProduct 'TEST_PRD_CAP', N'Test Cap Product', N'Piece', N'Pastry', 25000;
INSERT INTO dbo.DAILY_STOCK (Stock_id, Stock_date, Stock_type, Qty_made, Qty_remain, Qty_held, Qty_discard, Qty_sold, Product_id, kitchen_staff_id)
VALUES
    ('TEST_STK_CAP1', '2026-12-01', 'Fresh',   5, 1, 0, 0, 4, 'TEST_PRD_CAP', 'EMP016'),
    ('TEST_STK_CAP2', '2026-12-01', 'Surplus', 4, 1, 0, 0, 3, 'TEST_PRD_CAP', 'EMP016');

DECLARE @RCap DECIMAL(6,2) = dbo.fn_ProductSellThroughRate('TEST_PRD_CAP', '2026-12-01', '2026-12-01');
INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 4', '2.4 fn_SellThroughRate',
    N'Surplus + Fresh ratio > 100% is capped cleanly at 100.00%',
    CASE WHEN @RCap = 100.00 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'Returned ', @RCap, N'%')
);
DELETE FROM dbo.DAILY_STOCK WHERE Stock_id LIKE 'TEST_STK_CAP%';
EXEC dbo.sp_DeleteProduct 'TEST_PRD_CAP';

-- M4-2.4f: fn_ProductSellThroughRate input validation codes (-1, -2, -3, -4, -5)
DECLARE @C1 DECIMAL(6,2) = dbo.fn_ProductSellThroughRate(NULL,     '2026-11-29', '2026-11-30'); -- -1
DECLARE @C2 DECIMAL(6,2) = dbo.fn_ProductSellThroughRate('PRD999', '2026-11-29', '2026-11-30'); -- -2
DECLARE @C3 DECIMAL(6,2) = dbo.fn_ProductSellThroughRate('PRD001', '2026-10-01', '2026-10-31'); -- -3
DECLARE @C4 DECIMAL(6,2) = dbo.fn_ProductSellThroughRate('PRD001', '2026-12-01', '2026-11-01'); -- -4
DECLARE @C5 DECIMAL(6,2) = dbo.fn_ProductSellThroughRate('PRD001', '2025-01-01', '2026-11-30'); -- -5

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'Member 4', '2.4 fn_SellThroughRate',
    N'Input validation returns -1, -2, -3 (no Fresh batches), -4 (bad range), -5 (>366 days)',
    CASE WHEN @C1 = -1 AND @C2 = -2 AND @C3 = -3 AND @C4 = -4 AND @C5 = -5 THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'null=', @C1, N', missing=', @C2, N', empty_range=', @C3, N', reversed=', @C4, N', over_366d=', @C5)
);

-- ============================================================================
-- POST-TEST INTEGRITY CHECK: Ensure DB returned to exact pre-test baseline
-- ============================================================================
DECLARE @IngDiff INT;
SELECT @IngDiff = COUNT(*)
FROM dbo.INGREDIENT AS cur
JOIN #BaselineIngredients AS base ON base.Ingredient_id = cur.Ingredient_id
WHERE cur.Total_qty <> base.Total_qty;

INSERT INTO #TestResults (Member, Criterion, Test_case, Status, Detail)
VALUES (
    'All', 'Cleanup & Integrity',
    N'Database restored cleanly (0 leftover TEST_* rows, 0 ingredient drift)',
    CASE WHEN @IngDiff = 0
          AND NOT EXISTS (SELECT 1 FROM dbo.PRODUCT     WHERE Product_id LIKE 'TEST_%')
          AND NOT EXISTS (SELECT 1 FROM dbo.DAILY_STOCK WHERE Stock_id   LIKE 'TEST_%')
          AND NOT EXISTS (SELECT 1 FROM dbo.SALE_ORDER  WHERE Order_id   LIKE 'TEST_%')
         THEN 'PASS' ELSE 'FAIL' END,
    CONCAT(N'Ingredient drifts=', @IngDiff)
);

-- ============================================================================
-- FINAL REPORT: Per-Member Pass/Fail Summary + Detailed Results
-- ============================================================================
SELECT
    Member,
    COUNT(*)                                           AS Total_tests,
    SUM(CASE WHEN Status = 'PASS' THEN 1 ELSE 0 END)   AS Passed,
    SUM(CASE WHEN Status = 'FAIL' THEN 1 ELSE 0 END)   AS Failed
FROM #TestResults
GROUP BY Member
ORDER BY Member;

SELECT
    Test_id,
    Member,
    Criterion,
    Status,
    Test_case,
    Detail
FROM #TestResults
ORDER BY Test_id;

IF EXISTS (SELECT 1 FROM #TestResults WHERE Status = 'FAIL')
    THROW 50099, N'One or more test cases FAILED. Review the detailed report above.', 1;
GO

/*
-- ============================================================================
-- SECTION 3: APPLICATION IMPLEMENTATION (3.0 pts) - PRESENTATION TEST CHECKLIST
-- Launch app: streamlit run app/Home.py
-- ============================================================================
--
-- [Home / Shared Connection] (Member 1)
--   1. Verify sidebar connects to localhost / BakeryShopDB and persists across pages.
--   2. Verify Home page displays live row counts for all listed tables.
--
-- [Section 3.1 - 1_Product_CRUD.py] (Member 2 - 1.0 pt)
--   1. Insert tab: Create 'PRD011' ('Vanilla Cream Puff', 'Piece', 'Pastry', 25000).
--      Verify it appears immediately in the right-hand PRODUCT table.
--   2. Update tab: Edit 'PRD011' price to 28000 and verify update persists.
--   3. Bypass checkbox ON: Try invalid inputs (empty name, price <= 0, duplicate name)
--      to prove sp_InsertProduct / sp_UpdateProduct validate in SQL Server.
--   4. Delete tab: Try deleting 'PRD001' -> verify SQL Server error 50023 shown cleanly.
--      Delete 'PRD011' (draft product) -> verify deletion succeeds.
--
-- [Section 3.2 - 2_Product_List_Search.py] (Member 3 - 1.0 pt)
--   1. Search by keyword ('Baguette'), filter Product Group ('Cake'), Sort by List Price DESC.
--   2. Enable Batch Date filter (2026-11-30) and verify batch rows match DAILY_STOCK.
--   3. Enable Bypass checkbox & enter Min Price > Max Price -> verify SP error 50032 shown.
--   4. Click Pencil icon on a row to update via sp_UpdateProduct; click Trash icon on
--      PRD001 (blocked by 50023) vs. a newly inserted draft product (succeeds).
--
-- [Section 3.3 - 3_Statistics_Functions.py] (Member 4 - 1.0 pt)
--   1. Tab 1 (Revenue by Group): Run default Completed report -> verify 4 groups & bar chart;
--      raise Min Revenue = 300,000 -> filters via HAVING; enable Bypass + From > To -> SP error 50042.
--   2. Tab 2 (Max Bakeable Qty): Check PRD007 -> shows 82 + recipe bottleneck ING007;
--      select PRD009 -> shows -3 (no recipe); expand "View for all products".
--   3. Tab 3 (Sell-Through Rate): Check PRD001 (2026-11-29..30) -> 45.24%;
--      expand "Rank all products"; enable Bypass + enter 'PRD999' -> shows -2 error.
-- ============================================================================
*/
