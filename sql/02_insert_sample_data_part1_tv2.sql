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
--   7. ACTIVITY_LOG
--   8. SUPPLIER
--   9. INGREDIENT
--  10. PRODUCT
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
    ('EMP001', 'USR001', N'Võ Khánh Băng',      'bang.vo',      'HASH_SHA256_EMP001', 'Admin',           1, NULL),
    -- Additional Admins supervised by top-level Admin
    ('EMP002', 'USR002', N'Lê Đăng Khải',       'khai.le',      'HASH_SHA256_EMP002', 'Admin',           1, 'EMP001'),
    ('EMP003', 'USR003', N'Phạm Lâm Tuấn Anh',  'anh.pham',     'HASH_SHA256_EMP003', 'Admin',           1, 'EMP001'),
    ('EMP004', 'USR004', N'Huỳnh Lê Nghi Quân', 'quan.huynh',   'HASH_SHA256_EMP004', 'Admin',           1, 'EMP001'),
    ('EMP005', 'USR005', N'Nguyễn Minh Tâm',    'tam.nguyen',   'HASH_SHA256_EMP005', 'Admin',           0, 'EMP001'),

    -- Kitchen Managers supervised by Admin
    ('EMP006', 'USR006', N'Trần Quốc Bảo',      'bao.tran',     'HASH_SHA256_EMP006', 'Kitchen_manager', 1, 'EMP001'),
    ('EMP007', 'USR007', N'Lý Ngọc Hân',        'han.ly',       'HASH_SHA256_EMP007', 'Kitchen_manager', 1, 'EMP001'),
    ('EMP008', 'USR008', N'Đỗ Hoàng Nam',       'nam.do',       'HASH_SHA256_EMP008', 'Kitchen_manager', 1, 'EMP002'),
    ('EMP009', 'USR009', N'Phan Thảo Vy',       'vy.phan',      'HASH_SHA256_EMP009', 'Kitchen_manager', 1, 'EMP002'),
    ('EMP010', 'USR010', N'Bùi Tuấn Kiệt',      'kiet.bui',     'HASH_SHA256_EMP010', 'Kitchen_manager', 0, 'EMP001'),

    -- Cashiers supervised by Admin
    ('EMP011', 'USR011', N'Nguyễn Ngọc Mai',    'mai.nguyen',   'HASH_SHA256_EMP011', 'Cashier',         1, 'EMP001'),
    ('EMP012', 'USR012', N'Lê Thị Thu Hà',      'ha.le',        'HASH_SHA256_EMP012', 'Cashier',         1, 'EMP001'),
    ('EMP013', 'USR013', N'Trần Minh Đức',      'duc.tran',     'HASH_SHA256_EMP013', 'Cashier',         1, 'EMP002'),
    ('EMP014', 'USR014', N'Phạm Quỳnh Anh',     'qanh.pham',    'HASH_SHA256_EMP014', 'Cashier',         1, 'EMP003'),
    ('EMP015', 'USR015', N'Hoàng Gia Huy',      'huy.hoang',    'HASH_SHA256_EMP015', 'Cashier',         0, 'EMP001'),

    -- Kitchen Staff supervised by Kitchen Managers
    ('EMP016', 'USR016', N'Đặng Văn Hùng',      'hung.dang',    'HASH_SHA256_EMP016', 'Kitchen_staff',   1, 'EMP006'),
    ('EMP017', 'USR017', N'Vũ Thị Lan Hương',   'huong.vu',     'HASH_SHA256_EMP017', 'Kitchen_staff',   1, 'EMP006'),
    ('EMP018', 'USR018', N'Ngô Thanh Tùng',     'tung.ngo',     'HASH_SHA256_EMP018', 'Kitchen_staff',   1, 'EMP007'),
    ('EMP019', 'USR019', N'Trương Mỹ Linh',     'linh.truong',  'HASH_SHA256_EMP019', 'Kitchen_staff',   1, 'EMP008'),
    ('EMP020', 'USR020', N'Hồ Quang Vinh',      'vinh.ho',      'HASH_SHA256_EMP020', 'Kitchen_staff',   1, 'EMP009');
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
    ('SUP001', N'Công ty TNHH Bột Mì Đại Phong',         '02838221100', N'120 Nguyễn Văn Linh',  N'Quận 7',       N'TP. Hồ Chí Minh'),
    ('SUP002', N'Công ty CP Sữa & Bơ Nhập Khẩu An Phú',  '02839332211', N'45 Võ Văn Tần',        N'Quận 3',       N'TP. Hồ Chí Minh'),
    ('SUP003', N'Trang Trại Trứng Sạch Đồng Nai',        '02513884455', N'78 Quốc lộ 1A',        N'Trảng Bom',    N'Đồng Nai'),
    ('SUP004', N'Công ty TNHH Cacao & Sô-cô-la Marou',   '02838445566', N'169 Calmette',         N'Quận 1',       N'TP. Hồ Chí Minh'),
    ('SUP005', N'Nhà Phân Phối Trà & Cà Phê Lâm Đồng',   '+842633778899', N'22 Phan Đình Phùng', N'TP. Đà Lạt',   N'Lâm Đồng'),
    ('SUP006', N'Công ty TNHH Đường & Nguyên Liệu Á Châu','02743667788', N'88 Đại lộ Bình Dương', N'Thuận An',     N'Bình Dương');
GO

