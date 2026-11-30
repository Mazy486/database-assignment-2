-- ============================================================================
-- Assignment 2 - Database Systems (MS SQL Server)
-- Bakery Shop Management System
-- Part 1.1: Database & Table Creation (20 tables mapped from Assignment 1)
-- ============================================================================
USE master;


GO
IF DB_ID(N'BakeryShopDB') IS NOT NULL
    BEGIN
        ALTER DATABASE BakeryShopDB
            SET SINGLE_USER 
            WITH ROLLBACK IMMEDIATE;
        DROP DATABASE BakeryShopDB;
    END


GO
CREATE DATABASE BakeryShopDB;


GO
USE BakeryShopDB;


GO
-- ============================================================================
-- 1. Core Staff, Accounts, Suppliers, Ingredients & Products
-- ============================================================================
CREATE TABLE EMPLOYEE (
    Employee_id VARCHAR (20)   NOT NULL,
    User_id     VARCHAR (20)   NOT NULL,
    Fullname    NVARCHAR (100) NOT NULL,
    Username    VARCHAR (50)   NOT NULL,
    Password    VARCHAR (255)  NOT NULL,
    Role        VARCHAR (20)   NOT NULL,
    Is_active   BIT            CONSTRAINT DF_Employee_Active DEFAULT (1) NOT NULL,
    Super_id    VARCHAR (20)   NULL,
    CONSTRAINT PK_EMPLOYEE PRIMARY KEY (Employee_id),
    CONSTRAINT UQ_Employee_UserId UNIQUE (User_id),
    CONSTRAINT UQ_Employee_Username UNIQUE (Username),
    CONSTRAINT FK_Employee_Supervisor FOREIGN KEY (Super_id) REFERENCES EMPLOYEE (Employee_id),
    CONSTRAINT CK_Employee_Role CHECK (Role IN ('Cashier', 'Kitchen_staff', 'Kitchen_manager', 'Admin')),
    -- Prevent direct self-supervision (multi-hop cycles & role bounds handled via trigger/proc)
    CONSTRAINT CK_Employee_NoSelfSupervision CHECK (Super_id IS NULL
                                                    OR Super_id <> Employee_id)
);


GO
CREATE TABLE EMPLOYEE_PHONE (
    Employee_id VARCHAR (20) NOT NULL,
    Phone       VARCHAR (15) NOT NULL,
    CONSTRAINT PK_EMPLOYEE_PHONE PRIMARY KEY (Employee_id, Phone),
    CONSTRAINT FK_EmployeePhone_Employee FOREIGN KEY (Employee_id) REFERENCES EMPLOYEE (Employee_id) ON DELETE CASCADE,
    CONSTRAINT CK_EmployeePhone_Format CHECK (LEN(Phone) BETWEEN 9 AND 15
                                              AND Phone NOT LIKE '%[^0-9+]%')
);


GO
CREATE TABLE CASHIER (
    cashier_id VARCHAR (20) NOT NULL,
    CONSTRAINT PK_CASHIER PRIMARY KEY (cashier_id),
    CONSTRAINT FK_Cashier_Employee FOREIGN KEY (cashier_id) REFERENCES EMPLOYEE (Employee_id)
);


GO
-- Normalized from 'kichen_ staff_id' / 'kichen_staff_id' in final_maping.drawio
CREATE TABLE KITCHEN_STAFF (
    kitchen_staff_id VARCHAR (20) NOT NULL,
    CONSTRAINT PK_KITCHEN_STAFF PRIMARY KEY (kitchen_staff_id),
    CONSTRAINT FK_KitchenStaff_Employee FOREIGN KEY (kitchen_staff_id) REFERENCES EMPLOYEE (Employee_id)
);


GO
CREATE TABLE KITCHEN_MANAGER (
    kitchen_manager_id VARCHAR (20) NOT NULL,
    CONSTRAINT PK_KITCHEN_MANAGER PRIMARY KEY (kitchen_manager_id),
    CONSTRAINT FK_KitchenManager_Employee FOREIGN KEY (kitchen_manager_id) REFERENCES EMPLOYEE (Employee_id)
);


