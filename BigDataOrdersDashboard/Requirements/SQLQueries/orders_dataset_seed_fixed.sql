
SET NOCOUNT ON;
SET XACT_ABORT ON;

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
    PaymentStatus NVARCHAR(30) NOT NULL,
    PaymentMethod NVARCHAR(30) NOT NULL,
    SalesChannel NVARCHAR(30) NOT NULL,
    DeviceType NVARCHAR(20) NOT NULL,
    OrderCountry NVARCHAR(100) NOT NULL,
    OrderCity NVARCHAR(100) NOT NULL,
    OrderDistrict NVARCHAR(100) NOT NULL,
    Currency CHAR(3) NOT NULL,
    SubTotal DECIMAL(18,2) NOT NULL CONSTRAINT DF_Orders_SubTotal DEFAULT (0),
    DiscountAmount DECIMAL(18,2) NOT NULL CONSTRAINT DF_Orders_DiscountAmount DEFAULT (0),
    ShippingFee DECIMAL(18,2) NOT NULL CONSTRAINT DF_Orders_ShippingFee DEFAULT (0),
    TaxAmount DECIMAL(18,2) NOT NULL CONSTRAINT DF_Orders_TaxAmount DEFAULT (0),
    TotalAmount DECIMAL(18,2) NOT NULL CONSTRAINT DF_Orders_TotalAmount DEFAULT (0),
    ItemCount INT NOT NULL,
    IsReturned BIT NOT NULL CONSTRAINT DF_Orders_IsReturned DEFAULT (0),
    CreatedDate DATETIME2(0) NOT NULL CONSTRAINT DF_Orders_CreatedDate DEFAULT (SYSDATETIME()),
    CONSTRAINT FK_Orders_Customers FOREIGN KEY (CustomerId) REFERENCES dbo.Customers(CustomerId),
    CONSTRAINT CK_Orders_Currency CHECK (Currency IN ('TRY','EUR','GBP')),
    CONSTRAINT CK_Orders_OrderStatus CHECK (OrderStatus IN ('Pending','Confirmed','Processing','Shipped','Delivered','Cancelled','Returned','Refunded')),
    CONSTRAINT CK_Orders_PaymentStatus CHECK (PaymentStatus IN ('Pending','Authorized','Paid','Partially Refunded','Refunded','Failed','Voided')),
    CONSTRAINT CK_Orders_PaymentMethod CHECK (PaymentMethod IN ('Credit Card','Debit Card','Bank Transfer','Digital Wallet','Cash On Delivery')),
    CONSTRAINT CK_Orders_SalesChannel CHECK (SalesChannel IN ('Web','Mobile App','Marketplace','Call Center')),
    CONSTRAINT CK_Orders_DeviceType CHECK (DeviceType IN ('Desktop','Mobile','Tablet')),
    CONSTRAINT CK_Orders_ItemCount CHECK (ItemCount BETWEEN 1 AND 8),
    CONSTRAINT CK_Orders_Amounts CHECK (SubTotal >= 0 AND DiscountAmount >= 0 AND ShippingFee >= 0 AND TaxAmount >= 0 AND TotalAmount >= 0)
);
GO

CREATE TABLE dbo.OrderItems
(
    OrderItemId BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    OrderId INT NOT NULL,
    ProductId INT NOT NULL,
    Quantity INT NOT NULL,
    UnitPrice DECIMAL(18,2) NOT NULL,
    DiscountAmount DECIMAL(18,2) NOT NULL CONSTRAINT DF_OrderItems_DiscountAmount DEFAULT (0),
    LineTotal DECIMAL(18,2) NOT NULL,
    IsReturned BIT NOT NULL CONSTRAINT DF_OrderItems_IsReturned DEFAULT (0),
    CreatedDate DATETIME2(0) NOT NULL,
    CONSTRAINT FK_OrderItems_Orders FOREIGN KEY (OrderId) REFERENCES dbo.Orders(OrderId),
    CONSTRAINT FK_OrderItems_Products FOREIGN KEY (ProductId) REFERENCES dbo.Products(ProductId),
    CONSTRAINT CK_OrderItems_Quantity CHECK (Quantity BETWEEN 1 AND 12),
    CONSTRAINT CK_OrderItems_Amounts CHECK (UnitPrice > 0 AND DiscountAmount >= 0 AND LineTotal >= 0)
);
GO

