-- ============================================================================
-- Assignment 2 - Database Systems (MS SQL Server)
-- Bakery Shop Management System
-- Part 1.2 (TV3): Sample Data for the LAST 10 Tables in schema_database.sql
--   11. RECIPE_ITEM      16. COUNTER_POLICY
--   12. PRODUCT_ALLERGEN 17. SALE_ORDER
--   13. PURCHASE         18. ORDER_ITEM
--   14. PURCHASE_ITEM    19. ORDER_DISCOUNT
--   15. PROMOTION_CODE   20. DAILY_STOCK  (inserted BEFORE SALE_ORDER/ORDER_ITEM)
--
-- Run order: schema -> part1 (TV2) -> triggers (TV2) -> 03_test_triggers -> THIS FILE
-- Data is consistent whether or not the triggers are installed:
--   * Final_price = Qty * Unit_price, Total_amount = SUM(Final_price) - SUM(discount)
--   * Fresh batches only use ING001..ING010 (total usage << Total_qty) -> Trigger 1 never fails
--   * Qty_sold / Qty_held of every DAILY_STOCK row match ORDER_ITEM
-- ============================================================================
USE BakeryShopDB;
GO

SET NOCOUNT ON;
GO

-- ============================================================================
-- 0. CLEANUP (re-runnable): remove rows of THIS file's 10 tables, children first.
--    Deleting DAILY_STOCK also lets Trigger 1 give the ingredients back.
--    Only my own IDs are deleted (TV2's data and TEST_* rows are untouched).
-- ============================================================================
DELETE FROM ORDER_DISCOUNT WHERE Order_discount_id LIKE 'ODS%';
DELETE FROM ORDER_ITEM     WHERE Order_id LIKE 'ORD%';
DELETE FROM SALE_ORDER     WHERE Order_id LIKE 'ORD%';
DELETE FROM DAILY_STOCK    WHERE Stock_id LIKE 'STK%';
DELETE FROM COUNTER_POLICY WHERE Policy_id LIKE 'POL%';
DELETE FROM PROMOTION_CODE WHERE Promotion_id LIKE 'PRM%';
DELETE FROM PURCHASE_ITEM  WHERE Purchase_id LIKE 'PUR%';
DELETE FROM PURCHASE       WHERE Purchase_id LIKE 'PUR%';
DELETE FROM PRODUCT_ALLERGEN WHERE Product_id LIKE 'PRD%';
DELETE FROM RECIPE_ITEM    WHERE Product_id LIKE 'PRD%';
GO

-- ============================================================================
-- 1. RECIPE_ITEM (24 rows: PRD001..PRD008; drinks PRD009/PRD010 have no recipe)
-- ============================================================================
INSERT INTO RECIPE_ITEM (Product_id, Ingredient_id, Qty_per_unit)
VALUES
    ('PRD001', 'ING001', 0.250), ('PRD001', 'ING010', 0.005),
    ('PRD002', 'ING001', 0.300), ('PRD002', 'ING003', 0.080), ('PRD002', 'ING010', 0.006),
    ('PRD003', 'ING001', 0.060), ('PRD003', 'ING003', 0.040), ('PRD003', 'ING004', 0.010), ('PRD003', 'ING010', 0.002),
    ('PRD004', 'ING002', 0.030), ('PRD004', 'ING003', 0.025), ('PRD004', 'ING005', 1.000), ('PRD004', 'ING004', 0.020),
    ('PRD005', 'ING002', 0.120), ('PRD005', 'ING005', 4.000), ('PRD005', 'ING004', 0.050),
    ('PRD006', 'ING007', 0.100), ('PRD006', 'ING008', 0.120), ('PRD006', 'ING005', 2.000), ('PRD006', 'ING004', 0.030),
    ('PRD007', 'ING002', 0.250), ('PRD007', 'ING007', 0.300), ('PRD007', 'ING005', 3.000), ('PRD007', 'ING004', 0.100),
    ('PRD008', 'ING009', 0.100), ('PRD008', 'ING007', 0.150), ('PRD008', 'ING004', 0.030);
GO

-- ============================================================================
-- 2. PRODUCT_ALLERGEN (11 rows)
-- ============================================================================
INSERT INTO PRODUCT_ALLERGEN (Product_id, Allergen)
VALUES
    ('PRD001', N'Gluten'),
    ('PRD002', N'Gluten'), ('PRD002', N'Sữa'),
    ('PRD003', N'Gluten'), ('PRD003', N'Sữa'),
    ('PRD004', N'Trứng'),  ('PRD004', N'Gluten'),
    ('PRD005', N'Trứng'),
    ('PRD006', N'Trứng'),  ('PRD006', N'Sữa'),
    ('PRD007', N'Sữa');
GO

-- ============================================================================
-- 3. PURCHASE (5 rows; kitchen managers EMP006-EMP009 only)
-- ============================================================================
INSERT INTO PURCHASE (Purchase_id, Purchase_date, Scan_path, kitchen_manager_id, Supplier_id)
VALUES
    ('PUR001', '2026-11-02 08:00:00', 'scans/PUR001.pdf', 'EMP006', 'SUP001'),
    ('PUR002', '2026-11-05 09:30:00', 'scans/PUR002.pdf', 'EMP007', 'SUP002'),
    ('PUR003', '2026-11-09 07:45:00', NULL,               'EMP008', 'SUP003'),
    ('PUR004', '2026-11-14 10:15:00', 'scans/PUR004.pdf', 'EMP009', 'SUP004'),
    ('PUR005', '2026-11-20 08:20:00', NULL,               'EMP006', 'SUP006');
GO

-- ============================================================================
-- 4. PURCHASE_ITEM (10 rows)
-- ============================================================================
INSERT INTO PURCHASE_ITEM (Purchase_id, Line_no, Qty, Unit_price, Ingredient_id)
VALUES
    ('PUR001', 1,  50.000,   18000.00, 'ING001'),
    ('PUR001', 2,  30.000,   20000.00, 'ING002'),
    ('PUR002', 1,  20.000,  210000.00, 'ING003'),
    ('PUR002', 2,  30.000,   28000.00, 'ING006'),
    ('PUR002', 3,  15.000,  120000.00, 'ING007'),
    ('PUR003', 1, 300.000,    3500.00, 'ING005'),
    ('PUR004', 1,  10.000,  250000.00, 'ING009'),
    ('PUR004', 2,   0.500, 1500000.00, 'ING011'),
    ('PUR005', 1,  50.000,   22000.00, 'ING004'),
    ('PUR005', 2,   2.000,  120000.00, 'ING010');
GO

-- ============================================================================
-- 5. PROMOTION_CODE (6 rows; admin EMP001-EMP004; mix of Active/Inactive/Expired)
-- ============================================================================
INSERT INTO PROMOTION_CODE (Promotion_id, Code, Discount_type, Discount_value, Valid_from, Valid_to, Product_scope, Status, admin_id, Created_at)
VALUES
    ('PRM001', 'WELCOME10',  'Percent', 10.00,    '2026-11-01', '2026-12-31', N'Toàn cửa hàng', 'Active',   'EMP001', '2026-10-30 09:00:00'),
    ('PRM002', 'BANHMI5K',   'Fixed',   5000.00,  '2026-11-01', '2026-11-30', N'Bánh mì',       'Active',   'EMP002', '2026-10-30 09:10:00'),
    ('PRM003', 'KEM50K',     'Fixed',   50000.00, '2026-11-15', '2026-12-31', N'Bánh kem',      'Active',   'EMP003', '2026-11-14 14:00:00'),
    ('PRM004', 'DRINK15',    'Percent', 15.00,    '2026-11-01', '2026-11-30', N'Thức uống',     'Inactive', 'EMP004', '2026-10-30 09:20:00'),
    ('PRM005', 'BLACKFRI20', 'Percent', 20.00,    '2026-11-27', '2026-11-29', N'Toàn cửa hàng', 'Expired',  'EMP002', '2026-11-20 10:00:00'),
    ('PRM006', 'NOEL2026',   'Percent', 12.00,    '2026-12-01', '2026-12-31', N'Toàn cửa hàng', 'Active',   'EMP001', '2026-11-25 11:00:00');
GO

-- ============================================================================
-- 6. COUNTER_POLICY (5 rows)
-- ============================================================================
INSERT INTO COUNTER_POLICY (Policy_id, Condition_desc, Benefit_desc, Is_active, Valid_from, Valid_to, Configured_at, admin_id)
VALUES
    ('POL001', N'Mua từ 3 ổ bánh mì trở lên',               N'Giảm 5.000đ trên hóa đơn',        1, '2026-11-01', '2026-12-31', '2026-10-30 08:00:00', 'EMP001'),
    ('POL002', N'Bánh còn dư (Surplus) bán trước 12:00',     N'Giảm 50% giá niêm yết',           1, '2026-11-01', '2026-12-31', '2026-10-30 08:10:00', 'EMP001'),
    ('POL003', N'Bánh còn dư (Surplus) bán sau 17:00',       N'Giảm 100% (miễn phí)',            1, '2026-11-01', '2026-12-31', '2026-10-30 08:20:00', 'EMP002'),
    ('POL004', N'Hóa đơn từ 300.000đ trở lên',               N'Giảm 10.000đ trên hóa đơn',       1, '2026-11-01', '2026-12-31', '2026-11-01 08:00:00', 'EMP003'),
    ('POL005', N'Đặt bánh kem trước 1 ngày',                 N'Tặng bộ nến sinh nhật',           0, '2026-10-01', '2026-10-31', '2026-09-28 08:00:00', 'EMP004');
GO

-- ============================================================================
-- 7. DAILY_STOCK (12 rows) - Balance: made = sold + remain + held + discard
-- ============================================================================
INSERT INTO DAILY_STOCK (Stock_id, Stock_date, Stock_type, Qty_made, Qty_remain, Qty_held, Qty_discard, Qty_sold, Product_id, kitchen_staff_id)
VALUES
    ('STK001', '2026-11-29', 'Fresh',   12,  8, 0, 1,  3, 'PRD001', 'EMP016'),
    ('STK002', '2026-11-29', 'Fresh',   10,  6, 0, 2,  2, 'PRD003', 'EMP017'),
    ('STK003', '2026-11-30', 'Fresh',   30, 20, 0, 0, 10, 'PRD001', 'EMP016'),
    ('STK004', '2026-11-30', 'Fresh',   10,  9, 0, 0,  1, 'PRD002', 'EMP018'),
    ('STK005', '2026-11-30', 'Fresh',   24, 18, 0, 0,  6, 'PRD004', 'EMP019'),
    ('STK006', '2026-11-30', 'Fresh',    8,  5, 1, 0,  2, 'PRD006', 'EMP017'),
    ('STK007', '2026-11-30', 'Fresh',    4,  1, 2, 0,  1, 'PRD007', 'EMP018'),
    ('STK008', '2026-11-30', 'Fresh',   40, 38, 0, 0,  2, 'PRD009', 'EMP020'),
    ('STK009', '2026-11-30', 'Fresh',   30, 29, 0, 0,  1, 'PRD010', 'EMP020'),
    ('STK010', '2026-11-30', 'Surplus',  8,  0, 0, 2,  6, 'PRD001', 'EMP016'),
    ('STK011', '2026-11-30', 'Fresh',   12,  7, 0, 0,  5, 'PRD008', 'EMP019'),
    ('STK012', '2026-11-30', 'Fresh',   10,  7, 3, 0,  0, 'PRD005', 'EMP018');
GO

-- ============================================================================
-- 8. SALE_ORDER (11 rows: Walk-in / Phone_reservation; New / Completed / Cancelled)
--    Total_amount already equals SUM(Final_price) - SUM(discount)
-- ============================================================================
INSERT INTO SALE_ORDER (Order_id, Customer_name, Customer_phone, Order_type, Status, Pickup_time, Total_amount, actual_pickup_time, Payment_method, cashier_id)
VALUES
    ('ORD001', N'Khách lẻ',        NULL,         'Walk-in',           'Completed', NULL,                  146000.00, NULL,                  'Cash',     'EMP011'),
    ('ORD002', N'Nguyễn Thị Hoa',  NULL,         'Walk-in',           'Completed', NULL,                  100800.00, NULL,                  'Card',     'EMP012'),
    ('ORD003', N'Trần Văn Long',   NULL,         'Walk-in',           'Completed', NULL,                  330000.00, NULL,                  'E-Wallet', 'EMP011'),
    ('ORD004', N'Lê Minh Châu',    '0988123456', 'Phone_reservation', 'New',       '2026-12-01 09:00:00', 880000.00, NULL,                  NULL,       'EMP013'),
    ('ORD005', N'Phạm Thu Trang',  NULL,         'Walk-in',           'Completed', NULL,                  228000.00, NULL,                  'Cash',     'EMP012'),
    ('ORD006', N'Võ Anh Tuấn',     '0977111222', 'Phone_reservation', 'Completed', '2026-11-30 16:00:00', 395000.00, '2026-11-30 16:10:00', 'Transfer', 'EMP013'),
    ('ORD007', N'Khách lẻ',        NULL,         'Walk-in',           'Completed', NULL,                   50000.00, NULL,                  'Cash',     'EMP014'),
    ('ORD008', N'Khách lẻ',        NULL,         'Walk-in',           'Completed', NULL,                       0.00, NULL,                  'Free',     'EMP014'),
    ('ORD009', N'Đặng Hải Yến',    NULL,         'Walk-in',           'Cancelled', NULL,                  170000.00, NULL,                  'Cash',     'EMP014'),
    ('ORD010', N'Bùi Khánh Linh',  '0966333444', 'Phone_reservation', 'New',       '2026-12-02 10:00:00', 255000.00, NULL,                  NULL,       'EMP014'),
    ('ORD011', N'Ngô Quốc Việt',   NULL,         'Walk-in',           'Completed', NULL,                  350000.00, NULL,                  'Cash',     'EMP012');
GO

-- ============================================================================
-- 9. ORDER_ITEM (17 rows) - Final_price = Qty * Unit_price; Stock_id belongs to the same Product_id
-- ============================================================================
INSERT INTO ORDER_ITEM (Order_id, Line_no, Qty, Unit_price, Final_price, Product_id, Stock_id)
VALUES
    ('ORD001', 1,  3,  25000.00,  75000.00, 'PRD001', 'STK001'),
    ('ORD001', 2,  2,  38000.00,  76000.00, 'PRD003', 'STK002'),
    ('ORD002', 1,  2,  32000.00,  64000.00, 'PRD009', 'STK008'),
    ('ORD002', 2,  1,  48000.00,  48000.00, 'PRD010', 'STK009'),
    ('ORD003', 1,  1, 380000.00, 380000.00, 'PRD007', 'STK007'),
    ('ORD004', 1,  2, 380000.00, 760000.00, 'PRD007', 'STK007'),
    ('ORD004', 2,  1, 120000.00, 120000.00, 'PRD006', 'STK006'),
    ('ORD005', 1,  6,  28000.00, 168000.00, 'PRD004', 'STK005'),
    ('ORD005', 2,  1,  65000.00,  65000.00, 'PRD002', 'STK004'),
    ('ORD006', 1,  2, 120000.00, 240000.00, 'PRD006', 'STK006'),
    ('ORD006', 2,  3,  55000.00, 165000.00, 'PRD008', 'STK011'),
    ('ORD007', 1,  4,  12500.00,  50000.00, 'PRD001', 'STK010'),   -- Surplus -50%
    ('ORD008', 1,  2,      0.00,      0.00, 'PRD001', 'STK010'),   -- Surplus free
    ('ORD009', 1,  2,  85000.00, 170000.00, 'PRD005', 'STK012'),   -- cancelled
    ('ORD010', 1,  3,  85000.00, 255000.00, 'PRD005', 'STK012'),
    ('ORD011', 1, 10,  25000.00, 250000.00, 'PRD001', 'STK003'),
    ('ORD011', 2,  2,  55000.00, 110000.00, 'PRD008', 'STK011');
GO

-- ============================================================================
-- 10. ORDER_DISCOUNT (6 rows; exactly one of Promotion_id / Policy_id is NOT NULL)
-- ============================================================================
INSERT INTO ORDER_DISCOUNT (Order_discount_id, Discount_amount, Promotion_id, Policy_id, Order_id)
VALUES
    ('ODS001',  5000.00, NULL,     'POL001', 'ORD001'),
    ('ODS002', 11200.00, 'PRM001', NULL,     'ORD002'),
    ('ODS003', 50000.00, 'PRM003', NULL,     'ORD003'),
    ('ODS004',  5000.00, 'PRM002', NULL,     'ORD005'),
    ('ODS005', 10000.00, NULL,     'POL004', 'ORD006'),
    ('ODS006', 10000.00, NULL,     'POL004', 'ORD011');
GO

-- ============================================================================
-- Verification: row counts (>= 5 each) + consistency checks (all must return 0 rows)
-- ============================================================================
SELECT 'RECIPE_ITEM' AS TableName, COUNT(*) AS TotalRows FROM RECIPE_ITEM
UNION ALL SELECT 'PRODUCT_ALLERGEN', COUNT(*) FROM PRODUCT_ALLERGEN
UNION ALL SELECT 'PURCHASE',         COUNT(*) FROM PURCHASE
UNION ALL SELECT 'PURCHASE_ITEM',    COUNT(*) FROM PURCHASE_ITEM
UNION ALL SELECT 'PROMOTION_CODE',   COUNT(*) FROM PROMOTION_CODE
UNION ALL SELECT 'COUNTER_POLICY',   COUNT(*) FROM COUNTER_POLICY
UNION ALL SELECT 'DAILY_STOCK',      COUNT(*) FROM DAILY_STOCK
UNION ALL SELECT 'SALE_ORDER',       COUNT(*) FROM SALE_ORDER
UNION ALL SELECT 'ORDER_ITEM',       COUNT(*) FROM ORDER_ITEM
UNION ALL SELECT 'ORDER_DISCOUNT',   COUNT(*) FROM ORDER_DISCOUNT;

-- (a) Total_amount mismatch
SELECT so.Order_id, so.Total_amount,
       ISNULL(i.S, 0) - ISNULL(d.S, 0) AS Expected_total
FROM SALE_ORDER so
LEFT JOIN (SELECT Order_id, SUM(Final_price) S FROM ORDER_ITEM GROUP BY Order_id) i ON i.Order_id = so.Order_id
LEFT JOIN (SELECT Order_id, SUM(Discount_amount) S FROM ORDER_DISCOUNT GROUP BY Order_id) d ON d.Order_id = so.Order_id
WHERE so.Total_amount <> ISNULL(i.S, 0) - ISNULL(d.S, 0);

-- (b) ORDER_ITEM whose Stock_id belongs to a different product
SELECT oi.Order_id, oi.Line_no
FROM ORDER_ITEM oi JOIN DAILY_STOCK ds ON ds.Stock_id = oi.Stock_id
WHERE ds.Product_id <> oi.Product_id;

-- (c) Qty_sold of non-cancelled orders must match DAILY_STOCK.Qty_sold
SELECT ds.Stock_id, ds.Qty_sold, ISNULL(x.Q, 0) AS Sold_from_orders
FROM DAILY_STOCK ds
LEFT JOIN (SELECT oi.Stock_id, SUM(oi.Qty) Q
           FROM ORDER_ITEM oi JOIN SALE_ORDER so ON so.Order_id = oi.Order_id
           WHERE so.Status = 'Completed'
           GROUP BY oi.Stock_id) x ON x.Stock_id = ds.Stock_id
WHERE ds.Qty_sold <> ISNULL(x.Q, 0);
GO