GO
CREATE TABLE ADMIN (
    admin_id VARCHAR (20) NOT NULL,
    CONSTRAINT PK_ADMIN PRIMARY KEY (admin_id),
    CONSTRAINT FK_Admin_Employee FOREIGN KEY (admin_id) REFERENCES EMPLOYEE (Employee_id)
);


GO
CREATE TABLE ACTIVITY_LOG (
    Log_id      VARCHAR (20)   NOT NULL,
    Target_type VARCHAR (50)   NOT NULL,
    Target_id   VARCHAR (20)   NOT NULL,
    Action      VARCHAR (50)   NOT NULL,
    Reason      NVARCHAR (500) NULL,
    Created_at  DATETIME2      CONSTRAINT DF_ActivityLog_CreatedAt DEFAULT (GETDATE()) NOT NULL,
    Employee_id VARCHAR (20)   NOT NULL,
    CONSTRAINT PK_ACTIVITY_LOG PRIMARY KEY (Log_id),
    CONSTRAINT FK_ActivityLog_Employee FOREIGN KEY (Employee_id) REFERENCES EMPLOYEE (Employee_id),
    CONSTRAINT CK_ActivityLog_ReasonNotBlank CHECK (Reason IS NULL
                                                    OR LEN(LTRIM(RTRIM(Reason))) > 0)
);


GO
CREATE TABLE SUPPLIER (
    Supplier_id VARCHAR (20)   NOT NULL,
    Name        NVARCHAR (150) NOT NULL,
    Phone       VARCHAR (15)   NOT NULL,
    Street      NVARCHAR (150) NOT NULL,
    District    NVARCHAR (100) NOT NULL,
    City        NVARCHAR (100) NOT NULL,
    CONSTRAINT PK_SUPPLIER PRIMARY KEY (Supplier_id),
    CONSTRAINT CK_Supplier_PhoneFormat CHECK (LEN(Phone) BETWEEN 9 AND 15
                                              AND Phone NOT LIKE '%[^0-9+]%')
);


GO
CREATE TABLE INGREDIENT (
    Ingredient_id VARCHAR (20)    NOT NULL,
    Name          NVARCHAR (100)  NOT NULL,
    Base_unit     NVARCHAR (30)   NOT NULL,
    Total_qty     DECIMAL (18, 3) CONSTRAINT DF_Ingredient_TotalQty DEFAULT (0) NOT NULL,
    CONSTRAINT PK_INGREDIENT PRIMARY KEY (Ingredient_id),
    CONSTRAINT UQ_Ingredient_Name UNIQUE (Name),
    CONSTRAINT CK_Ingredient_NonNegativeQty CHECK (Total_qty >= 0)
);


GO
-- Central table for Section 2.1 (Insert / Update / Delete Stored Procedures)
CREATE TABLE PRODUCT (
    Product_id    VARCHAR (20)    NOT NULL,
    Name          NVARCHAR (120)  NOT NULL,
    Unit          NVARCHAR (30)   NOT NULL,
    Product_group NVARCHAR (50)   NOT NULL,
    List_price    DECIMAL (18, 2) NOT NULL,
    CONSTRAINT PK_PRODUCT PRIMARY KEY (Product_id),
    CONSTRAINT UQ_Product_Name UNIQUE (Name),
    CONSTRAINT CK_Product_PositivePrice CHECK (List_price > 0)
);


GO
CREATE TABLE PRODUCT_ALLERGEN (
    Product_id VARCHAR (20)   NOT NULL,
    Allergen   NVARCHAR (100) NOT NULL,
    CONSTRAINT PK_PRODUCT_ALLERGEN PRIMARY KEY (Product_id, Allergen),
    CONSTRAINT FK_ProductAllergen_Product FOREIGN KEY (Product_id) REFERENCES PRODUCT (Product_id) ON DELETE CASCADE
);


