-- ============================================================================
-- Assignment 2 - Database Systems (MS SQL Server)
-- Bakery Shop Management System
-- Part 2.1: Insert, Update, and Delete Stored Procedures for PRODUCT
-- Author: Member 1 (Tech Lead / DB Architect)
-- ============================================================================

USE BakeryShopDB;
GO

-- ============================================================================
-- 1. INSERT PRODUCT
-- Validates all PRODUCT constraints and input formats with specific errors.
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.sp_InsertProduct
    @Product_id    VARCHAR(20),
    @Name          NVARCHAR(120),
    @Unit          NVARCHAR(30),
    @Product_group NVARCHAR(50),
    @List_price    DECIMAL(18, 2)
AS
BEGIN
    SET NOCOUNT ON;

    -- Normalize string inputs
    SET @Product_id    = LTRIM(RTRIM(@Product_id));
    SET @Name          = LTRIM(RTRIM(@Name));
    SET @Unit          = LTRIM(RTRIM(@Unit));
    SET @Product_group = LTRIM(RTRIM(@Product_group));

    -- Validate Product_id
    IF @Product_id IS NULL OR @Product_id = ''
        THROW 50001, N'Insert failed: Product_id cannot be empty.', 1;

    IF PATINDEX('%[^A-Za-z0-9_-]%', @Product_id) > 0
        THROW 50002, N'Insert failed: Product_id may only contain letters, digits, hyphens (-), or underscores (_).', 1;

    IF EXISTS (SELECT 1 FROM dbo.PRODUCT WHERE Product_id = @Product_id)
        THROW 50003, N'Insert failed: Product_id already exists in PRODUCT.', 1;

    -- Validate Name
    IF @Name IS NULL OR @Name = N''
        THROW 50004, N'Insert failed: Product Name cannot be empty.', 1;

    IF EXISTS (SELECT 1 FROM dbo.PRODUCT WHERE Name = @Name)
        THROW 50005, N'Insert failed: A product with this Name already exists.', 1;

    -- Validate Unit & Product_group
    IF @Unit IS NULL OR @Unit = N''
        THROW 50006, N'Insert failed: Unit cannot be empty (e.g., Piece, Box, Loaf).', 1;

    IF @Product_group IS NULL OR @Product_group = N''
        THROW 50007, N'Insert failed: Product_group cannot be empty (e.g., Bread, Cake, Pastry).', 1;

    -- Validate List_price
    IF @List_price IS NULL OR @List_price <= 0
        THROW 50008, N'Insert failed: List_price must be greater than 0.', 1;

    INSERT INTO dbo.PRODUCT (Product_id, Name, Unit, Product_group, List_price)
    VALUES (@Product_id, @Name, @Unit, @Product_group, @List_price);
END;
GO

-- ============================================================================
-- 2. UPDATE PRODUCT
-- Validates existence, uniqueness (excluding self), and positive List_price.
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.sp_UpdateProduct
    @Product_id    VARCHAR(20),
    @Name          NVARCHAR(120),
    @Unit          NVARCHAR(30),
    @Product_group NVARCHAR(50),
    @List_price    DECIMAL(18, 2)
