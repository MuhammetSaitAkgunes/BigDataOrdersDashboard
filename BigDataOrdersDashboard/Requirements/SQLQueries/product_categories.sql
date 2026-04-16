IF OBJECT_ID('dbo.ProductCategories', 'U') IS NOT NULL
    DROP TABLE dbo.ProductCategories;
GO

CREATE TABLE dbo.ProductCategories
(
    CategoryId INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    ParentCategoryId INT NULL,
    CategoryLevel TINYINT NOT NULL,
    CategoryCode NVARCHAR(50) NOT NULL,
    CategoryName NVARCHAR(150) NOT NULL,
    DisplayOrder INT NOT NULL,
    IsActive BIT NOT NULL CONSTRAINT DF_ProductCategories_IsActive DEFAULT (1),
    CreatedDate DATETIME2(0) NOT NULL CONSTRAINT DF_ProductCategories_CreatedDate DEFAULT (SYSDATETIME()),
    CONSTRAINT FK_ProductCategories_Parent FOREIGN KEY (ParentCategoryId) REFERENCES dbo.ProductCategories(CategoryId),
    CONSTRAINT CK_ProductCategories_Level CHECK (CategoryLevel IN (1,2)),
    CONSTRAINT UQ_ProductCategories_Code UNIQUE (CategoryCode)
);
GO

CREATE INDEX IX_ProductCategories_ParentCategoryId ON dbo.ProductCategories(ParentCategoryId);
CREATE INDEX IX_ProductCategories_Level_DisplayOrder ON dbo.ProductCategories(CategoryLevel, DisplayOrder);
GO

SET IDENTITY_INSERT dbo.ProductCategories ON;

INSERT INTO dbo.ProductCategories
(
    CategoryId,
    ParentCategoryId,
    CategoryLevel,
    CategoryCode,
    CategoryName,
    DisplayOrder,
    IsActive,
    CreatedDate
)
VALUES
-- Level 1: Main Categories
(1,  NULL, 1, 'ELEC',  'Electronics',                1, 1, '2026-04-08 12:00:00'),
(2,  NULL, 1, 'HOME',  'Home & Kitchen',             2, 1, '2026-04-08 12:00:00'),
(3,  NULL, 1, 'FASH',  'Fashion',                    3, 1, '2026-04-08 12:00:00'),
(4,  NULL, 1, 'BEAU',  'Beauty & Personal Care',     4, 1, '2026-04-08 12:00:00'),
(5,  NULL, 1, 'SPORT', 'Sports & Outdoor',           5, 1, '2026-04-08 12:00:00'),
(6,  NULL, 1, 'GROC',  'Grocery',                    6, 1, '2026-04-08 12:00:00'),
(7,  NULL, 1, 'OFFC',  'Office & Stationery',        7, 1, '2026-04-08 12:00:00'),
(8,  NULL, 1, 'BABY',  'Baby & Kids',                8, 1, '2026-04-08 12:00:00'),
(9,  NULL, 1, 'PET',   'Pet Supplies',               9, 1, '2026-04-08 12:00:00'),
(10, NULL, 1, 'AUTO',  'Automotive Accessories',    10, 1, '2026-04-08 12:00:00');

INSERT INTO dbo.ProductCategories
(
    CategoryId,
    ParentCategoryId,
    CategoryLevel,
    CategoryCode,
    CategoryName,
    DisplayOrder,
    IsActive,
    CreatedDate
)
VALUES
-- Electronics
(11,  1, 2, 'ELEC-SMRT', 'Smartphones',                    101, 1, '2026-04-08 12:00:00'),
(12,  1, 2, 'ELEC-LAPT', 'Laptops',                        102, 1, '2026-04-08 12:00:00'),
(13,  1, 2, 'ELEC-TABL', 'Tablets',                        103, 1, '2026-04-08 12:00:00'),
(14,  1, 2, 'ELEC-MONI', 'Monitors',                       104, 1, '2026-04-08 12:00:00'),
(15,  1, 2, 'ELEC-AUDI', 'Audio Equipment',                105, 1, '2026-04-08 12:00:00'),
(16,  1, 2, 'ELEC-WEAR', 'Wearable Technology',            106, 1, '2026-04-08 12:00:00'),
(17,  1, 2, 'ELEC-ACCS', 'Computer Accessories',           107, 1, '2026-04-08 12:00:00'),
(18,  1, 2, 'ELEC-GAME', 'Gaming',                         108, 1, '2026-04-08 12:00:00'),
(19,  1, 2, 'ELEC-SMAR', 'Smart Home',                     109, 1, '2026-04-08 12:00:00'),
(20,  1, 2, 'ELEC-CAME', 'Cameras & Imaging',              110, 1, '2026-04-08 12:00:00'),

