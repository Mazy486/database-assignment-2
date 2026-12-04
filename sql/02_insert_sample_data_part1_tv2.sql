-- ============================================================================
-- Assignment 2 - Database Systems (MS SQL Server)
-- Bakery Shop Management System
-- Part 1.2 (TV2): Sample Data for the First 10 Tables in schema_database.sql
-- Tables covered (in declaration order):
--   1. EMPLOYEE
--   2. EMPLOYEE_PHONE
--   3. CASHIER
--   4. KITCHEN_STAFF
--   5. KITCHEN_MANAGER
--   6. ADMIN
--   7. SUPPLIER
--   8. INGREDIENT
--   9. PRODUCT
--  10. ACTIVITY_LOG
-- ============================================================================
USE BakeryShopDB;
GO

SET NOCOUNT ON;
GO

-- ============================================================================
-- 1. EMPLOYEE (20 rows: 5 Admins, 5 Kitchen Managers, 5 Cashiers, 5 Kitchen Staff)
--    Note: 20 rows ensure each of the 4 disjoint role subclass tables has >= 5 rows.
--    Includes hierarchy via Super_id and inactive staff (Is_active = 0) for edge-case tests.
-- ============================================================================
INSERT INTO EMPLOYEE (Employee_id, User_id, Fullname, Username, Password, Role, Is_active, Super_id)
VALUES
    -- Top-level Admin (no supervisor)
    ('EMP001', 'USR001', N'Vo Khanh Bang',       'bang.vo',      'HASH_SHA256_EMP001', 'Admin',           1, NULL),
    -- Additional Admins supervised by top-level Admin
    ('EMP002', 'USR002', N'Le Dang Khai',        'khai.le',      'HASH_SHA256_EMP002', 'Admin',           1, 'EMP001'),
    ('EMP003', 'USR003', N'Pham Lam Tuan Anh',   'anh.pham',     'HASH_SHA256_EMP003', 'Admin',           1, 'EMP001'),
    ('EMP004', 'USR004', N'Huynh Le Nghi Quan',  'quan.huynh',   'HASH_SHA256_EMP004', 'Admin',           1, 'EMP001'),
    ('EMP005', 'USR005', N'Nguyen Minh Tam',     'tam.nguyen',   'HASH_SHA256_EMP005', 'Admin',           0, 'EMP001'),

    -- Kitchen Managers supervised by Admin
    ('EMP006', 'USR006', N'Tran Quoc Bao',       'bao.tran',     'HASH_SHA256_EMP006', 'Kitchen_manager', 1, 'EMP001'),
    ('EMP007', 'USR007', N'Ly Ngoc Han',         'han.ly',       'HASH_SHA256_EMP007', 'Kitchen_manager', 1, 'EMP001'),
    ('EMP008', 'USR008', N'Do Hoang Nam',        'nam.do',       'HASH_SHA256_EMP008', 'Kitchen_manager', 1, 'EMP002'),
    ('EMP009', 'USR009', N'Phan Thao Vy',        'vy.phan',      'HASH_SHA256_EMP009', 'Kitchen_manager', 1, 'EMP002'),
    ('EMP010', 'USR010', N'Bui Tuan Kiet',       'kiet.bui',     'HASH_SHA256_EMP010', 'Kitchen_manager', 0, 'EMP001'),

    -- Cashiers supervised by Admin
    ('EMP011', 'USR011', N'Nguyen Ngoc Mai',     'mai.nguyen',   'HASH_SHA256_EMP011', 'Cashier',         1, 'EMP001'),
    ('EMP012', 'USR012', N'Le Thi Thu Ha',       'ha.le',        'HASH_SHA256_EMP012', 'Cashier',         1, 'EMP001'),
    ('EMP013', 'USR013', N'Tran Minh Duc',       'duc.tran',     'HASH_SHA256_EMP013', 'Cashier',         1, 'EMP002'),
    ('EMP014', 'USR014', N'Pham Quynh Anh',      'qanh.pham',    'HASH_SHA256_EMP014', 'Cashier',         1, 'EMP003'),
    ('EMP015', 'USR015', N'Hoang Gia Huy',       'huy.hoang',    'HASH_SHA256_EMP015', 'Cashier',         0, 'EMP001'),

    -- Kitchen Staff supervised by Kitchen Managers
    ('EMP016', 'USR016', N'Dang Van Hung',       'hung.dang',    'HASH_SHA256_EMP016', 'Kitchen_staff',   1, 'EMP006'),
    ('EMP017', 'USR017', N'Vu Thi Lan Huong',    'huong.vu',     'HASH_SHA256_EMP017', 'Kitchen_staff',   1, 'EMP006'),
    ('EMP018', 'USR018', N'Ngo Thanh Tung',      'tung.ngo',     'HASH_SHA256_EMP018', 'Kitchen_staff',   1, 'EMP007'),
    ('EMP019', 'USR019', N'Truong My Linh',      'linh.truong',  'HASH_SHA256_EMP019', 'Kitchen_staff',   1, 'EMP008'),
    ('EMP020', 'USR020', N'Ho Quang Vinh',       'vinh.ho',      'HASH_SHA256_EMP020', 'Kitchen_staff',   1, 'EMP009');
