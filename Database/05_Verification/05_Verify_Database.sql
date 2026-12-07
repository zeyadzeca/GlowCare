/* Read-only verification queries for the GlowCare demo seed. */
IF DB_NAME() <> N'CareGlow'
    THROW 51000, 'Safety stop: run only in CareGlow.', 1;

SELECT N'Users' AS Entity, COUNT_BIG(*) AS Total FROM dbo.AspNetUsers
UNION ALL SELECT N'Roles', COUNT_BIG(*) FROM dbo.AspNetRoles
UNION ALL SELECT N'SellerProfiles', COUNT_BIG(*) FROM dbo.SellerProfiles
UNION ALL SELECT N'Products', COUNT_BIG(*) FROM dbo.Products
UNION ALL SELECT N'Brands', COUNT_BIG(*) FROM dbo.Brands
UNION ALL SELECT N'Categories', COUNT_BIG(*) FROM dbo.Categories
UNION ALL SELECT N'Ingredients', COUNT_BIG(*) FROM dbo.Ingredients
UNION ALL SELECT N'ProductImages', COUNT_BIG(*) FROM dbo.ProductImages
UNION ALL SELECT N'Orders', COUNT_BIG(*) FROM dbo.Orders
UNION ALL SELECT N'Payments', COUNT_BIG(*) FROM dbo.Payments;

-- Seller product distribution (expected: all 10 accounts, balanced counts).
SELECT u.UserName, u.Email, sp.StoreName, sp.ApprovalStatus,
       COUNT(p.Id) AS ProductCount
FROM dbo.AspNetUsers u
JOIN dbo.AspNetUserRoles ur ON ur.UserId = u.Id
JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId AND r.NormalizedName = N'SELLER'
JOIN dbo.SellerProfiles sp ON sp.UserId = u.Id
LEFT JOIN dbo.Products p ON p.SellerId = u.Id
WHERE u.Email IN (
    N'glowessentials@glowcare.local', N'pureskin@glowcare.local',
    N'dermahouse@glowcare.local', N'skinparadise@glowcare.local',
    N'beautybloom@glowcare.local', N'skincarehub@glowcare.local',
    N'radianttouch@glowcare.local', N'purederma@glowcare.local',
    N'velvetskin@glowcare.local', N'skinsecrets@glowcare.local'
)
GROUP BY u.UserName, u.Email, sp.StoreName, sp.ApprovalStatus
ORDER BY u.Email;

-- Admin account and role verification.
SELECT u.UserName, u.Email, r.Name AS RoleName
FROM dbo.AspNetUsers u
JOIN dbo.AspNetUserRoles ur ON ur.UserId = u.Id
JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId
WHERE u.Email IN (
    N'admin01@glowcare.local', N'admin02@glowcare.local',
    N'admin03@glowcare.local', N'admin04@glowcare.local',
    N'admin05@glowcare.local'
)
ORDER BY u.Email;

-- Detect product duplicates after whitespace/case normalization and same brand.
;WITH Normalized AS
(
    SELECT p.Id, p.Name, b.Name AS BrandName,
           UPPER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(p.Name)), N'  ', N' '), N'  ', N' '), N'  ', N' '), CHAR(9), N' '), N'  ', N' ')) AS NormalizedName,
           UPPER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(b.Name)), N'  ', N' '), N'  ', N' '), N'  ', N' '), CHAR(9), N' '), N'  ', N' ')) AS NormalizedBrand
    FROM dbo.Products p JOIN dbo.Brands b ON b.Id = p.BrandId
)
SELECT NormalizedBrand, NormalizedName, COUNT(*) AS DuplicateCount,
       STRING_AGG(CONVERT(nvarchar(20), Id), N', ') AS ProductIds
FROM Normalized
GROUP BY NormalizedBrand, NormalizedName
HAVING COUNT(*) > 1;
