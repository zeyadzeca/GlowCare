using GlowCare.API.Models.Catalog;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace GlowCare.API.Data;

/// <summary>
/// Seeds shared lookup data only. Demo accounts are created by DemoAccountSeeder.
/// Safe to run on every Development startup.
/// </summary>
public static class SeedData
{
    public static readonly string[] Roles = { "Admin", "Seller", "Customer" };

    public static async Task InitializeAsync(IServiceProvider services)
    {
        using var scope = services.CreateScope();

        var roleManager = scope.ServiceProvider.GetRequiredService<RoleManager<IdentityRole>>();
        var dbContext = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        var logger = scope.ServiceProvider.GetRequiredService<ILoggerFactory>().CreateLogger("SeedData");

        foreach (var roleName in Roles)
        {
            if (await roleManager.RoleExistsAsync(roleName))
                continue;

            var result = await roleManager.CreateAsync(new IdentityRole(roleName));
            if (!result.Succeeded)
            {
                throw new InvalidOperationException(
                    $"Could not create role '{roleName}': {string.Join("; ", result.Errors.Select(e => e.Description))}");
            }

            logger.LogInformation("Created role: {Role}", roleName);
        }

        var standardSkinTypes = new[] { "Oily", "Dry", "Combination", "Sensitive", "Normal" };
        var existingSkinTypes = await dbContext.SkinTypes
            .Select(s => s.Name)
            .ToListAsync();

        var missingSkinTypes = standardSkinTypes
            .Where(name => !existingSkinTypes.Contains(name, StringComparer.OrdinalIgnoreCase))
            .Select(name => new SkinType { Name = name })
            .ToList();

        if (missingSkinTypes.Count > 0)
        {
            dbContext.SkinTypes.AddRange(missingSkinTypes);
            await dbContext.SaveChangesAsync();
            logger.LogInformation("Created {Count} standard skin types.", missingSkinTypes.Count);
        }
    }
}
