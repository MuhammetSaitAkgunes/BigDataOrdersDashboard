SET NOCOUNT ON;
SET XACT_ABORT ON;
SET DATEFIRST 1;

DECLARE @OrderCount INT = 500000;
DECLARE @StartDate DATE = '2024-01-01';
DECLARE @EndDate DATE = '2026-04-30';

IF OBJECT_ID('dbo.OrderItems', 'U') IS NOT NULL
    DROP TABLE dbo.OrderItems;
GO

IF OBJECT_ID('dbo.Orders', 'U') IS NOT NULL
    DROP TABLE dbo.Orders;
GO

CREATE TABLE dbo.Orders
(
    OrderId INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    CustomerId INT NOT NULL,
    OrderDate DATETIME2(0) NOT NULL,
    OrderStatus NVARCHAR(30) NOT NULL,
    PaymentMethod NVARCHAR(40) NOT NULL,
    ShippingProvider NVARCHAR(60) NOT NULL,
    ShippingCountry NVARCHAR(100) NOT NULL,
    ShippingCity NVARCHAR(100) NOT NULL,
    ShippingDistrict NVARCHAR(100) NOT NULL,
    ShippingAddress NVARCHAR(200) NOT NULL,
    Currency CHAR(3) NOT NULL,
    ItemCount INT NOT NULL,
    SubtotalAmount DECIMAL(18,2) NOT NULL,
    DiscountAmount DECIMAL(18,2) NOT NULL,
    ShippingFee DECIMAL(18,2) NOT NULL,
    TaxAmount DECIMAL(18,2) NOT NULL,
    TotalAmount DECIMAL(18,2) NOT NULL,
    CreatedDate DATETIME2(0) NOT NULL,
    CONSTRAINT FK_Orders_Customers FOREIGN KEY (CustomerId) REFERENCES dbo.Customers(CustomerId),
    CONSTRAINT CK_Orders_Status CHECK (OrderStatus IN (N'Delivered', N'Shipped', N'Processing', N'Cancelled', N'Returned')),
    CONSTRAINT CK_Orders_Currency CHECK (Currency IN ('EUR','GBP','TRY')),
    CONSTRAINT CK_Orders_ItemCount CHECK (ItemCount > 0),
    CONSTRAINT CK_Orders_Amounts CHECK
    (
        SubtotalAmount >= 0 AND
        DiscountAmount >= 0 AND
        ShippingFee >= 0 AND
        TaxAmount >= 0 AND
        TotalAmount >= 0
    )
);
GO

CREATE TABLE dbo.OrderItems
(
    OrderItemId BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    OrderId INT NOT NULL,
    ProductId INT NOT NULL,
    ProductCode NVARCHAR(50) NOT NULL,
    ProductName NVARCHAR(250) NOT NULL,
    ProductWeightKgAtOrder DECIMAL(10,2) NULL,
    CategoryId INT NOT NULL,
    BrandId INT NOT NULL,
    Quantity INT NOT NULL,
    UnitPriceAtOrder DECIMAL(18,2) NOT NULL,
    CostPriceAtOrder DECIMAL(18,2) NOT NULL,
    Currency CHAR(3) NOT NULL,
    LineSubtotal DECIMAL(18,2) NOT NULL,
    LineDiscountAmount DECIMAL(18,2) NOT NULL,
    LineTotal DECIMAL(18,2) NOT NULL,
    CONSTRAINT FK_OrderItems_Orders FOREIGN KEY (OrderId) REFERENCES dbo.Orders(OrderId),
    CONSTRAINT FK_OrderItems_Products FOREIGN KEY (ProductId) REFERENCES dbo.Products(ProductId),
    CONSTRAINT CK_OrderItems_Quantity CHECK (Quantity > 0),
    CONSTRAINT CK_OrderItems_Currency CHECK (Currency IN ('EUR','GBP','TRY')),
    CONSTRAINT CK_OrderItems_Amounts CHECK
    (
        UnitPriceAtOrder > 0 AND
        CostPriceAtOrder > 0 AND
        UnitPriceAtOrder >= CostPriceAtOrder AND
        LineSubtotal >= 0 AND
        LineDiscountAmount >= 0 AND
        LineTotal >= 0
    )
);
GO

DECLARE @OrderCount INT = 500000;
DECLARE @StartDate DATE = '2024-01-01';
DECLARE @EndDate DATE = '2026-04-30';
DECLARE @CustomerPoolCount INT;
DECLARE @DatePoolCount INT;

IF OBJECT_ID('tempdb..#Repeat') IS NOT NULL DROP TABLE #Repeat;
CREATE TABLE #Repeat (N INT NOT NULL PRIMARY KEY);
INSERT INTO #Repeat (N)
VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13),(14),(15),(16),(17),(18),(19),(20),(21),(22),(23),(24),(25),(26),(27),(28),(29),(30);

