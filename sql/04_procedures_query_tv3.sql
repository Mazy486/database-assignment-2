-- ============================================================================
-- Assignment 2 - Database Systems (MS SQL Server)
-- Bakery Shop Management System
-- Part 2.3 (TV3): Two query Stored Procedures
--   Proc 1: sp_SearchProductStock      (JOIN + WHERE + ORDER BY)  -> table PRODUCT of 2.1
--   Proc 2: sp_RevenueByProductGroup   (JOIN + SUM/COUNT/AVG + WHERE + GROUP BY + HAVING + ORDER BY)
-- Error convention (same as TV1): THROW 500xx, N'...', 1;
-- ============================================================================
USE BakeryShopDB;
GO

-- ============================================================================
-- PROC 1: List / search products together with their daily-stock batches.
--   LEFT JOIN so products with no batch still appear (these are the ones
--   sp_DeleteProduct allows deleting). Date filters live in the ON clause
--   to keep those products visible.
--   Sort: @Sort_by IN ('name','price','date','group'); @Sort_desc = 1 for DESC.
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.sp_SearchProductStock
    @Keyword       NVARCHAR(120)   = NULL,   -- LIKE on product name
    @Product_group NVARCHAR(50)    = NULL,   -- exact group, NULL = all
    @Min_price     DECIMAL(18, 2)  = NULL,
    @Max_price     DECIMAL(18, 2)  = NULL,
    @From_date     DATE            = NULL,   -- Stock_date >=
    @To_date       DATE            = NULL,   -- Stock_date <=
    @Sort_by       VARCHAR(10)     = 'name',
    @Sort_desc     BIT             = 0
AS
BEGIN
    SET NOCOUNT ON;

    SET @Keyword       = NULLIF(LTRIM(RTRIM(@Keyword)), N'');
    SET @Product_group = NULLIF(LTRIM(RTRIM(@Product_group)), N'');
    SET @Sort_by       = LOWER(ISNULL(LTRIM(RTRIM(@Sort_by)), 'name'));
    SET @Sort_desc     = ISNULL(@Sort_desc, 0);

    IF @Min_price IS NOT NULL AND @Min_price < 0
        THROW 50031, N'Search failed: Min_price must not be negative.', 1;

    IF @Min_price IS NOT NULL AND @Max_price IS NOT NULL AND @Min_price > @Max_price
        THROW 50032, N'Search failed: Min_price must be <= Max_price.', 1;

    IF @From_date IS NOT NULL AND @To_date IS NOT NULL AND @From_date > @To_date
        THROW 50033, N'Search failed: From_date must be <= To_date.', 1;

    IF @Sort_by NOT IN ('name', 'price', 'date', 'group')
        THROW 50034, N'Search failed: Sort_by must be one of name, price, date, group.', 1;

    SELECT p.Product_id,
           p.Name,
           p.Unit,
           p.Product_group,
           p.List_price,
           ds.Stock_id,
           ds.Stock_date,
           ds.Stock_type,
           ds.Qty_made,
           ds.Qty_sold,
           ds.Qty_remain
    FROM dbo.PRODUCT AS p
    LEFT JOIN dbo.DAILY_STOCK AS ds
           ON ds.Product_id = p.Product_id
          AND (@From_date IS NULL OR ds.Stock_date >= @From_date)
          AND (@To_date   IS NULL OR ds.Stock_date <= @To_date)
    WHERE (@Keyword       IS NULL OR p.Name LIKE N'%' + @Keyword + N'%')
      AND (@Product_group IS NULL OR p.Product_group = @Product_group)
      AND (@Min_price     IS NULL OR p.List_price >= @Min_price)
      AND (@Max_price     IS NULL OR p.List_price <= @Max_price)
    ORDER BY
        CASE WHEN @Sort_by = 'name'  AND @Sort_desc = 0 THEN p.Name          END ASC,
        CASE WHEN @Sort_by = 'name'  AND @Sort_desc = 1 THEN p.Name          END DESC,
        CASE WHEN @Sort_by = 'group' AND @Sort_desc = 0 THEN p.Product_group END ASC,
        CASE WHEN @Sort_by = 'group' AND @Sort_desc = 1 THEN p.Product_group END DESC,
        CASE WHEN @Sort_by = 'price' AND @Sort_desc = 0 THEN p.List_price    END ASC,
        CASE WHEN @Sort_by = 'price' AND @Sort_desc = 1 THEN p.List_price    END DESC,
        CASE WHEN @Sort_by = 'date'  AND @Sort_desc = 0 THEN ds.Stock_date   END ASC,
        CASE WHEN @Sort_by = 'date'  AND @Sort_desc = 1 THEN ds.Stock_date   END DESC,
        p.Product_id, ds.Stock_id;
END;
GO