GO
CREATE TABLE RECIPE_ITEM (
    Product_id    VARCHAR (20)    NOT NULL,
    Ingredient_id VARCHAR (20)    NOT NULL,
    Qty_per_unit  DECIMAL (18, 3) NOT NULL,
    CONSTRAINT PK_RECIPE_ITEM PRIMARY KEY (Product_id, Ingredient_id),
    CONSTRAINT FK_RecipeItem_Product FOREIGN KEY (Product_id) REFERENCES PRODUCT (Product_id) ON DELETE CASCADE,
    CONSTRAINT FK_RecipeItem_Ingredient FOREIGN KEY (Ingredient_id) REFERENCES INGREDIENT (Ingredient_id),
    CONSTRAINT CK_RecipeItem_PositiveQty CHECK (Qty_per_unit > 0)
);


GO
-- ============================================================================
-- 2. Procurement, Daily Stock & Discount Configuration
-- ============================================================================
CREATE TABLE PURCHASE (
    Purchase_id        VARCHAR (20)  NOT NULL,
    Purchase_date      DATETIME2     CONSTRAINT DF_Purchase_Date DEFAULT (GETDATE()) NOT NULL,
    Scan_path          VARCHAR (500) NULL,
    kitchen_manager_id VARCHAR (20)  NOT NULL,
    Supplier_id        VARCHAR (20)  NOT NULL,
    CONSTRAINT PK_PURCHASE PRIMARY KEY (Purchase_id),
    CONSTRAINT FK_Purchase_KitchenManager FOREIGN KEY (kitchen_manager_id) REFERENCES KITCHEN_MANAGER (kitchen_manager_id),
    CONSTRAINT FK_Purchase_Supplier FOREIGN KEY (Supplier_id) REFERENCES SUPPLIER (Supplier_id)
);


GO
CREATE TABLE PURCHASE_ITEM (
    Purchase_id   VARCHAR (20)    NOT NULL,
    Line_no       INT             NOT NULL,
    Qty           DECIMAL (18, 3) NOT NULL,
    Unit_price    DECIMAL (18, 2) NOT NULL,
    Ingredient_id VARCHAR (20)    NOT NULL,
    CONSTRAINT PK_PURCHASE_ITEM PRIMARY KEY (Purchase_id, Line_no),
    CONSTRAINT FK_PurchaseItem_Purchase FOREIGN KEY (Purchase_id) REFERENCES PURCHASE (Purchase_id) ON DELETE CASCADE,
    CONSTRAINT FK_PurchaseItem_Ingredient FOREIGN KEY (Ingredient_id) REFERENCES INGREDIENT (Ingredient_id),
    CONSTRAINT CK_PurchaseItem_LineNo CHECK (Line_no > 0),
    CONSTRAINT CK_PurchaseItem_Qty CHECK (Qty > 0),
    CONSTRAINT CK_PurchaseItem_UnitPrice CHECK (Unit_price >= 0)
);


GO
CREATE TABLE DAILY_STOCK (
    Stock_id         VARCHAR (20) NOT NULL,
    Stock_date       DATE         NOT NULL,
    Stock_type       VARCHAR (20) NOT NULL,
    Qty_made         INT          NOT NULL,
    Qty_remain       INT          CONSTRAINT DF_DailyStock_Remain DEFAULT (0) NOT NULL,
    Qty_held         INT          CONSTRAINT DF_DailyStock_Held DEFAULT (0) NOT NULL,
    Qty_discard      INT          CONSTRAINT DF_DailyStock_Discard DEFAULT (0) NOT NULL,
    Qty_sold         INT          CONSTRAINT DF_DailyStock_Sold DEFAULT (0) NOT NULL,
    Product_id       VARCHAR (20) NOT NULL,
    kitchen_staff_id VARCHAR (20) NOT NULL,
    CONSTRAINT PK_DAILY_STOCK PRIMARY KEY (Stock_id),
    CONSTRAINT FK_DailyStock_Product FOREIGN KEY (Product_id) REFERENCES PRODUCT (Product_id),
    CONSTRAINT FK_DailyStock_KitchenStaff FOREIGN KEY (kitchen_staff_id) REFERENCES KITCHEN_STAFF (kitchen_staff_id),
    CONSTRAINT CK_DailyStock_Type CHECK (Stock_type IN ('Fresh', 'Surplus')),
    CONSTRAINT CK_DailyStock_NonNegativeQtys CHECK (Qty_made >= 0
                                                    AND Qty_remain >= 0
                                                    AND Qty_held >= 0
                                                    AND Qty_discard >= 0
                                                    AND Qty_sold >= 0),
    -- Semantic Constraint #1: Daily Stock Balance
    CONSTRAINT CK_DailyStock_Balance CHECK (Qty_made = Qty_sold + Qty_remain + Qty_held + Qty_discard),
    CONSTRAINT CK_DailyStock_SoldCeiling CHECK (Qty_sold <= Qty_made),
    -- Semantic Constraint #2: Reservation Quota Ceiling
    CONSTRAINT CK_DailyStock_HeldCeiling CHECK (Qty_held <= Qty_made - Qty_sold - Qty_discard)
);