IF OBJECT_ID('tempdb..#OrderSeed') IS NOT NULL DROP TABLE #OrderSeed;
WITH
E1(N) AS (SELECT 1 FROM (VALUES (0),(0),(0),(0),(0),(0),(0),(0),(0),(0)) D(N)),
E2(N) AS (SELECT 1 FROM E1 A CROSS JOIN E1 B),
E4(N) AS (SELECT 1 FROM E2 A CROSS JOIN E2 B),
E8(N) AS (SELECT 1 FROM E4 A CROSS JOIN E4 B)
SELECT TOP (@OrderCount)
    ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS OrderId
INTO #OrderSeed
FROM E8;

CREATE UNIQUE CLUSTERED INDEX IX_OrderSeed_OrderId ON #OrderSeed(OrderId);

IF OBJECT_ID('tempdb..#CustomerPool') IS NOT NULL DROP TABLE #CustomerPool;
SELECT
    ROW_NUMBER() OVER (ORDER BY c.CustomerId, r.N) AS CustomerPoolId,
    c.CustomerId,
    c.CustomerCountry,
    c.CustomerCity,
    c.CustomerDistrict,
    c.CustomerAddress,
    CASE
        WHEN c.CustomerCountry = N'Türkiye' AND c.CustomerCity IN (N'İstanbul', N'Ankara', N'İzmir', N'Bursa', N'Kocaeli') THEN N'Urban'
        WHEN c.CustomerCountry = N'Türkiye' AND c.CustomerCity IN (N'Antalya', N'Muğla', N'Aydın', N'Mersin', N'Balıkesir', N'Çanakkale', N'İzmir') THEN N'Coastal'
        WHEN c.CustomerCountry = N'Türkiye' AND c.CustomerCity IN (N'Tunceli', N'Bayburt', N'Artvin', N'Amasya', N'Rize') THEN N'Rural'
        WHEN c.CustomerCity IN (N'London', N'Berlin', N'Paris', N'Rome', N'Milan', N'Madrid', N'Barcelona', N'Amsterdam', N'Warsaw', N'Vienna', N'Zurich') THEN N'Urban'
        ELSE N'Standard'
    END AS MarketSegment
INTO #CustomerPool
FROM dbo.Customers c
INNER JOIN #Repeat r ON r.N <=
    CASE
        WHEN c.CustomerCountry = N'Türkiye' AND c.CustomerCity = N'İstanbul' THEN 9
        WHEN c.CustomerCountry = N'Türkiye' AND c.CustomerCity IN (N'Ankara', N'İzmir') THEN 7
        WHEN c.CustomerCountry = N'Türkiye' AND c.CustomerCity IN (N'Bursa', N'Antalya', N'Kocaeli', N'Konya', N'Adana', N'Gaziantep', N'Mersin') THEN 6
        WHEN c.CustomerCountry = N'Türkiye' AND c.CustomerCity IN (N'Diyarbakır', N'Hatay', N'Manisa', N'Kayseri', N'Samsun', N'Balıkesir') THEN 5
        WHEN c.CustomerCountry = N'Türkiye' AND c.CustomerCity IN (N'Tunceli', N'Bayburt', N'Artvin') THEN 1
        WHEN c.CustomerCountry = N'Türkiye' THEN 3
        WHEN c.CustomerCity IN (N'London', N'Berlin', N'Paris', N'Rome', N'Milan', N'Madrid', N'Barcelona', N'Amsterdam', N'Warsaw', N'Vienna', N'Zurich') THEN 4
        WHEN c.CustomerCity IN (N'Hamburg', N'Munich', N'Manchester', N'Lyon', N'Rotterdam', N'Brussels', N'Lisbon', N'Athens') THEN 3
        ELSE 2
    END;

CREATE UNIQUE CLUSTERED INDEX IX_CustomerPool_CustomerPoolId ON #CustomerPool(CustomerPoolId);
SELECT @CustomerPoolCount = COUNT(*) FROM #CustomerPool;

IF OBJECT_ID('tempdb..#DatePool') IS NOT NULL DROP TABLE #DatePool;
WITH CalendarDays AS
(
    SELECT TOP (DATEDIFF(DAY, @StartDate, @EndDate) + 1)
        DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY OrderId) - 1, @StartDate) AS CalendarDate
    FROM #OrderSeed
),
WeightedDays AS
(
    SELECT
        CalendarDate,
        3
        + CASE WHEN MONTH(CalendarDate) IN (11,12) THEN 5 ELSE 0 END
        + CASE WHEN MONTH(CalendarDate) IN (6,7,8) THEN 1 ELSE 0 END
        + CASE WHEN MONTH(CalendarDate) IN (8,9) THEN 1 ELSE 0 END
        + CASE WHEN DATEPART(WEEKDAY, CalendarDate) IN (5,6,7) THEN 1 ELSE 0 END AS DateWeight
    FROM CalendarDays
)
SELECT
    ROW_NUMBER() OVER (ORDER BY d.CalendarDate, r.N) AS DatePoolId,
    d.CalendarDate
