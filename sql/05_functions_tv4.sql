-- ============================================================================
-- Assignment 2 - Database Systems (MS SQL Server)
-- Bakery Shop Management System
-- Part 2.4 (TV4): Two scalar functions using CURSOR + IF + WHILE loop
--
--   Function 1: dbo.fn_MaxBakeableQty(@Product_id)
--       How many units of a product can still be baked with the CURRENT
--       ingredient stock (INGREDIENT.Total_qty) according to its recipe
--       (RECIPE_ITEM.Qty_per_unit). The answer is limited by the scarcest
--       ingredient (the "bottleneck").
--       Business use: the kitchen checks this BEFORE recording a Fresh batch
--       in DAILY_STOCK, so Trigger 1 (trg_DailyStock_IngredientConsumption)
--       never has to reject the batch.
--
--   Function 2: dbo.fn_ProductSellThroughRate(@Product_id, @From_date, @To_date)
--       Sell-through rate (%) of a product over a period:
--           (Qty_sold + Qty_held of every batch) / (Qty_made of FRESH batches)
--       Surplus batches are leftovers carried over from an earlier Fresh batch,
--       so their Qty_made is NOT counted again as production (avoids counting
--       the same bread twice), but what they sold IS counted.
--       Business use: decide whether to bake more / less of a product.
--
-- Input validation: SQL Server does not allow THROW / RAISERROR inside a
-- function, so invalid input is reported with NEGATIVE RETURN CODES
-- (shared by both functions; the UI in Section 3.3 maps them to messages):
--     -1  Product_id is empty / NULL
--     -2  Product_id does not exist in PRODUCT
--     -3  No data to compute (product has no recipe / no Fresh batch in range)
--     -4  Date range missing or From_date > To_date          (function 2 only)
--     -5  Date range longer than 366 days                    (function 2 only)
--
-- Run order: schema -> sample data part 1 -> procedures -> triggers
--            -> sample data part 2 -> 04_procedures_query_tv3 -> THIS FILE
-- ============================================================================
USE BakeryShopDB;
GO

-- ============================================================================
-- FUNCTION 1: Maximum number of units that can be baked from current stock
-- ============================================================================
CREATE OR ALTER FUNCTION dbo.fn_MaxBakeableQty
(
    @Product_id VARCHAR(20)
)
RETURNS INT
AS
BEGIN
    DECLARE @Id VARCHAR(20) = LTRIM(RTRIM(ISNULL(@Product_id, '')));

    -- ---------------- Input validation (queries used for checking) ----------
    IF @Id = ''
        RETURN -1;

    IF NOT EXISTS (SELECT 1 FROM dbo.PRODUCT WHERE Product_id = @Id)
        RETURN -2;

    IF NOT EXISTS (SELECT 1 FROM dbo.RECIPE_ITEM WHERE Product_id = @Id)
        RETURN -3;   -- e.g. drinks that have no recipe

    -- ---------------- Cursor over the recipe of the product -----------------
    DECLARE @Ingredient_id VARCHAR(20),
            @Total_qty     DECIMAL(18, 3),
            @Qty_per_unit  DECIMAL(18, 3),
            @Possible      INT,
            @MaxQty        INT = NULL;

    DECLARE cur_recipe CURSOR LOCAL FAST_FORWARD FOR
        SELECT r.Ingredient_id, i.Total_qty, r.Qty_per_unit
        FROM dbo.RECIPE_ITEM AS r
        INNER JOIN dbo.INGREDIENT AS i
            ON i.Ingredient_id = r.Ingredient_id
        WHERE r.Product_id = @Id
        ORDER BY r.Ingredient_id;

    OPEN cur_recipe;
    FETCH NEXT FROM cur_recipe INTO @Ingredient_id, @Total_qty, @Qty_per_unit;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- An ingredient that is out of stock blocks baking completely
        IF @Total_qty <= 0
        BEGIN
            SET @MaxQty = 0;
            BREAK;
        END;

        -- Units this single ingredient allows
        SET @Possible = CAST(FLOOR(@Total_qty / @Qty_per_unit) AS INT);

        -- Keep the minimum over all ingredients (the bottleneck)
        IF @MaxQty IS NULL OR @Possible < @MaxQty
            SET @MaxQty = @Possible;

        FETCH NEXT FROM cur_recipe INTO @Ingredient_id, @Total_qty, @Qty_per_unit;
    END;

    CLOSE cur_recipe;
    DEALLOCATE cur_recipe;

    RETURN ISNULL(@MaxQty, 0);
END;
GO