CREATE INDEX IX_Orders_CustomerId_OrderDate ON dbo.Orders(CustomerId, OrderDate DESC);
CREATE INDEX IX_Orders_OrderDate ON dbo.Orders(OrderDate DESC);
CREATE INDEX IX_Orders_Status ON dbo.Orders(OrderStatus, PaymentStatus);
CREATE INDEX IX_Orders_Geo ON dbo.Orders(OrderCountry, OrderCity, OrderDistrict);

CREATE INDEX IX_OrderItems_OrderId ON dbo.OrderItems(OrderId);
CREATE INDEX IX_OrderItems_ProductId ON dbo.OrderItems(ProductId);
CREATE INDEX IX_OrderItems_CreatedDate ON dbo.OrderItems(CreatedDate DESC);
GO

IF OBJECT_ID('dbo.Customers', 'U') IS NULL
BEGIN
    THROW 50001, 'dbo.Customers tablosu bulunamadi. Once customer scriptini calistirin.', 1;
END;

IF OBJECT_ID('dbo.Products', 'U') IS NULL
BEGIN
    THROW 50002, 'dbo.Products tablosu bulunamadi. Once products dataset scriptini calistirin.', 1;
END;

IF OBJECT_ID('dbo.ProductCategories', 'U') IS NULL
BEGIN
    THROW 50003, 'dbo.ProductCategories tablosu bulunamadi. Once product categories scriptini calistirin.', 1;
END;
GO

DECLARE @TargetOrders INT = 1500000;
DECLARE @MonthsBack INT = 24;
DECLARE @Today DATETIME2(0) = SYSDATETIME();
DECLARE @StartDate DATE = DATEFROMPARTS(YEAR(DATEADD(MONTH, -@MonthsBack, @Today)), MONTH(DATEADD(MONTH, -@MonthsBack, @Today)), 1);

DECLARE @RateTRY_EUR DECIMAL(18,6) = 35.000000;
DECLARE @RateTRY_GBP DECIMAL(18,6) = 41.000000;

PRINT 'Preparing weighted pools...';

IF OBJECT_ID('tempdb..#EligibleCustomers') IS NOT NULL DROP TABLE #EligibleCustomers;
IF OBJECT_ID('tempdb..#CustomerPool') IS NOT NULL DROP TABLE #CustomerPool;
IF OBJECT_ID('tempdb..#ProductPool') IS NOT NULL DROP TABLE #ProductPool;
IF OBJECT_ID('tempdb..#MonthPool') IS NOT NULL DROP TABLE #MonthPool;
IF OBJECT_ID('tempdb..#OrderSeed') IS NOT NULL DROP TABLE #OrderSeed;
IF OBJECT_ID('tempdb..#OrderAgg') IS NOT NULL DROP TABLE #OrderAgg;

;WITH CustomerBase AS
(
    SELECT
        c.CustomerId,
        c.CustomerCountry,
        c.CustomerCity,
        c.CustomerDistrict,
        CustomerEligibility =
            CASE
                WHEN c.CustomerCountry = N'Türkiye' THEN 78
                WHEN c.CustomerCountry IN (N'United Kingdom', N'Germany', N'France', N'Italy', N'Spain', N'Netherlands', N'Poland') THEN 73
                WHEN c.CustomerCountry IN (N'Belgium', N'Sweden', N'Austria', N'Switzerland', N'Czechia', N'Portugal', N'Greece', N'Ireland', N'Romania') THEN 69
                ELSE 61
            END,
        WeightScore =
            CASE
                WHEN c.CustomerCountry = N'Türkiye' THEN 10
                WHEN c.CustomerCountry = N'United Kingdom' THEN 8
                WHEN c.CustomerCountry IN (N'Germany', N'France', N'Italy', N'Spain') THEN 7
                WHEN c.CustomerCountry IN (N'Netherlands', N'Poland', N'Belgium', N'Sweden') THEN 6
                ELSE 4
            END
            +
            CASE
                WHEN c.CustomerCity IN (N'İstanbul', N'Ankara', N'İzmir', N'Bursa', N'Antalya', N'Adana', N'Kocaeli', N'Konya', N'Gaziantep', N'Mersin', N'London', N'Berlin', N'Paris', N'Rome', N'Madrid', N'Barcelona', N'Amsterdam', N'Warsaw', N'Manchester', N'Milan', N'Naples', N'Birmingham', N'Hamburg', N'Munich', N'Lyon', N'Marseille') THEN 5
                WHEN c.CustomerCity IN (N'Kayseri', N'Eskişehir', N'Samsun', N'Sakarya', N'Trabzon', N'Rennes', N'Seville', N'Valencia', N'Leeds', N'Rotterdam', N'Kraków', N'Wrocław', N'Stockholm', N'Göteborg', N'Lisbon', N'Prague', N'Vienna', N'Dublin', N'Bucharest') THEN 3
                ELSE 1
            END
            +
            CASE
                WHEN ABS(CHECKSUM(c.CustomerId, 'vip')) % 100 < 7 THEN 4
                WHEN ABS(CHECKSUM(c.CustomerId, 'vip')) % 100 < 23 THEN 2
                ELSE 0
            END
    FROM dbo.Customers c
)
SELECT
    CustomerId,
    CustomerCountry,
    CustomerCity,
    CustomerDistrict,
    WeightScore