INTO #DatePool
FROM WeightedDays d
INNER JOIN #Repeat r ON r.N <= d.DateWeight;

CREATE UNIQUE CLUSTERED INDEX IX_DatePool_DatePoolId ON #DatePool(DatePoolId);
SELECT @DatePoolCount = COUNT(*) FROM #DatePool;

IF OBJECT_ID('tempdb..#ProductPool') IS NOT NULL DROP TABLE #ProductPool;
WITH ProductBase AS
(
    SELECT
        p.ProductId,
        p.ProductCode,
        p.ProductName,
        p.BrandId,
        p.CategoryId,
        pc.ParentCategoryId AS MainCategoryId,
        p.UnitPrice,
        p.CostPrice,
        p.ProductWeightKg,
        p.Currency,
        p.PopularityScore,
        p.ReviewCount,
        p.SeasonalityScore,
        p.IsActive,
        1
        + CASE WHEN p.IsActive = 1 THEN CAST(p.PopularityScore / 7 AS INT) ELSE 0 END
        + CASE
            WHEN p.IsActive = 0 THEN 0
            WHEN p.ReviewCount >= 3000 THEN 5
            WHEN p.ReviewCount >= 1000 THEN 3
            WHEN p.ReviewCount >= 250 THEN 1
            ELSE 0
          END
        + CASE WHEN p.IsActive = 1 THEN CAST(p.SeasonalityScore / 25 AS INT) ELSE 0 END AS ProductWeight
    FROM dbo.Products p
    INNER JOIN dbo.ProductCategories pc ON pc.CategoryId = p.CategoryId
    WHERE pc.CategoryLevel = 2
)
SELECT
    ROW_NUMBER() OVER (PARTITION BY pb.Currency, pb.MainCategoryId ORDER BY pb.ProductId, r.N) AS PoolRow,
    pb.ProductId,
    pb.ProductCode,
    pb.ProductName,
    pb.BrandId,
    pb.CategoryId,
    pb.MainCategoryId,
    pb.UnitPrice,
    pb.CostPrice,
    pb.ProductWeightKg,
    pb.Currency
INTO #ProductPool
FROM ProductBase pb
INNER JOIN #Repeat r ON r.N <= CASE WHEN pb.ProductWeight > 30 THEN 30 ELSE pb.ProductWeight END;

CREATE UNIQUE CLUSTERED INDEX IX_ProductPool_Key ON #ProductPool(Currency, MainCategoryId, PoolRow);

IF OBJECT_ID('tempdb..#ProductPoolCounts') IS NOT NULL DROP TABLE #ProductPoolCounts;
SELECT
    Currency,
    MainCategoryId,
    COUNT(*) AS PoolCount
INTO #ProductPoolCounts
FROM #ProductPool
GROUP BY Currency, MainCategoryId;

CREATE UNIQUE CLUSTERED INDEX IX_ProductPoolCounts_Key ON #ProductPoolCounts(Currency, MainCategoryId);