-- ============================================================================
-- PROC 2: Revenue statistics by product group.
--   SALE_ORDER has no order date, so the period filter uses DAILY_STOCK.Stock_date
--   (the batch the item was sold from).
--   Revenue = SUM(ORDER_ITEM.Final_price) = line totals BEFORE order-level discounts.
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.sp_RevenueByProductGroup
    @From_date   DATE            = NULL,
    @To_date     DATE            = NULL,
    @Status      VARCHAR(20)     = 'Completed',   -- New / Completed / Cancelled
    @Min_revenue DECIMAL(18, 2)  = 0,             -- HAVING SUM(Final_price) >= ...
    @Min_orders  INT             = 1              -- HAVING COUNT(DISTINCT Order_id) >= ...
AS
BEGIN
    SET NOCOUNT ON;

    SET @Status      = ISNULL(NULLIF(LTRIM(RTRIM(@Status)), ''), 'Completed');
    SET @Min_revenue = ISNULL(@Min_revenue, 0);
    SET @Min_orders  = ISNULL(@Min_orders, 1);

    IF @Status NOT IN ('New', 'Completed', 'Cancelled')
        THROW 50041, N'Report failed: Status must be New, Completed or Cancelled.', 1;

    IF @From_date IS NOT NULL AND @To_date IS NOT NULL AND @From_date > @To_date
        THROW 50042, N'Report failed: From_date must be <= To_date.', 1;

    IF @Min_revenue < 0
        THROW 50043, N'Report failed: Min_revenue must not be negative.', 1;

    IF @Min_orders < 0
        THROW 50044, N'Report failed: Min_orders must not be negative.', 1;

    SELECT p.Product_group,
           COUNT(DISTINCT so.Order_id)       AS Total_orders,
           SUM(oi.Qty)                       AS Total_qty_sold,
           SUM(oi.Final_price)               AS Total_revenue,
           AVG(oi.Final_price)               AS Avg_line_revenue
    FROM dbo.PRODUCT     AS p
    JOIN dbo.ORDER_ITEM  AS oi ON oi.Product_id = p.Product_id
    JOIN dbo.SALE_ORDER  AS so ON so.Order_id   = oi.Order_id
    JOIN dbo.DAILY_STOCK AS ds ON ds.Stock_id   = oi.Stock_id
    WHERE so.Status = @Status
      AND (@From_date IS NULL OR ds.Stock_date >= @From_date)
      AND (@To_date   IS NULL OR ds.Stock_date <= @To_date)
    GROUP BY p.Product_group
    HAVING SUM(oi.Final_price) >= @Min_revenue
       AND COUNT(DISTINCT so.Order_id) >= @Min_orders
    ORDER BY Total_revenue DESC, p.Product_group;
END;
GO

/*
-- ============================================================================
-- TEST CASES (run after 02_insert_sample_data_part2_tv3.sql)
-- ============================================================================
-- P1.1 All products, default sort (name ASC): 10 products, PRD001 has 3 batches
EXEC dbo.sp_SearchProductStock;

-- P1.2 Filter group + sort by price DESC: only 'Bánh kem' (PRD007 380k, PRD006 120k, PRD008 55k)
EXEC dbo.sp_SearchProductStock @Product_group = N'Bánh kem', @Sort_by = 'price', @Sort_desc = 1;

-- P1.3 Keyword + date range: 'Bánh mì' batches on 2026-11-30 only (STK003, STK004, STK010)
EXEC dbo.sp_SearchProductStock @Keyword = N'Bánh mì', @From_date = '2026-11-30', @To_date = '2026-11-30', @Sort_by = 'date', @Sort_desc = 1;

-- P1.4 Errors -> 50032 / 50033 / 50034
EXEC dbo.sp_SearchProductStock @Min_price = 100000, @Max_price = 50000;
EXEC dbo.sp_SearchProductStock @From_date = '2026-12-01', @To_date = '2026-11-01';
EXEC dbo.sp_SearchProductStock @Sort_by = 'abc';

-- P2.1 Default (Completed): expected
--   Bánh kem   : 3 orders, 8 qty, 895,000
--   Bánh mì    : 5 orders, 20 qty, 440,000
--   Bánh ngọt  : 2 orders, 8 qty, 244,000
--   Thức uống  : 1 order, 3 qty, 112,000
EXEC dbo.sp_RevenueByProductGroup;

-- P2.2 HAVING: Min_revenue = 300000 -> only Bánh kem and Bánh mì
EXEC dbo.sp_RevenueByProductGroup @Min_revenue = 300000;

-- P2.3 HAVING on orders: Min_orders = 3 -> Bánh kem and Bánh mì
EXEC dbo.sp_RevenueByProductGroup @Min_orders = 3;

-- P2.4 Cancelled orders: only 'Bánh ngọt' (ORD009, 170,000)
EXEC dbo.sp_RevenueByProductGroup @Status = 'Cancelled';

-- P2.5 Date filter 2026-11-29 only: Bánh mì (75,000) and Bánh ngọt (76,000)
EXEC dbo.sp_RevenueByProductGroup @From_date = '2026-11-29', @To_date = '2026-11-29';

-- P2.6 Errors -> 50041 / 50042
EXEC dbo.sp_RevenueByProductGroup @Status = 'Done';
EXEC dbo.sp_RevenueByProductGroup @From_date = '2026-12-01', @To_date = '2026-11-01';
*/