-- ============================================================================
-- FUNCTION 2: Sell-through rate (%) of a product in a date range
-- ============================================================================
CREATE OR ALTER FUNCTION dbo.fn_ProductSellThroughRate
(
    @Product_id VARCHAR(20),
    @From_date  DATE,
    @To_date    DATE
)
RETURNS DECIMAL(6, 2)
AS
BEGIN
    DECLARE @Id VARCHAR(20) = LTRIM(RTRIM(ISNULL(@Product_id, '')));

    -- ---------------- Input validation --------------------------------------
    IF @Id = ''
        RETURN -1;

    IF NOT EXISTS (SELECT 1 FROM dbo.PRODUCT WHERE Product_id = @Id)
        RETURN -2;

    IF @From_date IS NULL OR @To_date IS NULL OR @From_date > @To_date
        RETURN -4;

    IF DATEDIFF(DAY, @From_date, @To_date) > 366
        RETURN -5;

    -- ---------------- Cursor over the batches in the period -----------------
    DECLARE @Stock_type  VARCHAR(20),
            @Qty_made    INT,
            @Qty_sold    INT,
            @Qty_held    INT,
            @TotalMade   INT = 0,   -- produced (Fresh only)
            @TotalOut    INT = 0,   -- sold + reserved (all batches)
            @Rate        DECIMAL(9, 2);

    DECLARE cur_batch CURSOR LOCAL FAST_FORWARD FOR
        SELECT Stock_type, Qty_made, Qty_sold, Qty_held
        FROM dbo.DAILY_STOCK
        WHERE Product_id = @Id
          AND Stock_date BETWEEN @From_date AND @To_date
        ORDER BY Stock_date, Stock_id;

    OPEN cur_batch;
    FETCH NEXT FROM cur_batch INTO @Stock_type, @Qty_made, @Qty_sold, @Qty_held;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @Stock_type = 'Fresh'
            SET @TotalMade = @TotalMade + @Qty_made;
        -- 'Surplus' = leftovers of an earlier Fresh batch: not new production

        SET @TotalOut = @TotalOut + @Qty_sold + @Qty_held;

        FETCH NEXT FROM cur_batch INTO @Stock_type, @Qty_made, @Qty_sold, @Qty_held;
    END;

    CLOSE cur_batch;
    DEALLOCATE cur_batch;

    -- No Fresh production in the period -> nothing to compare against
    IF @TotalMade = 0
        RETURN -3;

    SET @Rate = ROUND(@TotalOut * 100.0 / @TotalMade, 2);

    -- Surplus sold in the period may come from a Fresh batch baked before
    -- From_date, so the ratio can exceed 100%: cap it.
    IF @Rate > 100
        SET @Rate = 100;

    RETURN @Rate;
END;
GO

/*
-- ============================================================================
-- DEMO / TEST CASES (run after all sample data is loaded)
-- ============================================================================

-- ---------------- Function 1: fn_MaxBakeableQty ----------------------------
-- F1.1 Normal cases
SELECT dbo.fn_MaxBakeableQty('PRD001') AS Baguette,          -- limited by ING001 bread flour
       dbo.fn_MaxBakeableQty('PRD007') AS StrawberryCake;    -- limited by ING007 whipping cream (82 with original sample data)

-- F1.2 Cross-check with a set-based query (must give the same numbers)
SELECT r.Product_id, MIN(FLOOR(i.Total_qty / r.Qty_per_unit)) AS Expected
FROM RECIPE_ITEM r JOIN INGREDIENT i ON i.Ingredient_id = r.Ingredient_id
GROUP BY r.Product_id;

-- F1.3 All products at once
SELECT Product_id, Name, dbo.fn_MaxBakeableQty(Product_id) AS Max_bakeable
FROM PRODUCT ORDER BY Product_id;

-- F1.4 Validation codes
SELECT dbo.fn_MaxBakeableQty('')       AS Empty_id,     -- -1
       dbo.fn_MaxBakeableQty('PRD999') AS Not_found,    -- -2
       dbo.fn_MaxBakeableQty('PRD009') AS No_recipe;    -- -3 (coffee has no recipe)

-- F1.5 Out-of-stock ingredient -> 0  (inside a transaction, nothing is kept)
BEGIN TRAN;
    EXEC dbo.sp_InsertProduct 'PRD_DEMO', N'Bánh hạnh nhân demo', N'Cái', N'Bánh ngọt', 30000;
    INSERT INTO RECIPE_ITEM (Product_id, Ingredient_id, Qty_per_unit)
    VALUES ('PRD_DEMO', 'ING002', 0.050),
           ('PRD_DEMO', 'ING012', 0.020);           -- ING012 almonds = 0.000 kg
    SELECT dbo.fn_MaxBakeableQty('PRD_DEMO') AS Almond_cake;   -- 0
ROLLBACK;

-- ---------------- Function 2: fn_ProductSellThroughRate ---------------------
-- F2.1 Normal cases (period 29/11 - 30/11)
--   PRD001: Fresh made 12 + 30 = 42; sold 3 + 10 + 6 (Surplus) = 19 -> 45.24
--   PRD007: made 4; sold 1 + held 2 = 3                             -> 75.00
--   PRD009: made 40; sold 2                                         ->  5.00
SELECT dbo.fn_ProductSellThroughRate('PRD001', '2026-11-29', '2026-11-30') AS Baguette,
       dbo.fn_ProductSellThroughRate('PRD007', '2026-11-29', '2026-11-30') AS StrawberryCake,
       dbo.fn_ProductSellThroughRate('PRD009', '2026-11-29', '2026-11-30') AS Coffee;

-- F2.2 Ranking all products
SELECT Product_id, Name,
       dbo.fn_ProductSellThroughRate(Product_id, '2026-11-29', '2026-11-30') AS Sell_through_pct
FROM PRODUCT
ORDER BY Sell_through_pct DESC;

-- F2.3 Validation codes
SELECT dbo.fn_ProductSellThroughRate(NULL,     '2026-11-29', '2026-11-30') AS Empty_id,     -- -1
       dbo.fn_ProductSellThroughRate('PRD999', '2026-11-29', '2026-11-30') AS Not_found,    -- -2
       dbo.fn_ProductSellThroughRate('PRD001', '2026-10-01', '2026-10-31') AS No_batches,   -- -3
       dbo.fn_ProductSellThroughRate('PRD001', '2026-12-01', '2026-11-01') AS Bad_range,    -- -4
       dbo.fn_ProductSellThroughRate('PRD001', '2025-01-01', '2026-11-30') AS Too_long;     -- -5
*/