IF OBJECT_ID('tempdb..#OrdersWork') IS NOT NULL DROP TABLE #OrdersWork;
SELECT
    os.OrderId,
    cp.CustomerId,
    DATEADD
    (
        MINUTE,
        CASE
            WHEN ABS(CAST(CHECKSUM(os.OrderId, N'hour-mode') AS BIGINT)) % 100 < 85
                THEN 480 + (ABS(CAST(CHECKSUM(os.OrderId, N'day-minute') AS BIGINT)) % 900)
            ELSE ABS(CAST(CHECKSUM(os.OrderId, N'any-minute') AS BIGINT)) % 1440
        END,
        CAST(dp.CalendarDate AS DATETIME2(0))
    ) AS OrderDate,
    CASE
        WHEN cp.CustomerCountry = N'Türkiye' THEN
            CASE
                WHEN ABS(CAST(CHECKSUM(os.OrderId, N'currency') AS BIGINT)) % 100 < 76 THEN 'TRY'
                WHEN ABS(CAST(CHECKSUM(os.OrderId, N'currency') AS BIGINT)) % 100 < 94 THEN 'EUR'
                ELSE 'GBP'
            END
        WHEN cp.CustomerCountry = N'United Kingdom' THEN
            CASE
                WHEN ABS(CAST(CHECKSUM(os.OrderId, N'currency') AS BIGINT)) % 100 < 65 THEN 'GBP'
                WHEN ABS(CAST(CHECKSUM(os.OrderId, N'currency') AS BIGINT)) % 100 < 88 THEN 'EUR'
                ELSE 'TRY'
            END
        ELSE
            CASE
                WHEN ABS(CAST(CHECKSUM(os.OrderId, N'currency') AS BIGINT)) % 100 < 72 THEN 'EUR'
                WHEN ABS(CAST(CHECKSUM(os.OrderId, N'currency') AS BIGINT)) % 100 < 90 THEN 'TRY'
                ELSE 'GBP'
            END
    END AS Currency,
    CASE
        WHEN ABS(CAST(CHECKSUM(os.OrderId, N'item-target') AS BIGINT)) % 100 < 35 THEN 1
        WHEN ABS(CAST(CHECKSUM(os.OrderId, N'item-target') AS BIGINT)) % 100 < 68 THEN 2
        WHEN ABS(CAST(CHECKSUM(os.OrderId, N'item-target') AS BIGINT)) % 100 < 86 THEN 3
        WHEN ABS(CAST(CHECKSUM(os.OrderId, N'item-target') AS BIGINT)) % 100 < 95 THEN 4
        WHEN ABS(CAST(CHECKSUM(os.OrderId, N'item-target') AS BIGINT)) % 100 < 99 THEN 5
        ELSE 6
    END AS LineTarget,
    CASE
        WHEN ABS(CAST(CHECKSUM(os.OrderId, N'payment') AS BIGINT)) % 100 < 44 THEN N'CreditCard'
        WHEN ABS(CAST(CHECKSUM(os.OrderId, N'payment') AS BIGINT)) % 100 < 67 THEN N'DebitCard'
        WHEN ABS(CAST(CHECKSUM(os.OrderId, N'payment') AS BIGINT)) % 100 < 84 THEN N'DigitalWallet'
        WHEN ABS(CAST(CHECKSUM(os.OrderId, N'payment') AS BIGINT)) % 100 < 95 THEN N'BankTransfer'
        ELSE N'CashOnDelivery'
    END AS PaymentMethod,
    CASE
        WHEN cp.CustomerCountry = N'Türkiye' THEN
            CASE
                WHEN ABS(CAST(CHECKSUM(os.OrderId, N'shipper') AS BIGINT)) % 100 < 36 THEN N'Yurtiçi Kargo'
                WHEN ABS(CAST(CHECKSUM(os.OrderId, N'shipper') AS BIGINT)) % 100 < 62 THEN N'MNG Kargo'
                WHEN ABS(CAST(CHECKSUM(os.OrderId, N'shipper') AS BIGINT)) % 100 < 82 THEN N'Aras Kargo'
                ELSE N'Trendline Express'
            END
        WHEN cp.CustomerCountry = N'United Kingdom' THEN N'Royal Mail'
        WHEN cp.CustomerCountry = N'Germany' THEN N'DHL Paket'
        WHEN cp.CustomerCountry = N'France' THEN N'La Poste'
        ELSE N'EuroPost'
    END AS ShippingProvider,
    cp.CustomerCountry AS ShippingCountry,
    cp.CustomerCity AS ShippingCity,
    cp.CustomerDistrict AS ShippingDistrict,
    cp.CustomerAddress AS ShippingAddress,
    cp.MarketSegment
INTO #OrdersWork
FROM #OrderSeed os
INNER JOIN #CustomerPool cp
    ON cp.CustomerPoolId = (ABS(CAST(CHECKSUM(os.OrderId, N'customer') AS BIGINT)) % @CustomerPoolCount) + 1
INNER JOIN #DatePool dp
    ON dp.DatePoolId = (ABS(CAST(CHECKSUM(os.OrderId, N'order-date') AS BIGINT)) % @DatePoolCount) + 1;

CREATE UNIQUE CLUSTERED INDEX IX_OrdersWork_OrderId ON #OrdersWork(OrderId);

IF OBJECT_ID('tempdb..#OrderLines') IS NOT NULL DROP TABLE #OrderLines;
SELECT
    ow.OrderId,
    pp.ProductId,
    pp.ProductCode,
    pp.ProductName,
    pp.ProductWeightKg AS ProductWeightKgAtOrder,
    pp.CategoryId,
    pp.BrandId,
    pp.MainCategoryId,
    CASE
        WHEN pp.MainCategoryId = 1 THEN 1
        WHEN pp.CategoryId IN (61,62,63,64,65,66,67,68,69,70,81,96) THEN 1 + (line_rand.LineRand % 6)
        WHEN pp.MainCategoryId IN (3,4,8,9) THEN 1 + (line_rand.LineRand % 3)
        ELSE 1 + (line_rand.LineRand % 4)
    END AS Quantity,
    pp.UnitPrice AS UnitPriceAtOrder,
    pp.CostPrice AS CostPriceAtOrder,
    pp.Currency,
    CAST(0 AS DECIMAL(18,2)) AS LineSubtotal,
    CAST(0 AS DECIMAL(18,2)) AS LineDiscountAmount,
    CAST(0 AS DECIMAL(18,2)) AS LineTotal,
    ow.OrderDate,
    ow.MarketSegment