GO
CREATE TABLE PROMOTION_CODE (
    Promotion_id   VARCHAR (20)    NOT NULL,
    Code           VARCHAR (50)    NOT NULL,
    Discount_type  VARCHAR (20)    NOT NULL,
    Discount_value DECIMAL (18, 2) NOT NULL,
    Valid_from     DATETIME2       NOT NULL,
    Valid_to       DATETIME2       NOT NULL,
    Product_scope  NVARCHAR (100)  NOT NULL,
    Status         VARCHAR (20)    CONSTRAINT DF_Promo_Status DEFAULT ('Active') NOT NULL,
    admin_id       VARCHAR (20)    NOT NULL,
    Created_at     DATETIME2       CONSTRAINT DF_Promo_CreatedAt DEFAULT (GETDATE()) NOT NULL,
    CONSTRAINT PK_PROMOTION_CODE PRIMARY KEY (Promotion_id),
    CONSTRAINT UQ_PromotionCode_Code UNIQUE (Code),
    CONSTRAINT FK_Promo_Admin FOREIGN KEY (admin_id) REFERENCES ADMIN (admin_id),
    CONSTRAINT CK_Promo_DiscountType CHECK (Discount_type IN ('Percent', 'Fixed')),
    CONSTRAINT CK_Promo_DiscountValue CHECK (Discount_value > 0),
    CONSTRAINT CK_Promo_PercentCap CHECK (Discount_type <> 'Percent'
                                          OR Discount_value <= 100),
    CONSTRAINT CK_Promo_ValidPeriod CHECK (Valid_to >= Valid_from),
    CONSTRAINT CK_Promo_Status CHECK (Status IN ('Active', 'Inactive', 'Expired'))
);


GO
CREATE TABLE COUNTER_POLICY (
    Policy_id      VARCHAR (20)   NOT NULL,
    Condition_desc NVARCHAR (255) NOT NULL,
    Benefit_desc   NVARCHAR (255) NOT NULL,
    Is_active      BIT            CONSTRAINT DF_Policy_Active DEFAULT (1) NOT NULL,
    Valid_from     DATETIME2      NOT NULL,
    Valid_to       DATETIME2      NOT NULL,
    Configured_at  DATETIME2      CONSTRAINT DF_Policy_ConfiguredAt DEFAULT (GETDATE()) NOT NULL,
    admin_id       VARCHAR (20)   NOT NULL,
    CONSTRAINT PK_COUNTER_POLICY PRIMARY KEY (Policy_id),
    CONSTRAINT FK_Policy_Admin FOREIGN KEY (admin_id) REFERENCES ADMIN (admin_id),
    CONSTRAINT CK_Policy_ValidPeriod CHECK (Valid_to >= Valid_from)
);