INTO #EligibleCustomers
FROM CustomerBase
WHERE ABS(CHECKSUM(CustomerId, 'eligible')) % 100 < CustomerEligibility;

CREATE CLUSTERED INDEX IX_EligibleCustomers_CustomerId ON #EligibleCustomers(CustomerId);

SELECT IDENTITY(INT,1,1) AS PoolRowId,
       e.CustomerId,
       e.CustomerCountry,
       e.CustomerCity,
       e.CustomerDistrict
INTO #CustomerPool
FROM #EligibleCustomers e
CROSS APPLY
(
    SELECT TOP (CASE WHEN e.WeightScore < 1 THEN 1 ELSE e.WeightScore END) 1 AS x
    FROM sys.all_objects so
) w;

CREATE UNIQUE CLUSTERED INDEX IX_CustomerPool_PoolRowId ON #CustomerPool(PoolRowId);

;WITH ProductBase AS
(
    SELECT
        p.ProductId,
        p.CategoryId,
        pc.ParentCategoryId AS MainCategoryId,
        p.PopularityScore,
        p.ReturnRate,
        p.Currency,
        WeightScore =
            CASE
                WHEN p.PopularityScore >= 85 THEN 14
                WHEN p.PopularityScore >= 75 THEN 11
                WHEN p.PopularityScore >= 65 THEN 8
                WHEN p.PopularityScore >= 50 THEN 5
                ELSE 2
            END
            +
            CASE
                WHEN pc.ParentCategoryId IN (6,4,3) THEN 2   -- Grocery, Beauty, Fashion
                WHEN pc.ParentCategoryId IN (1,8,9) THEN 1   -- Electronics, Baby, Pet
                ELSE 0
            END
    FROM dbo.Products p
    INNER JOIN dbo.ProductCategories pc
        ON pc.CategoryId = p.CategoryId
)
SELECT IDENTITY(INT,1,1) AS PoolRowId,
       pb.ProductId,
       pb.CategoryId,
       pb.MainCategoryId,
       pb.ReturnRate,
       pb.Currency
INTO #ProductPool
FROM ProductBase pb
CROSS APPLY
(
    SELECT TOP (CASE WHEN pb.WeightScore < 1 THEN 1 ELSE pb.WeightScore END) 1 AS x
    FROM sys.all_objects so
) w;

CREATE UNIQUE CLUSTERED INDEX IX_ProductPool_PoolRowId ON #ProductPool(PoolRowId);

CREATE TABLE #MonthPool
(
    PoolRowId INT IDENTITY(1,1) PRIMARY KEY,
    MonthStart DATE NOT NULL
);

DECLARE @m INT = 0;
WHILE @m < @MonthsBack
BEGIN
    DECLARE @MonthStart DATE = DATEADD(MONTH, -@m, DATEFROMPARTS(YEAR(@Today), MONTH(@Today), 1));
    DECLARE @MonthNo INT = MONTH(@MonthStart);
    DECLARE @MonthWeight INT =
        CASE
            WHEN @MonthNo IN (11, 12) THEN 12
            WHEN @MonthNo IN (5, 6, 7) THEN 8
            WHEN @MonthNo IN (1, 2, 9, 10) THEN 7
            ELSE 6
        END;

    ;WITH Tally AS
    (
        SELECT TOP (@MonthWeight) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS rn
        FROM sys.all_objects
    )
    INSERT INTO #MonthPool(MonthStart)
    SELECT @MonthStart
    FROM Tally;

    SET @m += 1;