INTO #OrderLines
FROM #OrdersWork ow
INNER JOIN #Repeat ln ON ln.N <= ow.LineTarget
CROSS APPLY
(
    SELECT
        ABS(CAST(CHECKSUM(ow.OrderId, ln.N, N'line') AS BIGINT)) AS LineRand,
        ABS(CAST(CHECKSUM(ow.OrderId, ln.N, N'category') AS BIGINT)) % 100 AS CategoryRand
) line_rand
CROSS APPLY
(
    SELECT
        CASE
            WHEN MONTH(ow.OrderDate) IN (8,9) AND line_rand.CategoryRand < 10 THEN 7
            WHEN MONTH(ow.OrderDate) IN (8,9) AND line_rand.CategoryRand < 15 THEN 8
            WHEN MONTH(ow.OrderDate) IN (6,7,8) AND ow.MarketSegment = N'Coastal' AND line_rand.CategoryRand < 35 THEN 5
            WHEN MONTH(ow.OrderDate) IN (6,7,8) AND ow.MarketSegment = N'Coastal' AND line_rand.CategoryRand < 50 THEN 4
            WHEN MONTH(ow.OrderDate) IN (11,12) AND line_rand.CategoryRand < 25 THEN 1
            WHEN MONTH(ow.OrderDate) IN (11,12) AND line_rand.CategoryRand < 45 THEN 3
            WHEN MONTH(ow.OrderDate) IN (11,12) AND line_rand.CategoryRand < 60 THEN 4
            WHEN ow.MarketSegment = N'Urban' THEN
                CASE
                    WHEN line_rand.CategoryRand < 22 THEN 1
                    WHEN line_rand.CategoryRand < 42 THEN 3
                    WHEN line_rand.CategoryRand < 55 THEN 4
                    WHEN line_rand.CategoryRand < 67 THEN 6
                    WHEN line_rand.CategoryRand < 77 THEN 2
                    WHEN line_rand.CategoryRand < 84 THEN 5
                    WHEN line_rand.CategoryRand < 90 THEN 7
                    WHEN line_rand.CategoryRand < 95 THEN 8
                    WHEN line_rand.CategoryRand < 98 THEN 9
                    ELSE 10
                END
            WHEN ow.MarketSegment = N'Rural' THEN
                CASE
                    WHEN line_rand.CategoryRand < 25 THEN 6
                    WHEN line_rand.CategoryRand < 45 THEN 2
                    WHEN line_rand.CategoryRand < 58 THEN 8
                    WHEN line_rand.CategoryRand < 70 THEN 10
                    WHEN line_rand.CategoryRand < 80 THEN 9
                    WHEN line_rand.CategoryRand < 88 THEN 3
                    WHEN line_rand.CategoryRand < 94 THEN 5
                    WHEN line_rand.CategoryRand < 97 THEN 4
                    ELSE 1
                END
            WHEN ow.MarketSegment = N'Coastal' THEN
                CASE
                    WHEN line_rand.CategoryRand < 18 THEN 5
                    WHEN line_rand.CategoryRand < 34 THEN 3
                    WHEN line_rand.CategoryRand < 49 THEN 4
                    WHEN line_rand.CategoryRand < 63 THEN 1
                    WHEN line_rand.CategoryRand < 76 THEN 6
                    WHEN line_rand.CategoryRand < 86 THEN 2
                    WHEN line_rand.CategoryRand < 91 THEN 9
                    WHEN line_rand.CategoryRand < 96 THEN 10
                    WHEN line_rand.CategoryRand < 99 THEN 8
                    ELSE 7
                END
            ELSE
                CASE
                    WHEN line_rand.CategoryRand < 18 THEN 6
                    WHEN line_rand.CategoryRand < 34 THEN 3
                    WHEN line_rand.CategoryRand < 48 THEN 1
                    WHEN line_rand.CategoryRand < 62 THEN 2
                    WHEN line_rand.CategoryRand < 73 THEN 4
                    WHEN line_rand.CategoryRand < 82 THEN 5
                    WHEN line_rand.CategoryRand < 89 THEN 8
                    WHEN line_rand.CategoryRand < 94 THEN 9
                    WHEN line_rand.CategoryRand < 98 THEN 10
                    ELSE 7
                END
        END AS TargetMainCategoryId
) target_main
INNER JOIN #ProductPoolCounts ppc
    ON ppc.Currency = ow.Currency
   AND ppc.MainCategoryId = target_main.TargetMainCategoryId
