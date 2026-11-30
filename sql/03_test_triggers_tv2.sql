-- ============================================================================
-- Assignment 2 - Database Systems (MS SQL Server)
-- Bakery Shop Management System
-- Part 2.2 (TV2): Self-Contained Test Script for Both Triggers
--   - Tests Trigger 1 (INSERT / UPDATE / DELETE / Insufficient Stock Error)
--   - Tests Trigger 2 (2-Level Derived Attribute B -> A across ORDER_ITEM & ORDER_DISCOUNT)
--   - Cleans up all temporary TEST_* data at the end
-- ============================================================================
USE BakeryShopDB;
GO

SET NOCOUNT ON;
GO

PRINT N'=== SETUP: Chuẩn bị dữ liệu test tạm (TEST_*) ===';

-- Clean up any leftover TEST_* rows from interrupted runs
DELETE FROM ORDER_DISCOUNT WHERE Order_discount_id LIKE 'TEST_OD%';
DELETE FROM ORDER_ITEM     WHERE Order_id LIKE 'TEST_ORD%';
DELETE FROM SALE_ORDER     WHERE Order_id LIKE 'TEST_ORD%';
DELETE FROM PROMOTION_CODE WHERE Promotion_id LIKE 'TEST_PRM%';
DELETE FROM DAILY_STOCK    WHERE Stock_id LIKE 'TEST_STK%';
DELETE FROM RECIPE_ITEM    WHERE Product_id IN ('PRD001', 'PRD010') AND Ingredient_id IN ('ING001', 'ING010', 'ING011');

-- Recipes for PRD001 (Baguette) and PRD010 (Matcha Latte using low-stock ING011 = 0.250 kg)
INSERT INTO RECIPE_ITEM (Product_id, Ingredient_id, Qty_per_unit)
VALUES
    ('PRD001', 'ING001', 0.250),  -- 0.250 kg bread flour per Baguette
    ('PRD001', 'ING010', 0.005),  -- 0.005 kg yeast per Baguette
    ('PRD010', 'ING011', 0.020);  -- 0.020 kg Matcha per cup (ING011 only has 0.250 kg!)

INSERT INTO PROMOTION_CODE (Promotion_id, Code, Discount_type, Discount_value, Valid_from, Valid_to, Product_scope, Status, admin_id)
VALUES
    ('TEST_PRM01', 'TEST_WELCOME10', 'Fixed', 15000.00, '2026-01-01', '2026-12-31', N'Toàn cửa hàng', 'Active', 'EMP001');
GO

-- ============================================================================
-- TEST SUITE 1: Trigger 1 (trg_DailyStock_IngredientConsumption)
-- ============================================================================
PRINT N'';
PRINT N'=== TEST 1.1: INSERT Fresh batch -> Tự động trừ tồn kho nguyên liệu ===';
SELECT Ingredient_id, Name, Total_qty AS Qty_Before
FROM INGREDIENT WHERE Ingredient_id IN ('ING001', 'ING010');

-- Bake 20 Baguettes: deducts 20 * 0.250 = 5.000 kg ING001 and 20 * 0.005 = 0.100 kg ING010
INSERT INTO DAILY_STOCK (Stock_id, Stock_date, Stock_type, Qty_made, Qty_remain, Qty_held, Qty_discard, Qty_sold, Product_id, kitchen_staff_id)
VALUES ('TEST_STK01', '2026-11-30', 'Fresh', 20, 20, 0, 0, 0, 'PRD001', 'EMP016');

SELECT Ingredient_id, Name, Total_qty AS Qty_After_Fresh_Insert
FROM INGREDIENT WHERE Ingredient_id IN ('ING001', 'ING010');

PRINT N'=== TEST 1.2: INSERT Surplus batch -> KHÔNG trừ lại nguyên liệu ===';
INSERT INTO DAILY_STOCK (Stock_id, Stock_date, Stock_type, Qty_made, Qty_remain, Qty_held, Qty_discard, Qty_sold, Product_id, kitchen_staff_id)
VALUES ('TEST_STK02', '2026-11-29', 'Surplus', 5, 5, 0, 0, 0, 'PRD001', 'EMP016');

SELECT Ingredient_id, Name, Total_qty AS Qty_After_Surplus_Insert
FROM INGREDIENT WHERE Ingredient_id IN ('ING001', 'ING010');