-- Home & Kitchen
(21,  2, 2, 'HOME-SMAL', 'Small Appliances',               201, 1, '2026-04-08 12:00:00'),
(22,  2, 2, 'HOME-COOK', 'Cookware',                       202, 1, '2026-04-08 12:00:00'),
(23,  2, 2, 'HOME-TABL', 'Tableware',                      203, 1, '2026-04-08 12:00:00'),
(24,  2, 2, 'HOME-STOR', 'Storage & Organization',         204, 1, '2026-04-08 12:00:00'),
(25,  2, 2, 'HOME-TEXT', 'Home Textiles',                  205, 1, '2026-04-08 12:00:00'),
(26,  2, 2, 'HOME-DECO', 'Home Decor',                     206, 1, '2026-04-08 12:00:00'),
(27,  2, 2, 'HOME-CLEA', 'Cleaning Supplies',              207, 1, '2026-04-08 12:00:00'),
(28,  2, 2, 'HOME-LIGH', 'Lighting',                       208, 1, '2026-04-08 12:00:00'),
(29,  2, 2, 'HOME-FURN', 'Furniture Accessories',          209, 1, '2026-04-08 12:00:00'),
(30,  2, 2, 'HOME-BATH', 'Bathroom Essentials',            210, 1, '2026-04-08 12:00:00'),

-- Fashion
(31,  3, 2, 'FASH-WOMN', 'Women Clothing',                 301, 1, '2026-04-08 12:00:00'),
(32,  3, 2, 'FASH-MENN', 'Men Clothing',                   302, 1, '2026-04-08 12:00:00'),
(33,  3, 2, 'FASH-SHOE', 'Shoes',                          303, 1, '2026-04-08 12:00:00'),
(34,  3, 2, 'FASH-BAGS', 'Bags & Luggage',                 304, 1, '2026-04-08 12:00:00'),
(35,  3, 2, 'FASH-ACCS', 'Fashion Accessories',            305, 1, '2026-04-08 12:00:00'),
(36,  3, 2, 'FASH-JEWL', 'Jewelry',                        306, 1, '2026-04-08 12:00:00'),
(37,  3, 2, 'FASH-ACTV', 'Activewear',                     307, 1, '2026-04-08 12:00:00'),
(38,  3, 2, 'FASH-INNR', 'Underwear & Sleepwear',          308, 1, '2026-04-08 12:00:00'),
(39,  3, 2, 'FASH-SEAS', 'Seasonal Outerwear',             309, 1, '2026-04-08 12:00:00'),
(40,  3, 2, 'FASH-KIDS', 'Kids Fashion',                   310, 1, '2026-04-08 12:00:00'),

-- Beauty & Personal Care
(41,  4, 2, 'BEAU-SKIN', 'Skin Care',                      401, 1, '2026-04-08 12:00:00'),
(42,  4, 2, 'BEAU-HAIR', 'Hair Care',                      402, 1, '2026-04-08 12:00:00'),
(43,  4, 2, 'BEAU-MAKE', 'Make Up',                        403, 1, '2026-04-08 12:00:00'),
(44,  4, 2, 'BEAU-FRAG', 'Fragrance',                      404, 1, '2026-04-08 12:00:00'),
(45,  4, 2, 'BEAU-MENS', 'Men Grooming',                   405, 1, '2026-04-08 12:00:00'),
(46,  4, 2, 'BEAU-ORAL', 'Oral Care',                      406, 1, '2026-04-08 12:00:00'),
(47,  4, 2, 'BEAU-BATH', 'Bath & Body',                    407, 1, '2026-04-08 12:00:00'),
(48,  4, 2, 'BEAU-TOOLS','Beauty Tools',                   408, 1, '2026-04-08 12:00:00'),
(49,  4, 2, 'BEAU-SUNN', 'Sun Care',                       409, 1, '2026-04-08 12:00:00'),
(50,  4, 2, 'BEAU-WELL', 'Wellness Products',              410, 1, '2026-04-08 12:00:00'),