INNER JOIN #ProductPool pp
    ON pp.Currency = ppc.Currency
   AND pp.MainCategoryId = ppc.MainCategoryId
   AND pp.PoolRow = (line_rand.LineRand % ppc.PoolCount) + 1;

UPDATE ol
SET
    LineSubtotal = ROUND(ol.UnitPriceAtOrder * ol.Quantity, 2),
    LineDiscountAmount = ROUND
    (
        ol.UnitPriceAtOrder * ol.Quantity *
        CASE
            WHEN MONTH(ol.OrderDate) = 11 AND ABS(CAST(CHECKSUM(ol.OrderId, ol.ProductId, N'discount') AS BIGINT)) % 100 < 35 THEN 0.12
            WHEN MONTH(ol.OrderDate) = 12 AND ABS(CAST(CHECKSUM(ol.OrderId, ol.ProductId, N'discount') AS BIGINT)) % 100 < 20 THEN 0.08
            WHEN ABS(CAST(CHECKSUM(ol.OrderId, ol.ProductId, N'discount') AS BIGINT)) % 100 < 12 THEN 0.05
            ELSE 0
        END,
        2
    )
FROM #OrderLines ol;

UPDATE #OrderLines
SET LineTotal = LineSubtotal - LineDiscountAmount;

CREATE CLUSTERED INDEX IX_OrderLines_OrderId ON #OrderLines(OrderId);

IF OBJECT_ID('tempdb..#OrderTotals') IS NOT NULL DROP TABLE #OrderTotals;
SELECT
    OrderId,
    SUM(Quantity) AS ItemCount,
    SUM(LineSubtotal) AS SubtotalAmount,
    SUM(LineDiscountAmount) AS DiscountAmount,
    SUM(LineTotal) AS DiscountedLineTotal,
    MAX(CASE WHEN MainCategoryId = 3 THEN 1 ELSE 0 END) AS HasFashion,
    MAX(CASE WHEN MainCategoryId = 6 THEN 1 ELSE 0 END) AS HasGrocery
INTO #OrderTotals
FROM #OrderLines
GROUP BY OrderId;

CREATE UNIQUE CLUSTERED INDEX IX_OrderTotals_OrderId ON #OrderTotals(OrderId);

IF OBJECT_ID('tempdb..#OrderFinancials') IS NOT NULL DROP TABLE #OrderFinancials;
SELECT
    ow.OrderId,
    CASE
        WHEN ow.OrderDate >= '2026-04-20' AND ABS(CAST(CHECKSUM(ow.OrderId, N'status') AS BIGINT)) % 100 < 45 THEN N'Processing'
        WHEN ow.OrderDate >= '2026-04-20' AND ABS(CAST(CHECKSUM(ow.OrderId, N'status') AS BIGINT)) % 100 < 75 THEN N'Shipped'
        WHEN ow.OrderDate >= '2026-04-20' AND ABS(CAST(CHECKSUM(ow.OrderId, N'status') AS BIGINT)) % 100 < 95 THEN N'Delivered'
        WHEN ow.OrderDate >= '2026-04-20' THEN N'Cancelled'
        WHEN ot.HasFashion = 1 AND ABS(CAST(CHECKSUM(ow.OrderId, N'status') AS BIGINT)) % 100 < 8 THEN N'Returned'
        WHEN ot.HasGrocery = 1 AND ABS(CAST(CHECKSUM(ow.OrderId, N'status') AS BIGINT)) % 100 < 2 THEN N'Returned'
        WHEN ABS(CAST(CHECKSUM(ow.OrderId, N'status') AS BIGINT)) % 100 < 4 THEN N'Cancelled'
        WHEN ABS(CAST(CHECKSUM(ow.OrderId, N'status') AS BIGINT)) % 100 < 7 THEN N'Shipped'
        WHEN ABS(CAST(CHECKSUM(ow.OrderId, N'status') AS BIGINT)) % 100 < 8 THEN N'Processing'
        ELSE N'Delivered'
    END AS OrderStatus,
    CASE
        WHEN ow.Currency = 'TRY' AND ot.DiscountedLineTotal >= 750 THEN 0
        WHEN ow.Currency = 'EUR' AND ot.DiscountedLineTotal >= 50 THEN 0
        WHEN ow.Currency = 'GBP' AND ot.DiscountedLineTotal >= 45 THEN 0
        WHEN ow.Currency = 'TRY' THEN CASE WHEN ow.ShippingCountry = N'Türkiye' THEN 39.90 ELSE 99.90 END
        WHEN ow.Currency = 'EUR' THEN CASE WHEN ow.ShippingCountry = N'Türkiye' THEN 5.90 ELSE 7.90 END
        ELSE CASE WHEN ow.ShippingCountry = N'United Kingdom' THEN 3.90 ELSE 6.90 END
    END AS ShippingFee,
    ROUND(ot.DiscountedLineTotal * CASE WHEN ow.Currency = 'TRY' THEN 0.20 ELSE 0.19 END, 2) AS TaxAmount
