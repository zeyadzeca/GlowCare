/*
  Reassign all catalog products evenly across the 10 demo sellers.
  Run after DemoAccountSeeder and product import, and only after reset when
  there are no historical orders to preserve.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF DB_NAME() <> N'CareGlow'
    THROW 51000, 'Safety stop: run only in CareGlow.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @SellerRoleId nvarchar(450) =
        (SELECT TOP (1) Id FROM dbo.AspNetRoles WHERE NormalizedName = N'SELLER');
    IF @SellerRoleId IS NULL
        THROW 51001, 'Seller role missing. Run DemoAccountSeeder first.', 1;

    IF (SELECT COUNT(*)
        FROM dbo.AspNetUsers u
        JOIN dbo.AspNetUserRoles ur ON ur.UserId = u.Id AND ur.RoleId = @SellerRoleId
        JOIN dbo.SellerProfiles sp ON sp.UserId = u.Id
        WHERE u.Email IN (
            N'glowessentials@glowcare.local', N'pureskin@glowcare.local',
            N'dermahouse@glowcare.local', N'skinparadise@glowcare.local',
            N'beautybloom@glowcare.local', N'skincarehub@glowcare.local',
            N'radianttouch@glowcare.local', N'purederma@glowcare.local',
            N'velvetskin@glowcare.local', N'skinsecrets@glowcare.local'
        )) <> 10
        THROW 51002, 'Expected 10 demo seller accounts with profiles.', 1;

    ;WITH SellerList AS
    (
        SELECT u.Id AS SellerId,
               ROW_NUMBER() OVER (ORDER BY u.Email) AS SellerNo
        FROM dbo.AspNetUsers u
        JOIN dbo.AspNetUserRoles ur ON ur.UserId = u.Id AND ur.RoleId = @SellerRoleId
        WHERE u.Email IN (
            N'glowessentials@glowcare.local', N'pureskin@glowcare.local',
            N'dermahouse@glowcare.local', N'skinparadise@glowcare.local',
            N'beautybloom@glowcare.local', N'skincarehub@glowcare.local',
            N'radianttouch@glowcare.local', N'purederma@glowcare.local',
            N'velvetskin@glowcare.local', N'skinsecrets@glowcare.local'
        )
    ),
    ProductList AS
    (
        SELECT p.Id AS ProductId,
               ((ROW_NUMBER() OVER (ORDER BY p.Id) - 1) % 10) + 1 AS SellerNo
        FROM dbo.Products p
    )
    UPDATE p
       SET SellerId = s.SellerId
    FROM dbo.Products p
    JOIN ProductList pl ON pl.ProductId = p.Id
    JOIN SellerList s ON s.SellerNo = pl.SellerNo;

    COMMIT TRANSACTION;

    SELECT u.Email, sp.StoreName, COUNT(p.Id) AS ProductCount
    FROM dbo.AspNetUsers u
    JOIN dbo.AspNetUserRoles ur ON ur.UserId = u.Id AND ur.RoleId = @SellerRoleId
    JOIN dbo.SellerProfiles sp ON sp.UserId = u.Id
    LEFT JOIN dbo.Products p ON p.SellerId = u.Id
    WHERE u.Email LIKE N'%@glowcare.local' AND u.Email IN (
        N'glowessentials@glowcare.local', N'pureskin@glowcare.local',
        N'dermahouse@glowcare.local', N'skinparadise@glowcare.local',
        N'beautybloom@glowcare.local', N'skincarehub@glowcare.local',
        N'radianttouch@glowcare.local', N'purederma@glowcare.local',
        N'velvetskin@glowcare.local', N'skinsecrets@glowcare.local'
    )
    GROUP BY u.Email, sp.StoreName
    ORDER BY u.Email;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