-- ============================================================================
-- 8. INGREDIENT (12 rows: includes normal stock, low-stock & zero-stock edge cases)
-- ============================================================================
INSERT INTO INGREDIENT (Ingredient_id, Name, Base_unit, Total_qty)
VALUES
    ('ING001', N'Bột mì số 13 (Bread Flour)',      N'kg',   120.500),
    ('ING002', N'Bột mì số 8 (Cake Flour)',        N'kg',    85.000),
    ('ING003', N'Bơ lạt Pháp (Unsalted Butter)',   N'kg',    42.000),
    ('ING004', N'Đường cát trắng tinh luyện',      N'kg',    95.000),
    ('ING005', N'Trứng gà tươi loại 1',            N'quả',  600.000),
    ('ING006', N'Sữa tươi không đường',            N'lít',   65.000),
    ('ING007', N'Kem sữa tươi (Whipping Cream)',   N'lít',   28.500),
    ('ING008', N'Phô mai Mascarpone',              N'kg',    15.000),
    ('ING009', N'Sô-cô-la đen 70%',                N'kg',    18.000),
    ('ING010', N'Men nở khô instant',              N'kg',     6.250),
    ('ING011', N'Bột trà xanh Matcha Uji',         N'kg',     0.250),  -- Low-stock edge case
    ('ING012', N'Hạt hạnh nhân lát nướng',         N'kg',     0.000);  -- Zero-stock boundary case
GO

-- ============================================================================
-- 9. PRODUCT (10 rows: Bread, Pastry, Cake, Beverage with realistic VND prices)
-- ============================================================================
INSERT INTO PRODUCT (Product_id, Name, Unit, Product_group, List_price)
VALUES
    ('PRD001', N'Bánh mì Baguette truyền thống',   N'Ổ',    N'Bánh mì',   25000.00),
    ('PRD002', N'Bánh mì hoa cúc bơ Pháp',         N'Ổ',    N'Bánh mì',   65000.00),
    ('PRD003', N'Croissant bơ tỏi giòn',           N'Cái',  N'Bánh ngọt', 38000.00),
    ('PRD004', N'Tart trứng Hồng Kông',            N'Cái',  N'Bánh ngọt', 28000.00),
    ('PRD005', N'Bánh bông lan trứng muối',        N'Hộp',  N'Bánh ngọt', 85000.00),
    ('PRD006', N'Tiramisu hộp vừa',                N'Hộp',  N'Bánh kem', 120000.00),
    ('PRD007', N'Bánh kem dâu tây tươi 16cm',      N'Ổ',    N'Bánh kem', 380000.00),
    ('PRD008', N'Bánh Mousse Sô-cô-la đen',        N'Cái',  N'Bánh kem',  55000.00),
    ('PRD009', N'Cà phê sữa đá nguyên chất',       N'Ly',   N'Thức uống', 32000.00),
    ('PRD010', N'Matcha Latte kem sữa',            N'Ly',   N'Thức uống', 48000.00);
GO

-- ============================================================================
-- 10. ACTIVITY_LOG (10 rows: auditing actions across first 10 tables;
--     includes both Reason provided and Reason IS NULL per CK_ActivityLog_ReasonNotBlank)
-- ============================================================================
INSERT INTO ACTIVITY_LOG (Log_id, Target_type, Target_id, Action, Reason, Created_at, Employee_id)
VALUES
    ('LOG001', 'EMPLOYEE',   'EMP005', 'DEACTIVATE',  N'Nhân viên nghỉ việc theo đơn xin nghỉ từ 01/11/2026', '2026-11-01 08:30:00', 'EMP001'),
    ('LOG002', 'EMPLOYEE',   'EMP010', 'DEACTIVATE',  N'Tạm ngưng tài khoản quản lý bếp do hết hợp đồng',   '2026-11-05 09:15:00', 'EMP001'),
    ('LOG003', 'EMPLOYEE',   'EMP015', 'DEACTIVATE',  N'Thu ngân chuyển công tác sang chi nhánh khác',       '2026-11-10 17:45:00', 'EMP002'),
    ('LOG004', 'PRODUCT',    'PRD001', 'CREATE',      N'Thêm danh mục bánh mì bán hàng ngày đầu kỳ',        '2026-11-12 07:00:00', 'EMP001'),
    ('LOG005', 'PRODUCT',    'PRD007', 'UPDATE_PRICE',N'Điều chỉnh giá bán theo giá dâu tây tươi nhập khẩu', '2026-11-15 10:20:00', 'EMP003'),
    ('LOG006', 'PRODUCT',    'PRD010', 'CREATE',      NULL,                                                   '2026-11-18 11:00:00', 'EMP004'),
    ('LOG007', 'INGREDIENT', 'ING011', 'STOCK_ALERT', N'Cảnh báo tồn kho bột Matcha Uji dưới ngưỡng 0.5 kg', '2026-11-22 14:10:00', 'EMP006'),
    ('LOG008', 'INGREDIENT', 'ING012', 'STOCK_ALERT', N'Hạt hạnh nhân lát đã hết hàng trong kho nguyên liệu', '2026-11-24 15:30:00', 'EMP007'),
    ('LOG009', 'SUPPLIER',   'SUP004', 'VERIFY',      N'Xác minh giấy chứng nhận an toàn thực phẩm NCC',     '2026-11-25 09:40:00', 'EMP006'),
    ('LOG010', 'PRODUCT',    'PRD006', 'UPDATE',      NULL,                                                   '2026-11-28 16:05:00', 'EMP002');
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
