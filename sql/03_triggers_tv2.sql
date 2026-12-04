-- ============================================================================
-- Assignment 2 - Database Systems (MS SQL Server)
-- Bakery Shop Management System
-- Part 2.2 (TV2): Triggers for Business Constraint & Derived Attribute
--
--   2.2.1 trg_DailyStock_IngredientConsumption (on DAILY_STOCK)
--         Enforces Semantic Constraint #6: Ingredient Consumption via Recipes.
--         Deducts/restores INGREDIENT.Total_qty for 'Fresh' batches based on
--         RECIPE_ITEM.Qty_per_unit; blocks and rolls back with detailed error
--         if any ingredient stock becomes insufficient (< 0).
--
--   2.2.2 Derived Attribute Chain (B -> A):
--         B = ORDER_ITEM.Final_price  (Qty * Unit_price)
--         A = SALE_ORDER.Total_amount (SUM(Final_price) - SUM(Discount_amount))
--         Implemented via:
--           - trg_OrderItem_ComputeDerivedPrices (on ORDER_ITEM)
--           - trg_OrderDiscount_UpdateOrderTotal (on ORDER_DISCOUNT)
-- ============================================================================
USE BakeryShopDB;
GO

-- ============================================================================
-- 2.2.1 Trigger 1: Business Constraint - Ingredient Consumption via Recipes
--       DML events covered: INSERT, UPDATE, DELETE on DAILY_STOCK
-- ============================================================================
CREATE OR ALTER TRIGGER dbo.trg_DailyStock_IngredientConsumption
ON dbo.DAILY_STOCK
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Nothing to process if both INSERTED and DELETED are empty
    IF NOT EXISTS (SELECT 1 FROM INSERTED) AND NOT EXISTS (SELECT 1 FROM DELETED)
        RETURN;

    -- Compute net ingredient delta per Ingredient_id:
    --   Fresh rows in DELETED restore stock (+ Qty_made * Qty_per_unit)
    --   Fresh rows in INSERTED deduct stock (- Qty_made * Qty_per_unit)
    --   Surplus rows are carried over from yesterday, so they do not consume raw ingredients again.
    ;WITH StockChanges AS (
        SELECT
            d.Product_id,
            CAST(d.Qty_made AS DECIMAL(18, 3)) AS SignedQty
        FROM DELETED AS d
        WHERE d.Stock_type = 'Fresh'

        UNION ALL

        SELECT
            i.Product_id,
            -CAST(i.Qty_made AS DECIMAL(18, 3)) AS SignedQty
        FROM INSERTED AS i
        WHERE i.Stock_type = 'Fresh'
    ),
    IngredientDelta AS (
        SELECT
            r.Ingredient_id,
            SUM(sc.SignedQty * r.Qty_per_unit) AS DeltaQty
        FROM StockChanges AS sc
        INNER JOIN dbo.RECIPE_ITEM AS r
            ON r.Product_id = sc.Product_id
        GROUP BY r.Ingredient_id
        HAVING SUM(sc.SignedQty * r.Qty_per_unit) <> 0
    )
    SELECT
        ing.Ingredient_id,
        ing.Name,
        ing.Base_unit,
        ing.Total_qty AS CurrentQty,
        d.DeltaQty,
        ing.Total_qty + d.DeltaQty AS ProjectedQty
    INTO #AffectedIngredients
    FROM IngredientDelta AS d
    INNER JOIN dbo.INGREDIENT AS ing
        ON ing.Ingredient_id = d.Ingredient_id;

    -- If no recipe ingredients are affected (e.g. only Surplus batches), exit cleanly
    IF NOT EXISTS (SELECT 1 FROM #AffectedIngredients)
        RETURN;

    -- Check if any ingredient falls below zero
    DECLARE @ErrorDetail NVARCHAR(2000);
    SELECT TOP (1)
        @ErrorDetail = CONCAT(
            N'Insufficient ingredient stock to record baking batch. ',
            N'Ingredient [', Ingredient_id, N' - ', Name, N'] currently has ',
            FORMAT(CurrentQty, '0.###'), N' ', Base_unit,
            N', requires ', FORMAT(-DeltaQty, '0.###'), N' ', Base_unit,
            N' (short by ', FORMAT(-ProjectedQty, '0.###'), N' ', Base_unit, N').'
        )
    FROM #AffectedIngredients
    WHERE ProjectedQty < 0
    ORDER BY ProjectedQty ASC;

    IF @ErrorDetail IS NOT NULL
    BEGIN
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW 50010, @ErrorDetail, 1;
        RETURN;
    END;

    -- Apply net stock changes atomically
    UPDATE ing
    SET ing.Total_qty = ing.Total_qty + ai.DeltaQty
    FROM dbo.INGREDIENT AS ing
    INNER JOIN #AffectedIngredients AS ai
        ON ai.Ingredient_id = ing.Ingredient_id;
END;
GO

-- ============================================================================
-- 2.2.2 Trigger 2A: Derived Attribute Chain on ORDER_ITEM
--       Computes B (ORDER_ITEM.Final_price) FIRST, then A (SALE_ORDER.Total_amount)
--       DML events covered: INSERT, UPDATE, DELETE on ORDER_ITEM
-- ============================================================================
CREATE OR ALTER TRIGGER dbo.trg_OrderItem_ComputeDerivedPrices
ON dbo.ORDER_ITEM
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Prevent recursive firing when this trigger updates ORDER_ITEM.Final_price
    IF TRIGGER_NESTLEVEL(OBJECT_ID('dbo.trg_OrderItem_ComputeDerivedPrices')) > 1
        RETURN;

    IF NOT EXISTS (SELECT 1 FROM INSERTED) AND NOT EXISTS (SELECT 1 FROM DELETED)
        RETURN;

    -- Step 1 (Compute derived attribute B first):
    -- Update ORDER_ITEM.Final_price = Qty * Unit_price for inserted/updated rows
    IF EXISTS (SELECT 1 FROM INSERTED)
    BEGIN
        UPDATE oi
        SET oi.Final_price = CAST(oi.Qty AS DECIMAL(18, 2)) * oi.Unit_price
        FROM dbo.ORDER_ITEM AS oi
        INNER JOIN INSERTED AS i
            ON oi.Order_id = i.Order_id
           AND oi.Line_no  = i.Line_no;
    END;

    -- Step 2 (Compute derived attribute A depending on B):
    -- Recompute SALE_ORDER.Total_amount = MAX(0, SUM(ORDER_ITEM.Final_price) - SUM(ORDER_DISCOUNT.Discount_amount))
    ;WITH AffectedOrders AS (
        SELECT Order_id FROM INSERTED
        UNION
        SELECT Order_id FROM DELETED
    ),
    OrderItemSums AS (
        SELECT
            ao.Order_id,
            SUM(ISNULL(oi.Final_price, 0.00)) AS ItemsTotal
        FROM AffectedOrders AS ao
        LEFT JOIN dbo.ORDER_ITEM AS oi
            ON oi.Order_id = ao.Order_id
        GROUP BY ao.Order_id
    ),
    OrderDiscountSums AS (
        SELECT
            ao.Order_id,
            SUM(ISNULL(od.Discount_amount, 0.00)) AS DiscountTotal
        FROM AffectedOrders AS ao
        LEFT JOIN dbo.ORDER_DISCOUNT AS od
            ON od.Order_id = ao.Order_id
        GROUP BY ao.Order_id
    )
    UPDATE so
    SET so.Total_amount = CASE
                              WHEN ois.ItemsTotal - ods.DiscountTotal < 0 THEN 0.00
                              ELSE ois.ItemsTotal - ods.DiscountTotal
                          END
    FROM dbo.SALE_ORDER AS so
    INNER JOIN OrderItemSums AS ois
        ON ois.Order_id = so.Order_id
    INNER JOIN OrderDiscountSums AS ods
        ON ods.Order_id = so.Order_id;
END;
GO

-- ============================================================================
-- 2.2.2 Trigger 2B: Companion Trigger on ORDER_DISCOUNT
--       Keeps SALE_ORDER.Total_amount synchronized when discounts change.
--       DML events covered: INSERT, UPDATE, DELETE on ORDER_DISCOUNT
-- ============================================================================
CREATE OR ALTER TRIGGER dbo.trg_OrderDiscount_UpdateOrderTotal
ON dbo.ORDER_DISCOUNT
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM INSERTED) AND NOT EXISTS (SELECT 1 FROM DELETED)
        RETURN;

    ;WITH AffectedOrders AS (
        SELECT Order_id FROM INSERTED
        UNION
        SELECT Order_id FROM DELETED
    ),
    -- Ensure B (ORDER_ITEM.Final_price) is accurate before aggregating into A (SALE_ORDER.Total_amount)
    ItemRefresh AS (
        SELECT
            oi.Order_id,
            SUM(CAST(oi.Qty AS DECIMAL(18, 2)) * oi.Unit_price) AS ItemsTotal
        FROM dbo.ORDER_ITEM AS oi
        INNER JOIN AffectedOrders AS ao
            ON ao.Order_id = oi.Order_id
        GROUP BY oi.Order_id
    ),
    DiscountRefresh AS (
        SELECT
            od.Order_id,
            SUM(od.Discount_amount) AS DiscountTotal
        FROM dbo.ORDER_DISCOUNT AS od
        INNER JOIN AffectedOrders AS ao
            ON ao.Order_id = od.Order_id
        GROUP BY od.Order_id
    )
    UPDATE so
    SET so.Total_amount = CASE
                              WHEN ISNULL(ir.ItemsTotal, 0.00) - ISNULL(dr.DiscountTotal, 0.00) < 0 THEN 0.00
                              ELSE ISNULL(ir.ItemsTotal, 0.00) - ISNULL(dr.DiscountTotal, 0.00)
                          END
    FROM dbo.SALE_ORDER AS so
    INNER JOIN AffectedOrders AS ao
        ON ao.Order_id = so.Order_id
    LEFT JOIN ItemRefresh AS ir
        ON ir.Order_id = so.Order_id
    LEFT JOIN DiscountRefresh AS dr
        ON dr.Order_id = so.Order_id;
END;
GO