GO

-- ============================================================================
-- 2. EMPLOYEE_PHONE (24 rows: multivalued phone numbers, 9-15 chars [0-9+])
-- ============================================================================
INSERT INTO EMPLOYEE_PHONE (Employee_id, Phone)
VALUES
    ('EMP001', '0901234501'),
    ('EMP001', '+84901234599'),
    ('EMP002', '0901234502'),
    ('EMP003', '0901234503'),
    ('EMP004', '0901234504'),
    ('EMP005', '0901234505'),
    ('EMP006', '0912345606'),
    ('EMP006', '02838123406'),
    ('EMP007', '0912345607'),
    ('EMP008', '0912345608'),
    ('EMP009', '0912345609'),
    ('EMP010', '0912345610'),
    ('EMP011', '0933456711'),
    ('EMP011', '+84933456788'),
    ('EMP012', '0933456712'),
    ('EMP013', '0933456713'),
    ('EMP014', '0933456714'),
    ('EMP015', '0933456715'),
    ('EMP016', '0978567816'),
    ('EMP016', '0978567890'),
    ('EMP017', '0978567817'),
    ('EMP018', '0978567818'),
    ('EMP019', '0978567819'),
    ('EMP020', '0978567820');
GO

-- ============================================================================
-- 3. CASHIER (5 rows)
-- ============================================================================
INSERT INTO CASHIER (cashier_id)
VALUES
    ('EMP011'),
    ('EMP012'),
    ('EMP013'),
    ('EMP014'),
    ('EMP015');
GO

-- ============================================================================
-- 4. KITCHEN_STAFF (5 rows)
-- ============================================================================
INSERT INTO KITCHEN_STAFF (kitchen_staff_id)
VALUES
    ('EMP016'),
    ('EMP017'),
    ('EMP018'),
    ('EMP019'),
    ('EMP020');
GO

-- ============================================================================
-- 5. KITCHEN_MANAGER (5 rows)
-- ============================================================================
INSERT INTO KITCHEN_MANAGER (kitchen_manager_id)
VALUES
    ('EMP006'),
    ('EMP007'),
    ('EMP008'),
    ('EMP009'),
    ('EMP010');
GO

-- ============================================================================
-- 6. ADMIN (5 rows)
-- ============================================================================
INSERT INTO ADMIN (admin_id)
VALUES
    ('EMP001'),
    ('EMP002'),
    ('EMP003'),
    ('EMP004'),
    ('EMP005');
GO

-- ============================================================================
-- 7. SUPPLIER (6 rows)
-- ============================================================================
INSERT INTO SUPPLIER (Supplier_id, Name, Phone, Street, District, City)
VALUES
    ('SUP001', N'Dai Phong Flour Mill Co., Ltd.',          '02838221100',   N'120 Nguyen Van Linh',    N'District 7',   N'Ho Chi Minh City'),
    ('SUP002', N'An Phu Imported Dairy & Butter JSC',      '02839332211',   N'45 Vo Van Tan',          N'District 3',   N'Ho Chi Minh City'),
    ('SUP003', N'Dong Nai Fresh Egg Farm',                 '02513884455',   N'78 National Route 1A',   N'Trang Bom',    N'Dong Nai'),
    ('SUP004', N'Marou Cacao & Chocolate Co., Ltd.',       '02838445566',   N'169 Calmette',           N'District 1',   N'Ho Chi Minh City'),
    ('SUP005', N'Lam Dong Tea & Coffee Distributors',      '+842633778899', N'22 Phan Dinh Phung',     N'Da Lat',       N'Lam Dong'),
    ('SUP006', N'Asia Sugar & Baking Ingredients Co.',     '02743667788',   N'88 Binh Duong Blvd',     N'Thuan An',     N'Binh Duong');
GO

-- ============================================================================
-- 8. INGREDIENT (12 rows: includes normal stock, low-stock & zero-stock edge cases)
-- ============================================================================
INSERT INTO INGREDIENT (Ingredient_id, Name, Base_unit, Total_qty)
VALUES
    ('ING001', N'Bread Flour (Type 13)',         N'kg',    120.500),
    ('ING002', N'Cake Flour (Type 8)',           N'kg',     85.000),
    ('ING003', N'French Unsalted Butter',        N'kg',     42.000),
    ('ING004', N'Refined White Sugar',           N'kg',     95.000),
    ('ING005', N'Grade-A Fresh Chicken Eggs',    N'piece', 600.000),
    ('ING006', N'Unsweetened Fresh Milk',        N'liter',  65.000),
    ('ING007', N'Heavy Whipping Cream',          N'liter',  28.500),
    ('ING008', N'Mascarpone Cheese',             N'kg',     15.000),
    ('ING009', N'Dark Chocolate 70%',            N'kg',     18.000),
    ('ING010', N'Instant Dry Yeast',             N'kg',      6.250),
    ('ING011', N'Uji Matcha Green Tea Powder',   N'kg',      0.250),  -- Low-stock edge case
    ('ING012', N'Toasted Sliced Almonds',        N'kg',      0.000);  -- Zero-stock boundary case