AS
BEGIN
    SET NOCOUNT ON;

    SET @Product_id    = LTRIM(RTRIM(@Product_id));
    SET @Name          = LTRIM(RTRIM(@Name));
    SET @Unit          = LTRIM(RTRIM(@Unit));
    SET @Product_group = LTRIM(RTRIM(@Product_group));

    -- Validate Product_id and existence
    IF @Product_id IS NULL OR @Product_id = ''
        THROW 50011, N'Update failed: Product_id is required.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.PRODUCT WHERE Product_id = @Product_id)
        THROW 50012, N'Update failed: Product_id does not exist.', 1;

    -- Validate Name and uniqueness against other products
    IF @Name IS NULL OR @Name = N''
        THROW 50013, N'Update failed: Product Name cannot be empty.', 1;

    IF EXISTS (
        SELECT 1
        FROM dbo.PRODUCT
        WHERE Name = @Name AND Product_id <> @Product_id
    )
        THROW 50014, N'Update failed: Another product already uses this Name.', 1;

    -- Validate Unit & Product_group
    IF @Unit IS NULL OR @Unit = N''
        THROW 50015, N'Update failed: Unit cannot be empty.', 1;

    IF @Product_group IS NULL OR @Product_group = N''
        THROW 50016, N'Update failed: Product_group cannot be empty.', 1;

    -- Validate List_price
    IF @List_price IS NULL OR @List_price <= 0
        THROW 50017, N'Update failed: List_price must be greater than 0.', 1;

    UPDATE dbo.PRODUCT
    SET Name          = @Name,
        Unit          = @Unit,
        Product_group = @Product_group,
        List_price    = @List_price
    WHERE Product_id = @Product_id;
END;
GO

-- ============================================================================
-- 3. DELETE PRODUCT
--
-- Purpose of deletion & why it is necessary:
--   Allows administrators to remove erroneously entered or unused draft
--   products from the catalog so staff do not sell or bake invalid items.
--
-- When deletion is ALLOWED:
--   The product exists and has NO operational history in ORDER_ITEM or
--   DAILY_STOCK (any draft entries in PRODUCT_ALLERGEN / RECIPE_ITEM are
--   removed automatically via ON DELETE CASCADE).
--
-- When deletion is NOT ALLOWED:
--   The product has already appeared in DAILY_STOCK (production/inventory log)
--   or ORDER_ITEM (customer receipts), because deleting it would break
--   historical sales auditing and inventory traceability.
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.sp_DeleteProduct
    @Product_id VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Product_id = LTRIM(RTRIM(@Product_id));

    -- Validate Product_id and existence
    IF @Product_id IS NULL OR @Product_id = ''
        THROW 50021, N'Delete failed: Product_id is required.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.PRODUCT WHERE Product_id = @Product_id)
        THROW 50022, N'Delete failed: Product_id does not exist.', 1;

    -- Block deletion if referenced in historical sales
    IF EXISTS (SELECT 1 FROM dbo.ORDER_ITEM WHERE Product_id = @Product_id)
        THROW 50023, N'Delete failed: Product is referenced in ORDER_ITEM. Historical sales records must be preserved.', 1;

    -- Block deletion if referenced in daily production/stock batches
    IF EXISTS (SELECT 1 FROM dbo.DAILY_STOCK WHERE Product_id = @Product_id)
        THROW 50024, N'Delete failed: Product has baking/inventory records in DAILY_STOCK and cannot be deleted.', 1;

    BEGIN TRANSACTION;
        DELETE FROM dbo.PRODUCT
        WHERE Product_id = @Product_id;
    COMMIT TRANSACTION;
END;
GO

/*
-- ============================================================================
-- Quick Demo / Test Cases (run manually after seeding data)
-- ============================================================================
-- 1. Valid Insert:
EXEC dbo.sp_InsertProduct 'PRD_TEST', N'Test Croissant', N'Piece', N'Pastry', 35000;

-- 2. Invalid Insert (List_price <= 0 -> Error 50008):
EXEC dbo.sp_InsertProduct 'PRD_BAD', N'Bad Price Cake', N'Piece', N'Cake', 0;

-- 3. Valid Update:
EXEC dbo.sp_UpdateProduct 'PRD_TEST', N'Test Butter Croissant', N'Piece', N'Pastry', 38000;

-- 4. Delete allowed (draft product with no DAILY_STOCK / ORDER_ITEM):
EXEC dbo.sp_DeleteProduct 'PRD_TEST';

-- 5. Delete blocked (product already used in DAILY_STOCK or ORDER_ITEM -> Error 50023/50024):
-- EXEC dbo.sp_DeleteProduct 'PRD001';
*/