INTO #OrderFinancials
FROM #OrdersWork ow
INNER JOIN #OrderTotals ot ON ot.OrderId = ow.OrderId;

CREATE UNIQUE CLUSTERED INDEX IX_OrderFinancials_OrderId ON #OrderFinancials(OrderId);

SET IDENTITY_INSERT dbo.Orders ON;

INSERT INTO dbo.Orders
(
    OrderId,
    CustomerId,
    OrderDate,
    OrderStatus,
    PaymentMethod,
    ShippingProvider,
    ShippingCountry,
    ShippingCity,
    ShippingDistrict,
    ShippingAddress,
    Currency,
    ItemCount,
    SubtotalAmount,
    DiscountAmount,
    ShippingFee,
    TaxAmount,
    TotalAmount,
    CreatedDate
)
SELECT
    ow.OrderId,
    ow.CustomerId,
    ow.OrderDate,
    ofn.OrderStatus,
    ow.PaymentMethod,
    ow.ShippingProvider,
    ow.ShippingCountry,
    ow.ShippingCity,
    ow.ShippingDistrict,
    ow.ShippingAddress,
    ow.Currency,
    ot.ItemCount,
    ot.SubtotalAmount,
    ot.DiscountAmount,
    ofn.ShippingFee,
    ofn.TaxAmount,
    ot.DiscountedLineTotal + ofn.ShippingFee + ofn.TaxAmount AS TotalAmount,
    DATEADD(SECOND, ABS(CAST(CHECKSUM(ow.OrderId, N'created') AS BIGINT)) % 3600, ow.OrderDate) AS CreatedDate
FROM #OrdersWork ow
INNER JOIN #OrderTotals ot ON ot.OrderId = ow.OrderId
INNER JOIN #OrderFinancials ofn ON ofn.OrderId = ow.OrderId
ORDER BY ow.OrderId;

SET IDENTITY_INSERT dbo.Orders OFF;

INSERT INTO dbo.OrderItems
(
    OrderId,
    ProductId,
    ProductCode,
    ProductName,
    ProductWeightKgAtOrder,
    CategoryId,
    BrandId,
    Quantity,
    UnitPriceAtOrder,
    CostPriceAtOrder,
    Currency,
    LineSubtotal,
    LineDiscountAmount,
    LineTotal
)
SELECT
    OrderId,
    ProductId,
    ProductCode,
    ProductName,
    ProductWeightKgAtOrder,
    CategoryId,
    BrandId,
    Quantity,
    UnitPriceAtOrder,
    CostPriceAtOrder,
    Currency,
    LineSubtotal,
    LineDiscountAmount,
    LineTotal
FROM #OrderLines
ORDER BY OrderId, ProductId;

CREATE INDEX IX_Orders_CustomerId_OrderDate ON dbo.Orders(CustomerId, OrderDate);
CREATE INDEX IX_Orders_OrderDate_Status ON dbo.Orders(OrderDate, OrderStatus);
CREATE INDEX IX_Orders_City_Currency ON dbo.Orders(ShippingCountry, ShippingCity, Currency);
CREATE INDEX IX_OrderItems_OrderId ON dbo.OrderItems(OrderId);
CREATE INDEX IX_OrderItems_ProductId ON dbo.OrderItems(ProductId);
CREATE INDEX IX_OrderItems_CategoryId ON dbo.OrderItems(CategoryId);
GO

-- Validation queries
SELECT COUNT(*) AS OrderCount FROM dbo.Orders;
GO

SELECT COUNT(*) AS OrderItemCount FROM dbo.OrderItems;
GO

SELECT
    MIN(OrderDate) AS MinOrderDate,
    MAX(OrderDate) AS MaxOrderDate
FROM dbo.Orders;
GO

SELECT COUNT(*) AS OrphanCustomerOrders
FROM dbo.Orders o
LEFT JOIN dbo.Customers c ON c.CustomerId = o.CustomerId
WHERE c.CustomerId IS NULL;
GO

SELECT COUNT(*) AS OrphanOrderItems
FROM dbo.OrderItems oi
LEFT JOIN dbo.Orders o ON o.OrderId = oi.OrderId
WHERE o.OrderId IS NULL;
GO