GO
-- ============================================================================
-- 3. Sales Orders, Line Items & Applied Discounts
-- ============================================================================
CREATE TABLE SALE_ORDER (
    Order_id           VARCHAR (20)    NOT NULL,
    Customer_name      NVARCHAR (100)  NOT NULL,
    Customer_phone     VARCHAR (15)    NULL,
    Order_type         VARCHAR (25)    NOT NULL,
    Status             VARCHAR (20)    CONSTRAINT DF_SaleOrder_Status DEFAULT ('New') NOT NULL,
    Pickup_time        DATETIME2       NULL,
    Total_amount       DECIMAL (18, 2) CONSTRAINT DF_SaleOrder_Total DEFAULT (0) NOT NULL,
    actual_pickup_time DATETIME2       NULL,
    Payment_method     VARCHAR (30)    NULL,
    cashier_id         VARCHAR (20)    NOT NULL,
    CONSTRAINT PK_SALE_ORDER PRIMARY KEY (Order_id),
    CONSTRAINT FK_SaleOrder_Cashier FOREIGN KEY (cashier_id) REFERENCES CASHIER (cashier_id),
    CONSTRAINT CK_SaleOrder_OrderType CHECK (Order_type IN ('Walk-in', 'Phone_reservation')),
    CONSTRAINT CK_SaleOrder_Status CHECK (Status IN ('New', 'Completed', 'Cancelled')),
    CONSTRAINT CK_SaleOrder_PhoneFormat CHECK (Customer_phone IS NULL
                                               OR (LEN(Customer_phone) BETWEEN 9 AND 15
                                                   AND Customer_phone NOT LIKE '%[^0-9+]%')),
    CONSTRAINT CK_SaleOrder_ReservationNeedsPhone CHECK (Order_type <> 'Phone_reservation'
                                                         OR Customer_phone IS NOT NULL),
    CONSTRAINT CK_SaleOrder_TotalAmount CHECK (Total_amount >= 0),
    CONSTRAINT CK_SaleOrder_PaymentMethod CHECK (Payment_method IS NULL
                                                 OR Payment_method IN ('Cash', 'Card', 'Transfer', 'E-Wallet', 'Free'))
);


GO
CREATE TABLE ORDER_ITEM (
    Order_id    VARCHAR (20)    NOT NULL,
    Line_no     INT             NOT NULL,
    Qty         INT             NOT NULL,
    Unit_price  DECIMAL (18, 2) NOT NULL,
    Final_price DECIMAL (18, 2) CONSTRAINT DF_OrderItem_FinalPrice DEFAULT (0) NOT NULL,
    Product_id  VARCHAR (20)    NOT NULL,
    Stock_id    VARCHAR (20)    NOT NULL,
    CONSTRAINT PK_ORDER_ITEM PRIMARY KEY (Order_id, Line_no),
    CONSTRAINT FK_OrderItem_SaleOrder FOREIGN KEY (Order_id) REFERENCES SALE_ORDER (Order_id),
    CONSTRAINT FK_OrderItem_Product FOREIGN KEY (Product_id) REFERENCES PRODUCT (Product_id),
    CONSTRAINT FK_OrderItem_DailyStock FOREIGN KEY (Stock_id) REFERENCES DAILY_STOCK (Stock_id),
    CONSTRAINT CK_OrderItem_LineNo CHECK (Line_no > 0),
    CONSTRAINT CK_OrderItem_Qty CHECK (Qty > 0),
    CONSTRAINT CK_OrderItem_Prices CHECK (Unit_price >= 0
                                          AND Final_price >= 0)
);


GO
CREATE TABLE ORDER_DISCOUNT (
    Order_discount_id VARCHAR (20)    NOT NULL,
    Discount_amount   DECIMAL (18, 2) NOT NULL,
    Promotion_id      VARCHAR (20)    NULL,
    Policy_id         VARCHAR (20)    NULL,
    Order_id          VARCHAR (20)    NOT NULL,
    CONSTRAINT PK_ORDER_DISCOUNT PRIMARY KEY (Order_discount_id),
    CONSTRAINT FK_OrderDiscount_Promo FOREIGN KEY (Promotion_id) REFERENCES PROMOTION_CODE (Promotion_id),
    CONSTRAINT FK_OrderDiscount_Policy FOREIGN KEY (Policy_id) REFERENCES COUNTER_POLICY (Policy_id),
    CONSTRAINT FK_OrderDiscount_Order FOREIGN KEY (Order_id) REFERENCES SALE_ORDER (Order_id),
    CONSTRAINT CK_OrderDiscount_Amount CHECK (Discount_amount >= 0),
    -- Semantic Constraint #8 (part 1): Mutual Exclusivity of Discount Origins
    CONSTRAINT CK_OrderDiscount_ExclusiveOrigin CHECK ((Promotion_id IS NOT NULL
                                                        AND Policy_id IS NULL)
                                                       OR (Promotion_id IS NULL
                                                           AND Policy_id IS NOT NULL))
);