-- Sports & Outdoor
(51,  5, 2, 'SPORT-FITN', 'Fitness Equipment',             501, 1, '2026-04-08 12:00:00'),
(52,  5, 2, 'SPORT-RUNN', 'Running',                       502, 1, '2026-04-08 12:00:00'),
(53,  5, 2, 'SPORT-CYCL', 'Cycling',                       503, 1, '2026-04-08 12:00:00'),
(54,  5, 2, 'SPORT-CAMP', 'Camping & Hiking',              504, 1, '2026-04-08 12:00:00'),
(55,  5, 2, 'SPORT-TEAM', 'Team Sports',                   505, 1, '2026-04-08 12:00:00'),
(56,  5, 2, 'SPORT-SWIM', 'Swimming',                      506, 1, '2026-04-08 12:00:00'),
(57,  5, 2, 'SPORT-YOGA', 'Yoga & Pilates',                507, 1, '2026-04-08 12:00:00'),
(58,  5, 2, 'SPORT-WINT', 'Winter Sports',                 508, 1, '2026-04-08 12:00:00'),
(59,  5, 2, 'SPORT-TRVL', 'Travel Gear',                   509, 1, '2026-04-08 12:00:00'),
(60,  5, 2, 'SPORT-OUTD', 'Outdoor Accessories',           510, 1, '2026-04-08 12:00:00'),

-- Grocery
(61,  6, 2, 'GROC-BEVER', 'Beverages',                     601, 1, '2026-04-08 12:00:00'),
(62,  6, 2, 'GROC-SNAC', 'Snacks',                         602, 1, '2026-04-08 12:00:00'),
(63,  6, 2, 'GROC-BASIC', 'Staple Foods',                  603, 1, '2026-04-08 12:00:00'),
(64,  6, 2, 'GROC-BREA', 'Breakfast Foods',                604, 1, '2026-04-08 12:00:00'),
(65,  6, 2, 'GROC-CANN', 'Canned & Jarred Foods',          605, 1, '2026-04-08 12:00:00'),
(66,  6, 2, 'GROC-COND', 'Condiments & Sauces',            606, 1, '2026-04-08 12:00:00'),
(67,  6, 2, 'GROC-SWEE', 'Sweets & Chocolate',             607, 1, '2026-04-08 12:00:00'),
(68,  6, 2, 'GROC-HEAL', 'Healthy & Organic Foods',        608, 1, '2026-04-08 12:00:00'),
(69,  6, 2, 'GROC-HOUS', 'Household Consumables',          609, 1, '2026-04-08 12:00:00'),
(70,  6, 2, 'GROC-PETS', 'Pet Food',                       610, 1, '2026-04-08 12:00:00'),

-- Office & Stationery
(71,  7, 2, 'OFFC-WRIT', 'Writing Instruments',            701, 1, '2026-04-08 12:00:00'),
(72,  7, 2, 'OFFC-PAPR', 'Paper Products',                 702, 1, '2026-04-08 12:00:00'),
(73,  7, 2, 'OFFC-DESK', 'Desk Accessories',               703, 1, '2026-04-08 12:00:00'),
(74,  7, 2, 'OFFC-ORGN', 'Office Organization',            704, 1, '2026-04-08 12:00:00'),
(75,  7, 2, 'OFFC-PRNT', 'Printer Supplies',               705, 1, '2026-04-08 12:00:00'),
(76,  7, 2, 'OFFC-SCHL', 'School Supplies',                706, 1, '2026-04-08 12:00:00'),
(77,  7, 2, 'OFFC-TECH', 'Office Technology',              707, 1, '2026-04-08 12:00:00'),
(78,  7, 2, 'OFFC-ARCH', 'Archiving & Filing',             708, 1, '2026-04-08 12:00:00'),
(79,  7, 2, 'OFFC-MEET', 'Meeting Room Supplies',          709, 1, '2026-04-08 12:00:00'),
(80,  7, 2, 'OFFC-ERGO', 'Ergonomic Accessories',          710, 1, '2026-04-08 12:00:00'),