SELECT COUNT(*) AS OrphanProductItems
FROM dbo.OrderItems oi
LEFT JOIN dbo.Products p ON p.ProductId = oi.ProductId
WHERE p.ProductId IS NULL;
GO

SELECT COUNT(*) AS UnitPriceMismatchCount
FROM dbo.OrderItems oi
INNER JOIN dbo.Products p ON p.ProductId = oi.ProductId
WHERE oi.UnitPriceAtOrder <> p.UnitPrice;
GO

SELECT COUNT(*) AS CostPriceMismatchCount
FROM dbo.OrderItems oi
INNER JOIN dbo.Products p ON p.ProductId = oi.ProductId
WHERE oi.CostPriceAtOrder <> p.CostPrice;
GO

SELECT COUNT(*) AS CurrencyMismatchCount
FROM dbo.OrderItems oi
INNER JOIN dbo.Products p ON p.ProductId = oi.ProductId
WHERE oi.Currency <> p.Currency;
GO

SELECT COUNT(*) AS ProductSnapshotMismatchCount
FROM dbo.OrderItems oi
INNER JOIN dbo.Products p ON p.ProductId = oi.ProductId
WHERE
    oi.ProductCode <> p.ProductCode OR
    oi.ProductName <> p.ProductName OR
    oi.CategoryId <> p.CategoryId OR
    oi.BrandId <> p.BrandId;
GO

SELECT COUNT(*) AS ProductWeightMismatchCount
FROM dbo.OrderItems oi
INNER JOIN dbo.Products p ON p.ProductId = oi.ProductId
WHERE ISNULL(oi.ProductWeightKgAtOrder, -1) <> ISNULL(p.ProductWeightKg, -1);
GO

SELECT COUNT(*) AS MultiCurrencyOrderCount
FROM
(
    SELECT OrderId
    FROM dbo.OrderItems
    GROUP BY OrderId
    HAVING COUNT(DISTINCT Currency) > 1
) x;
GO

SELECT COUNT(*) AS OrderSubtotalMismatchCount
FROM dbo.Orders o
INNER JOIN
(
    SELECT OrderId, SUM(LineSubtotal) AS SubtotalAmount, SUM(LineDiscountAmount) AS DiscountAmount, SUM(LineTotal) AS DiscountedLineTotal
    FROM dbo.OrderItems
    GROUP BY OrderId
) oi ON oi.OrderId = o.OrderId
WHERE
    o.SubtotalAmount <> oi.SubtotalAmount OR
    o.DiscountAmount <> oi.DiscountAmount OR
    o.TotalAmount <> oi.DiscountedLineTotal + o.ShippingFee + o.TaxAmount;
GO

SELECT
    o.ShippingCountry,
    o.ShippingCity,
    COUNT(*) AS OrderCount,
    COUNT(DISTINCT o.CustomerId) AS CustomerCount,
    CAST(COUNT(*) * 1.0 / NULLIF(COUNT(DISTINCT o.CustomerId), 0) AS DECIMAL(18,2)) AS OrdersPerCustomer
FROM dbo.Orders o
GROUP BY o.ShippingCountry, o.ShippingCity
ORDER BY OrdersPerCustomer DESC, OrderCount DESC;
GO

SELECT
    pc.CategoryName AS MainCategory,
    o.OrderStatus,
    COUNT(*) AS OrderItemRows
FROM dbo.OrderItems oi
INNER JOIN dbo.ProductCategories sc ON sc.CategoryId = oi.CategoryId
INNER JOIN dbo.ProductCategories pc ON pc.CategoryId = sc.ParentCategoryId
INNER JOIN dbo.Orders o ON o.OrderId = oi.OrderId
GROUP BY pc.CategoryName, o.OrderStatus
ORDER BY pc.CategoryName, o.OrderStatus;
GO

SELECT
    YEAR(OrderDate) AS OrderYear,
    MONTH(OrderDate) AS OrderMonth,
    COUNT(*) AS OrderCount
FROM dbo.Orders
GROUP BY YEAR(OrderDate), MONTH(OrderDate)
ORDER BY OrderYear, OrderMonth;
GO

SELECT TOP (50)
    p.ProductId,
    p.ProductCode,
    p.ProductName,
    p.PopularityScore,
    COUNT(*) AS OrderItemRows,
    SUM(oi.Quantity) AS UnitsSold
FROM dbo.OrderItems oi
INNER JOIN dbo.Products p ON p.ProductId = oi.ProductId
GROUP BY p.ProductId, p.ProductCode, p.ProductName, p.PopularityScore
ORDER BY UnitsSold DESC, p.PopularityScore DESC;
GO