PRINT N'=== TEST 1.3: UPDATE Fresh batch Qty_made (20 -> 30) -> Trừ thêm phần chênh lệch (10 bánh) ===';
UPDATE DAILY_STOCK
SET Qty_made = 30, Qty_remain = 30
WHERE Stock_id = 'TEST_STK01';

SELECT Ingredient_id, Name, Total_qty AS Qty_After_Update_30
FROM INGREDIENT WHERE Ingredient_id IN ('ING001', 'ING010');

PRINT N'=== TEST 1.4: INSERT Fresh batch vượt tồn kho (ING011 chỉ còn 0.250 kg, nướng 20 ly cần 0.400 kg) -> PHẢI BÁO LỖI & ROLLBACK ===';
BEGIN TRY
    INSERT INTO DAILY_STOCK (Stock_id, Stock_date, Stock_type, Qty_made, Qty_remain, Qty_held, Qty_discard, Qty_sold, Product_id, kitchen_staff_id)
    VALUES ('TEST_STK_FAIL1', '2026-11-30', 'Fresh', 20, 20, 0, 0, 0, 'PRD010', 'EMP017');
    PRINT N'[FAIL] Không chặn được mẻ bánh thiếu nguyên liệu!';
END TRY
BEGIN CATCH
    PRINT N'[PASS - Bị chặn đúng quy tắc] Error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE();
END CATCH;

SELECT Ingredient_id, Total_qty AS ING011_Unchanged_After_Rollback
FROM INGREDIENT WHERE Ingredient_id = 'ING011';

PRINT N'=== TEST 1.5: UPDATE Fresh batch vượt tồn kho -> PHẢI BÁO LỖI & ROLLBACK ===';
INSERT INTO DAILY_STOCK (Stock_id, Stock_date, Stock_type, Qty_made, Qty_remain, Qty_held, Qty_discard, Qty_sold, Product_id, kitchen_staff_id)
VALUES ('TEST_STK03', '2026-11-30', 'Fresh', 5, 5, 0, 0, 0, 'PRD010', 'EMP017'); -- uses 5 * 0.020 = 0.100 kg (0.150 kg left)

BEGIN TRY
    UPDATE DAILY_STOCK
    SET Qty_made = 20, Qty_remain = 20
    WHERE Stock_id = 'TEST_STK03'; -- needs 0.400 total (0.300 extra > 0.150 left)
    PRINT N'[FAIL] Không chặn được UPDATE vượt tồn kho!';
END TRY
BEGIN CATCH
    PRINT N'[PASS - Bị chặn đúng quy tắc] Error ' + CAST(ERROR_NUMBER() AS NVARCHAR(10)) + N': ' + ERROR_MESSAGE();
END CATCH;

PRINT N'=== TEST 1.6: DELETE Fresh batches -> Hoàn trả nguyên liệu về đúng ban đầu ===';
DELETE FROM DAILY_STOCK WHERE Stock_id IN ('TEST_STK01', 'TEST_STK02', 'TEST_STK03');

SELECT Ingredient_id, Name, Total_qty AS Qty_Restored_Original
FROM INGREDIENT WHERE Ingredient_id IN ('ING001', 'ING010', 'ING011');
GO

-- ============================================================================
-- TEST SUITE 2: Trigger 2 (2-Level Derived Attribute: Final_price -> Total_amount)
-- ============================================================================
PRINT N'';
PRINT N'=== TEST 2.1: Tạo đơn mới + INSERT 2 ORDER_ITEM (truyền Final_price = 0) ===';
INSERT INTO DAILY_STOCK (Stock_id, Stock_date, Stock_type, Qty_made, Qty_remain, Qty_held, Qty_discard, Qty_sold, Product_id, kitchen_staff_id)
VALUES ('TEST_STK04', '2026-11-30', 'Fresh', 10, 10, 0, 0, 0, 'PRD001', 'EMP016');

INSERT INTO SALE_ORDER (Order_id, Customer_name, Customer_phone, Order_type, Status, Payment_method, cashier_id)
VALUES ('TEST_ORD01', N'Khách Test Trigger', '0909998877', 'Walk-in', 'New', 'Cash', 'EMP011');