GO

-- ============================================================================
-- 9. PRODUCT (10 rows: Bread, Pastry, Cake, Beverage with realistic VND prices)
-- ============================================================================
INSERT INTO PRODUCT (Product_id, Name, Unit, Product_group, List_price)
VALUES
    ('PRD001', N'Classic French Baguette',       N'Loaf',  N'Bread',    25000.00),
    ('PRD002', N'French Butter Brioche Loaf',    N'Loaf',  N'Bread',    65000.00),
    ('PRD003', N'Crispy Garlic Butter Croissant',N'Piece', N'Pastry',   38000.00),
    ('PRD004', N'Hong Kong Egg Tart',            N'Piece', N'Pastry',   28000.00),
    ('PRD005', N'Salted Egg Sponge Cake',        N'Box',   N'Pastry',   85000.00),
    ('PRD006', N'Medium Tiramisu Box',           N'Box',   N'Cake',    120000.00),
    ('PRD007', N'Fresh Strawberry Cake (16cm)',  N'Loaf',  N'Cake',    380000.00),
    ('PRD008', N'Dark Chocolate Mousse Slice',   N'Piece', N'Cake',     55000.00),
    ('PRD009', N'Iced Milk Coffee',              N'Cup',   N'Beverage', 32000.00),
    ('PRD010', N'Cream Cheese Matcha Latte',     N'Cup',   N'Beverage', 48000.00);
GO

-- ============================================================================
-- 10. ACTIVITY_LOG (10 rows: auditing actions across first 10 tables;
--     includes both Reason provided and Reason IS NULL per CK_ActivityLog_ReasonNotBlank)
-- ============================================================================
INSERT INTO ACTIVITY_LOG (Log_id, Target_type, Target_id, Action, Reason, Created_at, Employee_id)
VALUES
    ('LOG001', 'EMPLOYEE',   'EMP005', 'DEACTIVATE',   N'Employee resigned per leave request effective 2026-11-01', '2026-11-01 08:30:00', 'EMP001'),
    ('LOG002', 'EMPLOYEE',   'EMP010', 'DEACTIVATE',   N'Suspended kitchen manager account after contract expiry',  '2026-11-05 09:15:00', 'EMP001'),
    ('LOG003', 'EMPLOYEE',   'EMP015', 'DEACTIVATE',   N'Cashier transferred to another branch',                   '2026-11-10 17:45:00', 'EMP002'),
    ('LOG004', 'PRODUCT',    'PRD001', 'CREATE',       N'Added daily bread catalog item for opening period',       '2026-11-12 07:00:00', 'EMP001'),
    ('LOG005', 'PRODUCT',    'PRD007', 'UPDATE_PRICE', N'Adjusted retail price based on imported strawberry cost', '2026-11-15 10:20:00', 'EMP003'),
    ('LOG006', 'PRODUCT',    'PRD010', 'CREATE',       NULL,                                                       '2026-11-18 11:00:00', 'EMP004'),
    ('LOG007', 'INGREDIENT', 'ING011', 'STOCK_ALERT',  N'Matcha powder stock dropped below 0.5 kg threshold',      '2026-11-22 14:10:00', 'EMP006'),
    ('LOG008', 'INGREDIENT', 'ING012', 'STOCK_ALERT',  N'Sliced almonds are out of stock in ingredient warehouse', '2026-11-24 15:30:00', 'EMP007'),
    ('LOG009', 'SUPPLIER',   'SUP004', 'VERIFY',       N'Verified food safety compliance certificate of supplier', '2026-11-25 09:40:00', 'EMP006'),
    ('LOG010', 'PRODUCT',    'PRD006', 'UPDATE',       NULL,                                                       '2026-11-28 16:05:00', 'EMP002');
GO

-- ============================================================================
-- Verification Query: Row counts for all 10 tables assigned to TV2 (must be >= 5)
-- ============================================================================
SELECT 'EMPLOYEE'        AS TableName, COUNT(*) AS TotalRows FROM EMPLOYEE
UNION ALL SELECT 'EMPLOYEE_PHONE',  COUNT(*) FROM EMPLOYEE_PHONE
UNION ALL SELECT 'CASHIER',         COUNT(*) FROM CASHIER
UNION ALL SELECT 'KITCHEN_STAFF',   COUNT(*) FROM KITCHEN_STAFF
UNION ALL SELECT 'KITCHEN_MANAGER', COUNT(*) FROM KITCHEN_MANAGER
UNION ALL SELECT 'ADMIN',           COUNT(*) FROM ADMIN
UNION ALL SELECT 'SUPPLIER',        COUNT(*) FROM SUPPLIER
UNION ALL SELECT 'INGREDIENT',      COUNT(*) FROM INGREDIENT
UNION ALL SELECT 'PRODUCT',         COUNT(*) FROM PRODUCT
UNION ALL SELECT 'ACTIVITY_LOG',    COUNT(*) FROM ACTIVITY_LOG;
GO
