-- ============================================================================
-- Assignment 2 - Database Systems (MS SQL Server)
-- Bakery Shop Management System
-- Draft Contract for Section 2.1 (SPs for PRODUCT CRUD)
-- Note: Section 2.1 is assigned to TV1. This script implements the agreed
--       contract from TV2_De_Xuat_Thong_Nhat_Nhom.md so TV2's UI (Section 3.1)
--       can connect and execute against BakeryShopDB immediately.
--       TV1 can review, customize, or replace these procedures directly.
-- ============================================================================
USE BakeryShopDB;
GO

CREATE OR ALTER PROCEDURE dbo.sp_InsertProduct
    @Product_id    VARCHAR(20),
    @Name          NVARCHAR(120),
    @Unit          NVARCHAR(30),
    @Product_group NVARCHAR(50),
    @List_price    DECIMAL(18, 2)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @CleanId    VARCHAR(20)  = LTRIM(RTRIM(ISNULL(@Product_id, '')));
    DECLARE @CleanName  NVARCHAR(120)= LTRIM(RTRIM(ISNULL(@Name, N'')));
    DECLARE @CleanUnit  NVARCHAR(30) = LTRIM(RTRIM(ISNULL(@Unit, N'')));
    DECLARE @CleanGroup NVARCHAR(50) = LTRIM(RTRIM(ISNULL(@Product_group, N'')));

    IF LEN(@CleanId) = 0
        THROW 50001, N'Mã sản phẩm (Product_id) không được để trống.', 1;

    IF @CleanId LIKE '%[^A-Za-z0-9_-]%'
        THROW 50001, N'Mã sản phẩm chỉ được chứa chữ cái, chữ số, dấu gạch dưới (_) hoặc gạch ngang (-).', 1;

    IF EXISTS (SELECT 1 FROM dbo.PRODUCT WHERE Product_id = @CleanId)
        THROW 50002, N'Mã sản phẩm đã tồn tại trong hệ thống. Vui lòng chọn mã khác.', 1;

    IF LEN(@CleanName) < 3 OR LEN(@CleanName) > 120
        THROW 50003, N'Tên sản phẩm phải có độ dài từ 3 đến 120 ký tự.', 1;

    IF EXISTS (SELECT 1 FROM dbo.PRODUCT WHERE Name = @CleanName)
        THROW 50004, N'Tên sản phẩm đã tồn tại. Vui lòng nhập tên sản phẩm khác.', 1;

    IF @CleanUnit NOT IN (N'Cái', N'Ổ', N'Hộp', N'Ly', N'Phần', N'Gói')
        THROW 50005, N'Đơn vị tính không hợp lệ. Chỉ chấp nhận: Cái, Ổ, Hộp, Ly, Phần, Gói.', 1;

    IF @CleanGroup NOT IN (N'Bánh mì', N'Bánh ngọt', N'Bánh kem', N'Thức uống')
        THROW 50006, N'Nhóm sản phẩm không hợp lệ. Chỉ chấp nhận: Bánh mì, Bánh ngọt, Bánh kem, Thức uống.', 1;

    IF @List_price IS NULL OR @List_price <= 0 OR @List_price > 5000000
        THROW 50007, N'Giá niêm yết phải lớn hơn 0 và không vượt quá 5.000.000 VNĐ.', 1;

    INSERT INTO dbo.PRODUCT (Product_id, Name, Unit, Product_group, List_price)
    VALUES (@CleanId, @CleanName, @CleanUnit, @CleanGroup, @List_price);
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_UpdateProduct
    @Product_id    VARCHAR(20),
    @Name          NVARCHAR(120),
    @Unit          NVARCHAR(30),
    @Product_group NVARCHAR(50),
    @List_price    DECIMAL(18, 2)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @CleanId    VARCHAR(20)  = LTRIM(RTRIM(ISNULL(@Product_id, '')));
    DECLARE @CleanName  NVARCHAR(120)= LTRIM(RTRIM(ISNULL(@Name, N'')));
    DECLARE @CleanUnit  NVARCHAR(30) = LTRIM(RTRIM(ISNULL(@Unit, N'')));
    DECLARE @CleanGroup NVARCHAR(50) = LTRIM(RTRIM(ISNULL(@Product_group, N'')));

    IF LEN(@CleanId) = 0
        THROW 50001, N'Vui lòng cung cấp mã sản phẩm cần cập nhật.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.PRODUCT WHERE Product_id = @CleanId)
        THROW 50008, N'Không tìm thấy sản phẩm với mã đã chọn để cập nhật.', 1;

    IF LEN(@CleanName) < 3 OR LEN(@CleanName) > 120
        THROW 50003, N'Tên sản phẩm phải có độ dài từ 3 đến 120 ký tự.', 1;

    IF EXISTS (SELECT 1 FROM dbo.PRODUCT WHERE Name = @CleanName AND Product_id <> @CleanId)
        THROW 50004, N'Tên sản phẩm bị trùng với một sản phẩm khác trong hệ thống.', 1;

    IF @CleanUnit NOT IN (N'Cái', N'Ổ', N'Hộp', N'Ly', N'Phần', N'Gói')
        THROW 50005, N'Đơn vị tính không hợp lệ. Chỉ chấp nhận: Cái, Ổ, Hộp, Ly, Phần, Gói.', 1;

    IF @CleanGroup NOT IN (N'Bánh mì', N'Bánh ngọt', N'Bánh kem', N'Thức uống')
        THROW 50006, N'Nhóm sản phẩm không hợp lệ. Chỉ chấp nhận: Bánh mì, Bánh ngọt, Bánh kem, Thức uống.', 1;

    IF @List_price IS NULL OR @List_price <= 0 OR @List_price > 5000000
        THROW 50007, N'Giá niêm yết phải lớn hơn 0 và không vượt quá 5.000.000 VNĐ.', 1;

    UPDATE dbo.PRODUCT
    SET Name          = @CleanName,
        Unit          = @CleanUnit,
        Product_group = @CleanGroup,
        List_price    = @List_price
    WHERE Product_id = @CleanId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DeleteProduct
    @Product_id VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @CleanId VARCHAR(20) = LTRIM(RTRIM(ISNULL(@Product_id, '')));

    IF LEN(@CleanId) = 0
        THROW 50001, N'Vui lòng cung cấp mã sản phẩm cần xóa.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.PRODUCT WHERE Product_id = @CleanId)
        THROW 50008, N'Không tìm thấy sản phẩm cần xóa trong hệ thống.', 1;

    -- Deletion Rule:
    --   Allowed ONLY when the product has never appeared in DAILY_STOCK or ORDER_ITEM
    --   (preserving historical baking batches, inventory accounting, and sales invoices).
    IF EXISTS (SELECT 1 FROM dbo.DAILY_STOCK WHERE Product_id = @CleanId)
        THROW 50009, N'Không thể xóa sản phẩm này vì đã phát sinh dữ liệu mẻ nướng trong kho hàng ngày (DAILY_STOCK).', 1;

    IF EXISTS (SELECT 1 FROM dbo.ORDER_ITEM WHERE Product_id = @CleanId)
        THROW 50009, N'Không thể xóa sản phẩm này vì đã phát sinh giao dịch bán hàng (ORDER_ITEM).', 1;

    DELETE FROM dbo.PRODUCT
    WHERE Product_id = @CleanId;
END;
GO