-- Insert 2 line items intentionally passing Final_price = 0 to prove Trigger computes B first, then A
INSERT INTO ORDER_ITEM (Order_id, Line_no, Qty, Unit_price, Final_price, Product_id, Stock_id)
VALUES
    ('TEST_ORD01', 1, 2, 25000.00, 0.00, 'PRD001', 'TEST_STK04'), -- Expected Final_price = 50,000
    ('TEST_ORD01', 2, 1, 48000.00, 0.00, 'PRD010', 'TEST_STK04'); -- Expected Final_price = 48,000 (Total = 98,000)

SELECT Order_id, Line_no, Qty, Unit_price, Final_price FROM ORDER_ITEM WHERE Order_id = 'TEST_ORD01';
SELECT Order_id, Total_amount AS Total_After_Insert_Items FROM SALE_ORDER WHERE Order_id = 'TEST_ORD01';

PRINT N'=== TEST 2.2: INSERT ORDER_DISCOUNT (15,000) -> Total_amount = 98,000 - 15,000 = 83,000 ===';
INSERT INTO ORDER_DISCOUNT (Order_discount_id, Discount_amount, Promotion_id, Policy_id, Order_id)
VALUES ('TEST_OD01', 15000.00, 'TEST_PRM01', NULL, 'TEST_ORD01');

SELECT Order_id, Total_amount AS Total_After_Insert_Discount FROM SALE_ORDER WHERE Order_id = 'TEST_ORD01';

PRINT N'=== TEST 2.3: UPDATE ORDER_ITEM Qty (2 -> 4) -> Final_price = 100,000; Total_amount = 148,000 - 15,000 = 133,000 ===';
UPDATE ORDER_ITEM SET Qty = 4 WHERE Order_id = 'TEST_ORD01' AND Line_no = 1;

SELECT Order_id, Line_no, Qty, Unit_price, Final_price FROM ORDER_ITEM WHERE Order_id = 'TEST_ORD01';
SELECT Order_id, Total_amount AS Total_After_Update_Item FROM SALE_ORDER WHERE Order_id = 'TEST_ORD01';

PRINT N'=== TEST 2.4: UPDATE ORDER_DISCOUNT (15,000 -> 20,000) -> Total_amount = 128,000 ===';
UPDATE ORDER_DISCOUNT SET Discount_amount = 20000.00 WHERE Order_discount_id = 'TEST_OD01';

SELECT Order_id, Total_amount AS Total_After_Update_Discount FROM SALE_ORDER WHERE Order_id = 'TEST_ORD01';

PRINT N'=== TEST 2.5: DELETE 1 ORDER_ITEM (Line 2: 48,000) -> Total_amount = 100,000 - 20,000 = 80,000 ===';
DELETE FROM ORDER_ITEM WHERE Order_id = 'TEST_ORD01' AND Line_no = 2;

SELECT Order_id, Total_amount AS Total_After_Delete_Item FROM SALE_ORDER WHERE Order_id = 'TEST_ORD01';

PRINT N'=== TEST 2.6: DELETE ORDER_DISCOUNT -> Total_amount = 100,000 ===';
DELETE FROM ORDER_DISCOUNT WHERE Order_discount_id = 'TEST_OD01';

SELECT Order_id, Total_amount AS Total_After_Delete_Discount FROM SALE_ORDER WHERE Order_id = 'TEST_ORD01';

-- ============================================================================
-- CLEANUP: Remove all temporary TEST_* records so DB returns to clean state
-- ============================================================================
DELETE FROM ORDER_DISCOUNT WHERE Order_discount_id LIKE 'TEST_OD%';
DELETE FROM ORDER_ITEM     WHERE Order_id LIKE 'TEST_ORD%';
DELETE FROM SALE_ORDER     WHERE Order_id LIKE 'TEST_ORD%';
DELETE FROM PROMOTION_CODE WHERE Promotion_id LIKE 'TEST_PRM%';
DELETE FROM DAILY_STOCK    WHERE Stock_id LIKE 'TEST_STK%';
DELETE FROM RECIPE_ITEM    WHERE Product_id IN ('PRD001', 'PRD010') AND Ingredient_id IN ('ING001', 'ING010', 'ING011');

PRINT N'=== CLEANUP HOÀN TẤT: Đã dọn dữ liệu TEST_* ===';
GO