END;

DECLARE @EligibleCustomerCount INT = (SELECT COUNT(*) FROM #EligibleCustomers);
DECLARE @CustomerPoolSize INT = (SELECT COUNT(*) FROM #CustomerPool);
DECLARE @ProductPoolSize INT = (SELECT COUNT(*) FROM #ProductPool);
DECLARE @MonthPoolSize INT = (SELECT COUNT(*) FROM #MonthPool);

PRINT CONCAT('Eligible customers: ', @EligibleCustomerCount);
PRINT CONCAT('Customer pool size: ', @CustomerPoolSize);
PRINT CONCAT('Product pool size: ', @ProductPoolSize);
PRINT CONCAT('Month pool size: ', @MonthPoolSize);

;WITH N AS
(
    SELECT TOP (@TargetOrders)
        ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS rn
    FROM sys.all_objects a
    CROSS JOIN sys.all_objects b
    CROSS JOIN sys.all_objects c
)
SELECT
    n.rn AS OrderId,
    cp.CustomerId,
    cp.CustomerCountry AS OrderCountry,
    cp.CustomerCity AS OrderCity,
    cp.CustomerDistrict AS OrderDistrict,
    CASE
        WHEN cp.CustomerCountry = N'Türkiye' THEN 'TRY'
        WHEN cp.CustomerCountry = N'United Kingdom' THEN 'GBP'
        ELSE 'EUR'
    END AS Currency,
    CASE
        WHEN ABS(CHECKSUM(n.rn, 'items')) % 100 < 20 THEN 1
        WHEN ABS(CHECKSUM(n.rn, 'items')) % 100 < 48 THEN 2
        WHEN ABS(CHECKSUM(n.rn, 'items')) % 100 < 70 THEN 3
        WHEN ABS(CHECKSUM(n.rn, 'items')) % 100 < 85 THEN 4
        WHEN ABS(CHECKSUM(n.rn, 'items')) % 100 < 93 THEN 5
        WHEN ABS(CHECKSUM(n.rn, 'items')) % 100 < 97 THEN 6
        WHEN ABS(CHECKSUM(n.rn, 'items')) % 100 < 99 THEN 7
        ELSE 8
    END AS ItemCount,
    CASE
        WHEN ABS(CHECKSUM(n.rn, 'channel')) % 100 < 49 THEN N'Web'
        WHEN ABS(CHECKSUM(n.rn, 'channel')) % 100 < 82 THEN N'Mobile App'
        WHEN ABS(CHECKSUM(n.rn, 'channel')) % 100 < 96 THEN N'Marketplace'
        ELSE N'Call Center'
    END AS SalesChannel,
    CASE
        WHEN ABS(CHECKSUM(n.rn, 'device')) % 100 < 56 THEN N'Mobile'
        WHEN ABS(CHECKSUM(n.rn, 'device')) % 100 < 88 THEN N'Desktop'
        ELSE N'Tablet'
    END AS DeviceType,
    CASE
        WHEN ABS(CHECKSUM(n.rn, 'payment')) % 100 < 59 THEN N'Credit Card'
        WHEN ABS(CHECKSUM(n.rn, 'payment')) % 100 < 83 THEN N'Debit Card'
        WHEN ABS(CHECKSUM(n.rn, 'payment')) % 100 < 94 THEN N'Digital Wallet'
        WHEN ABS(CHECKSUM(n.rn, 'payment')) % 100 < 98 THEN N'Bank Transfer'
        ELSE CASE WHEN cp.CustomerCountry = N'Türkiye' THEN N'Cash On Delivery' ELSE N'Credit Card' END
    END AS PaymentMethod,
    DATEADD
    (
        MINUTE,
        (ABS(CHECKSUM(n.rn, 'minute')) % 1440),
        CAST
        (
            DATEFROMPARTS
            (
                YEAR(mp.MonthStart),
                MONTH(mp.MonthStart),
                1 + (ABS(CHECKSUM(n.rn, 'day')) % DAY(EOMONTH(mp.MonthStart)))
            )
            AS DATETIME2(0)
        )
    ) AS OrderDate
INTO #OrderSeed
FROM N
INNER JOIN #CustomerPool cp
    ON cp.PoolRowId = ((ABS(CHECKSUM(n.rn, 'cust')) % @CustomerPoolSize) + 1)
INNER JOIN #MonthPool mp
    ON mp.PoolRowId = ((ABS(CHECKSUM(n.rn, 'month')) % @MonthPoolSize) + 1);

CREATE UNIQUE CLUSTERED INDEX IX_OrderSeed_OrderId ON #OrderSeed(OrderId);
CREATE INDEX IX_OrderSeed_CustomerId ON #OrderSeed(CustomerId);
CREATE INDEX IX_OrderSeed_OrderDate ON #OrderSeed(OrderDate);

PRINT 'Inserting Orders...';

SET IDENTITY_INSERT dbo.Orders ON;

INSERT INTO dbo.Orders
(
    OrderId,
    CustomerId,
    OrderDate,
    OrderStatus,
    PaymentStatus,
    PaymentMethod,
    SalesChannel,
    DeviceType,
    OrderCountry,
    OrderCity,
    OrderDistrict,
    Currency,
    SubTotal,
    DiscountAmount,
    ShippingFee,
    TaxAmount,
    TotalAmount,
    ItemCount,
    IsReturned,
    CreatedDate
)
SELECT
    os.OrderId,
    os.CustomerId,
    os.OrderDate,
    CASE
        WHEN DATEDIFF(DAY, os.OrderDate, @Today) <= 1 THEN
            CASE
                WHEN ABS(CHECKSUM(os.OrderId, 'fresh')) % 100 < 18 THEN N'Pending'
                WHEN ABS(CHECKSUM(os.OrderId, 'fresh')) % 100 < 44 THEN N'Confirmed'
                WHEN ABS(CHECKSUM(os.OrderId, 'fresh')) % 100 < 74 THEN N'Processing'
                ELSE N'Shipped'
            END
        WHEN DATEDIFF(DAY, os.OrderDate, @Today) <= 7 THEN
            CASE
                WHEN ABS(CHECKSUM(os.OrderId, 'week')) % 100 < 6 THEN N'Cancelled'
                WHEN ABS(CHECKSUM(os.OrderId, 'week')) % 100 < 21 THEN N'Processing'
                WHEN ABS(CHECKSUM(os.OrderId, 'week')) % 100 < 58 THEN N'Shipped'
                ELSE N'Delivered'
            END
        ELSE
            CASE
                WHEN ABS(CHECKSUM(os.OrderId, 'old')) % 100 < 5 THEN N'Cancelled'
                WHEN ABS(CHECKSUM(os.OrderId, 'old')) % 100 < 11 THEN N'Returned'
                WHEN ABS(CHECKSUM(os.OrderId, 'old')) % 100 < 13 THEN N'Refunded'
                ELSE N'Delivered'
            END
    END AS OrderStatus,
    CASE
        WHEN DATEDIFF(DAY, os.OrderDate, @Today) <= 1 AND ABS(CHECKSUM(os.OrderId, 'pay')) % 100 < 14 THEN N'Pending'
        WHEN ABS(CHECKSUM(os.OrderId, 'pay')) % 100 < 4 THEN N'Failed'
        WHEN ABS(CHECKSUM(os.OrderId, 'pay')) % 100 < 8 THEN N'Voided'
        WHEN ABS(CHECKSUM(os.OrderId, 'pay')) % 100 < 14 THEN N'Authorized'
        ELSE N'Paid'
    END AS PaymentStatus,
    os.PaymentMethod,
    os.SalesChannel,
    os.DeviceType,
    os.OrderCountry,
    os.OrderCity,
    os.OrderDistrict,
    os.Currency,
    0, 0, 0, 0, 0,
    os.ItemCount,
    0,
    os.OrderDate
FROM #OrderSeed os
ORDER BY os.OrderId;

SET IDENTITY_INSERT dbo.Orders OFF;

PRINT 'Inserting OrderItems...';

INSERT INTO dbo.OrderItems
(
    OrderId,
    ProductId,
    Quantity,
    UnitPrice,
    DiscountAmount,
    LineTotal,
    IsReturned,
    CreatedDate
)
SELECT
    os.OrderId,
    p.ProductId,
    calc.Quantity,
    calc.UnitPrice,
    calc.DiscountAmount,
    calc.LineTotal,
    calc.IsReturned,
    os.OrderDate
FROM #OrderSeed os
INNER JOIN (VALUES (1),(2),(3),(4),(5),(6),(7),(8)) seq(ItemSeq)
    ON seq.ItemSeq <= os.ItemCount
INNER JOIN #ProductPool pp
    ON pp.PoolRowId = ((ABS(CHECKSUM(os.OrderId, seq.ItemSeq, 'prod')) % @ProductPoolSize) + 1)
INNER JOIN dbo.Products p
    ON p.ProductId = pp.ProductId
INNER JOIN dbo.ProductCategories pc
    ON pc.CategoryId = p.CategoryId
CROSS APPLY
(
    SELECT
        BaseTRY =
            CASE p.Currency
                WHEN 'TRY' THEN p.UnitPrice
                WHEN 'EUR' THEN p.UnitPrice * @RateTRY_EUR
                WHEN 'GBP' THEN p.UnitPrice * @RateTRY_GBP
            END
) fx
CROSS APPLY
(
    SELECT
        Quantity =
            CASE
                WHEN pc.ParentCategoryId = 6 THEN   -- Grocery
                    CASE
                        WHEN ABS(CHECKSUM(os.OrderId, seq.ItemSeq, 'qty')) % 100 < 28 THEN 1
                        WHEN ABS(CHECKSUM(os.OrderId, seq.ItemSeq, 'qty')) % 100 < 57 THEN 2
                        WHEN ABS(CHECKSUM(os.OrderId, seq.ItemSeq, 'qty')) % 100 < 79 THEN 3
                        WHEN ABS(CHECKSUM(os.OrderId, seq.ItemSeq, 'qty')) % 100 < 92 THEN 4
                        WHEN ABS(CHECKSUM(os.OrderId, seq.ItemSeq, 'qty')) % 100 < 97 THEN 5
                        ELSE 6
                    END
                WHEN pc.ParentCategoryId IN (4,7,8,9,10) THEN
                    CASE
                        WHEN ABS(CHECKSUM(os.OrderId, seq.ItemSeq, 'qty')) % 100 < 55 THEN 1
                        WHEN ABS(CHECKSUM(os.OrderId, seq.ItemSeq, 'qty')) % 100 < 84 THEN 2
                        WHEN ABS(CHECKSUM(os.OrderId, seq.ItemSeq, 'qty')) % 100 < 95 THEN 3
                        ELSE 4
                    END
                ELSE
                    CASE
                        WHEN ABS(CHECKSUM(os.OrderId, seq.ItemSeq, 'qty')) % 100 < 72 THEN 1
                        WHEN ABS(CHECKSUM(os.OrderId, seq.ItemSeq, 'qty')) % 100 < 93 THEN 2
                        ELSE 3
                    END
            END,
        PromoRate =
            CASE
                WHEN MONTH(os.OrderDate) IN (11,12) AND ABS(CHECKSUM(os.OrderId, seq.ItemSeq, 'promo')) % 100 < 42 THEN (5 + (ABS(CHECKSUM(os.OrderId, seq.ItemSeq, 'promo2')) % 26))
                WHEN ABS(CHECKSUM(os.OrderId, seq.ItemSeq, 'promo')) % 100 < 18 THEN (3 + (ABS(CHECKSUM(os.OrderId, seq.ItemSeq, 'promo2')) % 18))
                ELSE 0
            END,
        IsReturnedCandidate =
            CASE
                WHEN DATEDIFF(DAY, os.OrderDate, @Today) > 14
                     AND ABS(CHECKSUM(os.OrderId, seq.ItemSeq, 'ret')) % 10000 < CAST(pp.ReturnRate * 100 AS INT)
                THEN 1
                ELSE 0
            END
) rulex
CROSS APPLY
(
    SELECT
        UnitPrice = ROUND(
            CASE os.Currency
                WHEN 'TRY' THEN fx.BaseTRY
                WHEN 'EUR' THEN fx.BaseTRY / @RateTRY_EUR
                WHEN 'GBP' THEN fx.BaseTRY / @RateTRY_GBP
            END
        , 2),
        Quantity = rulex.Quantity,
        DiscountAmount = ROUND(
            (
                ROUND(
                    CASE os.Currency
                        WHEN 'TRY' THEN fx.BaseTRY
                        WHEN 'EUR' THEN fx.BaseTRY / @RateTRY_EUR
                        WHEN 'GBP' THEN fx.BaseTRY / @RateTRY_GBP
                    END
                , 2) * rulex.Quantity
            ) * (rulex.PromoRate / 100.0)
        , 2),
        IsReturned = CONVERT(BIT, rulex.IsReturnedCandidate)
) calc1
CROSS APPLY
(
    SELECT
        Quantity = calc1.Quantity,
        UnitPrice = calc1.UnitPrice,
        DiscountAmount = calc1.DiscountAmount,
        LineTotal = ROUND((calc1.UnitPrice * calc1.Quantity) - calc1.DiscountAmount, 2),
        IsReturned = calc1.IsReturned
) calc;

PRINT 'Aggregating order totals...';

SELECT
    oi.OrderId,
    SubTotal = ROUND(SUM(oi.UnitPrice * oi.Quantity), 2),
    DiscountAmount = ROUND(SUM(oi.DiscountAmount), 2),
    NetAmount = ROUND(SUM(oi.LineTotal), 2),
    ReturnedLines = SUM(CASE WHEN oi.IsReturned = 1 THEN 1 ELSE 0 END)
INTO #OrderAgg
FROM dbo.OrderItems oi
GROUP BY oi.OrderId;

CREATE UNIQUE CLUSTERED INDEX IX_OrderAgg_OrderId ON #OrderAgg(OrderId);

UPDATE o
SET
    o.SubTotal = a.SubTotal,
    o.DiscountAmount = a.DiscountAmount,
    o.ShippingFee =
        CASE
            WHEN o.Currency = 'TRY' AND a.NetAmount >= 1200 THEN 0
            WHEN o.Currency = 'EUR' AND a.NetAmount >= 75 THEN 0
            WHEN o.Currency = 'GBP' AND a.NetAmount >= 65 THEN 0
            WHEN o.Currency = 'TRY' THEN ROUND(49 + ((ABS(CHECKSUM(o.OrderId, 'ship')) % 10) * 3.5), 2)
            WHEN o.Currency = 'EUR' THEN ROUND(4.90 + ((ABS(CHECKSUM(o.OrderId, 'ship')) % 8) * 0.70), 2)
            ELSE ROUND(4.50 + ((ABS(CHECKSUM(o.OrderId, 'ship')) % 8) * 0.75), 2)
        END,
    o.TaxAmount =
        ROUND(
            (
                a.NetAmount +
                CASE
                    WHEN o.Currency = 'TRY' AND a.NetAmount >= 1200 THEN 0
                    WHEN o.Currency = 'EUR' AND a.NetAmount >= 75 THEN 0
                    WHEN o.Currency = 'GBP' AND a.NetAmount >= 65 THEN 0
                    WHEN o.Currency = 'TRY' THEN ROUND(49 + ((ABS(CHECKSUM(o.OrderId, 'ship')) % 10) * 3.5), 2)
                    WHEN o.Currency = 'EUR' THEN ROUND(4.90 + ((ABS(CHECKSUM(o.OrderId, 'ship')) % 8) * 0.70), 2)
                    ELSE ROUND(4.50 + ((ABS(CHECKSUM(o.OrderId, 'ship')) % 8) * 0.75), 2)
                END
            ) *
            CASE
                WHEN o.OrderCountry = N'Türkiye' THEN 0.20
                WHEN o.OrderCountry = N'United Kingdom' THEN 0.20
                ELSE 0.21
            END
        , 2),
    o.TotalAmount =
        ROUND(
            a.NetAmount
            +
            CASE
                WHEN o.Currency = 'TRY' AND a.NetAmount >= 1200 THEN 0
                WHEN o.Currency = 'EUR' AND a.NetAmount >= 75 THEN 0
                WHEN o.Currency = 'GBP' AND a.NetAmount >= 65 THEN 0
                WHEN o.Currency = 'TRY' THEN ROUND(49 + ((ABS(CHECKSUM(o.OrderId, 'ship')) % 10) * 3.5), 2)
                WHEN o.Currency = 'EUR' THEN ROUND(4.90 + ((ABS(CHECKSUM(o.OrderId, 'ship')) % 8) * 0.70), 2)
                ELSE ROUND(4.50 + ((ABS(CHECKSUM(o.OrderId, 'ship')) % 8) * 0.75), 2)
            END
            +
            ROUND(
                (
                    a.NetAmount +
                    CASE
                        WHEN o.Currency = 'TRY' AND a.NetAmount >= 1200 THEN 0
                        WHEN o.Currency = 'EUR' AND a.NetAmount >= 75 THEN 0
                        WHEN o.Currency = 'GBP' AND a.NetAmount >= 65 THEN 0
                        WHEN o.Currency = 'TRY' THEN ROUND(49 + ((ABS(CHECKSUM(o.OrderId, 'ship')) % 10) * 3.5), 2)
                        WHEN o.Currency = 'EUR' THEN ROUND(4.90 + ((ABS(CHECKSUM(o.OrderId, 'ship')) % 8) * 0.70), 2)
                        ELSE ROUND(4.50 + ((ABS(CHECKSUM(o.OrderId, 'ship')) % 8) * 0.75), 2)
                    END
                ) *
                CASE
                    WHEN o.OrderCountry = N'Türkiye' THEN 0.20
                    WHEN o.OrderCountry = N'United Kingdom' THEN 0.20
                    ELSE 0.21
                END
            , 2)
        , 2),
    o.IsReturned = CASE WHEN a.ReturnedLines > 0 THEN 1 ELSE 0 END,
    o.OrderStatus =
        CASE
            WHEN o.OrderStatus IN (N'Cancelled', N'Pending', N'Confirmed', N'Processing', N'Shipped') THEN o.OrderStatus
            WHEN a.ReturnedLines > 0 AND ABS(CHECKSUM(o.OrderId, 'refund-state')) % 100 < 35 THEN N'Refunded'
            WHEN a.ReturnedLines > 0 THEN N'Returned'
            ELSE N'Delivered'
        END,
    o.PaymentStatus =
        CASE
            WHEN o.OrderStatus = N'Cancelled' THEN N'Voided'
            WHEN a.ReturnedLines > 0 AND ABS(CHECKSUM(o.OrderId, 'refund-pay')) % 100 < 35 THEN N'Refunded'
            WHEN a.ReturnedLines > 0 THEN N'Partially Refunded'
            WHEN o.PaymentStatus IN (N'Pending', N'Authorized', N'Failed', N'Voided') THEN o.PaymentStatus
            ELSE N'Paid'
        END
FROM dbo.Orders o
INNER JOIN #OrderAgg a
    ON a.OrderId = o.OrderId;

PRINT 'Validation...';

SELECT
    COUNT(*) AS OrderCount,
    SUM(ItemCount) AS DeclaredItemCount,
    MIN(OrderDate) AS MinOrderDate,
    MAX(OrderDate) AS MaxOrderDate,
    SUM(CASE WHEN IsReturned = 1 THEN 1 ELSE 0 END) AS ReturnedOrderCount
FROM dbo.Orders;

SELECT
    COUNT(*) AS OrderItemCount,
    SUM(Quantity) AS TotalUnits,
    SUM(LineTotal) AS NetLineRevenue
FROM dbo.OrderItems;

SELECT TOP (20)
    o.OrderCountry,
    COUNT(*) AS Orders,
    CAST(AVG(o.TotalAmount) AS DECIMAL(18,2)) AS AvgOrderValue
FROM dbo.Orders o
GROUP BY o.OrderCountry
ORDER BY Orders DESC, AvgOrderValue DESC;

SELECT TOP (20)
    pc.CategoryName,
    COUNT(*) AS SoldLines,
    CAST(SUM(oi.LineTotal) AS DECIMAL(18,2)) AS Revenue
FROM dbo.OrderItems oi
INNER JOIN dbo.Products p ON p.ProductId = oi.ProductId
INNER JOIN dbo.ProductCategories pc ON pc.CategoryId = p.CategoryId
GROUP BY pc.CategoryName
ORDER BY Revenue DESC, SoldLines DESC;
GO