-- Baby & Kids
(81,  8, 2, 'BABY-DIAP', 'Diapering',                      801, 1, '2026-04-08 12:00:00'),
(82,  8, 2, 'BABY-FEED', 'Feeding',                        802, 1, '2026-04-08 12:00:00'),
(83,  8, 2, 'BABY-TOYS', 'Baby Toys',                      803, 1, '2026-04-08 12:00:00'),
(84,  8, 2, 'BABY-CLOT', 'Baby Clothing',                  804, 1, '2026-04-08 12:00:00'),
(85,  8, 2, 'BABY-NURS', 'Nursery',                        805, 1, '2026-04-08 12:00:00'),
(86,  8, 2, 'BABY-STRO', 'Strollers & Travel',             806, 1, '2026-04-08 12:00:00'),
(87,  8, 2, 'BABY-HYGI', 'Baby Hygiene',                   807, 1, '2026-04-08 12:00:00'),
(88,  8, 2, 'BABY-SAFE', 'Safety Products',                808, 1, '2026-04-08 12:00:00'),
(89,  8, 2, 'BABY-KIDS', 'Kids Toys',                      809, 1, '2026-04-08 12:00:00'),
(90,  8, 2, 'BABY-SCHL', 'Kids School Essentials',         810, 1, '2026-04-08 12:00:00'),

-- Pet Supplies
(91,  9, 2, 'PET-DOGS',  'Dog Supplies',                   901, 1, '2026-04-08 12:00:00'),
(92,  9, 2, 'PET-CATS',  'Cat Supplies',                   902, 1, '2026-04-08 12:00:00'),
(93,  9, 2, 'PET-BIRDS', 'Bird Supplies',                  903, 1, '2026-04-08 12:00:00'),
(94,  9, 2, 'PET-FISH',  'Aquarium & Fish',                904, 1, '2026-04-08 12:00:00'),
(95,  9, 2, 'PET-SMAL',  'Small Pet Supplies',             905, 1, '2026-04-08 12:00:00'),
(96,  9, 2, 'PET-FOOD',  'Pet Nutrition',                  906, 1, '2026-04-08 12:00:00'),
(97,  9, 2, 'PET-HYGI',  'Pet Hygiene',                    907, 1, '2026-04-08 12:00:00'),
(98,  9, 2, 'PET-BEDD',  'Beds & Carriers',                908, 1, '2026-04-08 12:00:00'),
(99,  9, 2, 'PET-TOYS',  'Pet Toys',                       909, 1, '2026-04-08 12:00:00'),
(100, 9, 2, 'PET-HEAL',  'Pet Health',                     910, 1, '2026-04-08 12:00:00'),

-- Automotive Accessories
(101, 10, 2, 'AUTO-INT', 'Interior Accessories',          1001, 1, '2026-04-08 12:00:00'),
(102, 10, 2, 'AUTO-EXT', 'Exterior Accessories',          1002, 1, '2026-04-08 12:00:00'),
(103, 10, 2, 'AUTO-MAINT','Maintenance Products',         1003, 1, '2026-04-08 12:00:00'),
(104, 10, 2, 'AUTO-ELEC', 'Electronics & Chargers',       1004, 1, '2026-04-08 12:00:00'),
(105, 10, 2, 'AUTO-SAFE', 'Safety & Emergency',           1005, 1, '2026-04-08 12:00:00'),
(106, 10, 2, 'AUTO-CARE', 'Car Care',                     1006, 1, '2026-04-08 12:00:00'),
(107, 10, 2, 'AUTO-TOOLS','Tools & Garage',               1007, 1, '2026-04-08 12:00:00'),
(108, 10, 2, 'AUTO-TYRE', 'Tyre & Wheel Accessories',     1008, 1, '2026-04-08 12:00:00'),
(109, 10, 2, 'AUTO-MOTO', 'Motorcycle Accessories',       1009, 1, '2026-04-08 12:00:00'),
(110, 10, 2, 'AUTO-TRVL', 'Road Trip Essentials',         1010, 1, '2026-04-08 12:00:00');

SET IDENTITY_INSERT dbo.ProductCategories OFF;
GO

-- Quick validation queries
SELECT 
    CategoryLevel,
    COUNT(*) AS CategoryCount
FROM dbo.ProductCategories
GROUP BY CategoryLevel
ORDER BY CategoryLevel;
GO

SELECT 
    p.CategoryName AS MainCategory,
    c.CategoryName AS SubCategory,
    c.CategoryCode
FROM dbo.ProductCategories c
INNER JOIN dbo.ProductCategories p ON c.ParentCategoryId = p.CategoryId
WHERE c.CategoryLevel = 2
ORDER BY p.DisplayOrder, c.DisplayOrder;
GO
