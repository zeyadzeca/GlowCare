# GlowCare — Skincare E-Commerce Marketplace

GlowCare is a full-stack skincare marketplace built with **ASP.NET Core 8 Web API**, **React + TypeScript**, and **SQL Server**. The project supports customer shopping workflows, seller operations, and administrator management through role-based access.

## Contents

- [Overview](#overview)
- [Main Features](#main-features)
- [Technology Stack](#technology-stack)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Getting Started](#getting-started)
- [Configuration](#configuration)
- [Database](#database)
- [API Documentation](#api-documentation)
- [Project Structure](#project-structure)
- [Security Notes](#security-notes)
- [Known Setup Considerations](#known-setup-considerations)

## Overview

GlowCare provides a single platform for:
- **Customers** to browse skincare products, manage a cart and wishlist, place orders, and submit reviews.
- **Sellers** to manage their product listings and handle order fulfillment.
- **Administrators** to manage users, sellers, catalog data, orders, promotions, banners, payments, and reviews.

## Main Features

### Customer
- Account registration and login.
- JWT-authenticated access to protected features.
- Product catalog and product details.
- Shopping cart and wishlist.
- Checkout and order history/details.
- User profile, addresses, and phone number management.
- Product reviews.
- Promo-code validation.

### Seller
- Seller dashboard and statistics.
- Product management.
- Seller order listing and fulfillment status updates.
- Seller access protected by role authorization.

### Administrator
- Admin dashboard.
- User and seller management.
- Category, brand, skin-type, and product management.
- Order and payment management.
- Promo-code and banner management.
- Review management.

### Commerce and payments
- Cart and order processing.
- Order status history.
- Configurable store currency, shipping threshold, shipping cost, and tax rate.
- Paymob payment integration points for supported payment methods. Actual payment processing requires valid Paymob merchant credentials and correct callback/redirect configuration.

## Technology Stack

| Area | Technology |
|---|---|
| Frontend | React 18, TypeScript, Vite |
| Routing | React Router |
| HTTP client | Axios |
| UI utilities | Tailwind CSS, Lucide React |
| Backend | ASP.NET Core 8 Web API, C# |
| ORM | Entity Framework Core 8 |
| Database | Microsoft SQL Server |
| Authentication | ASP.NET Core Identity, JWT Bearer |
| API documentation | Swagger / OpenAPI |
| Payment integration | Paymob Accept API |

## Architecture

The solution is split into two applications:

1. **`GlowCare.API`** — REST API, authentication/authorization, business services, DTOs, middleware, and database access.
2. **`glowcare-frontend`** — React single-page application that calls the backend through a centralized Axios client.

Backend request flow:

`React UI → API Controller → Service → AppDbContext (EF Core) → SQL Server`

The API uses dependency injection. Services access `AppDbContext` directly as the Unit of Work; the current implementation intentionally does **not** add a separate Repository layer.

## Prerequisites

Install the following before running the project:

- .NET 8 SDK
- Microsoft SQL Server (LocalDB, Express, or another SQL Server instance)
- Node.js and npm
- Git (optional)

## Getting Started

### 1. Clone or extract the repository

```bash
git clone <repository-url>
cd GlowCare-main
```

If you downloaded a ZIP file, extract it and open a terminal in the extracted `GlowCare-main` folder.

### 2. Configure the backend

Open `GlowCare.API/appsettings.json` and update `ConnectionStrings:DefaultConnection` to point to your SQL Server instance and database.

Example:

```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Server=YOUR_SERVER_NAME;Database=GlowCare;Trusted_Connection=True;TrustServerCertificate=True;"
  }
}
```

Use a secure secret store for credentials and signing keys. Do not put secrets in source control.

From the `GlowCare.API` directory, configure the JWT signing key and development admin password with .NET User Secrets:

```bash
dotnet user-secrets init
dotnet user-secrets set "Jwt:SecretKey" "REPLACE_WITH_A_LONG_RANDOM_SECRET_KEY"
dotnet user-secrets set "Admin:Password" "REPLACE_WITH_A_STRONG_ADMIN_PASSWORD"
```

The configured admin email and display name are read from the `Admin` section in `appsettings.json`. The initial admin account is created only when the application runs in Development and the required admin password is configured.

Optional Paymob settings can also be stored as User Secrets:

```bash
dotnet user-secrets set "Paymob:ApiSecretKey" "YOUR_PAYMOB_API_SECRET"
dotnet user-secrets set "Paymob:PublicKey" "YOUR_PAYMOB_PUBLIC_KEY"
dotnet user-secrets set "Paymob:HmacSecret" "YOUR_PAYMOB_HMAC_SECRET"
dotnet user-secrets set "Paymob:CardIntegrationId" "YOUR_CARD_INTEGRATION_ID"
dotnet user-secrets set "Paymob:WalletIntegrationId" "YOUR_WALLET_INTEGRATION_ID"
```

Configure `Paymob:CallbackUrl` and `Paymob:RedirectionUrl` in the appropriate environment configuration when required. Paymob credentials are not included in this repository.

### 3. Apply database migrations

The project includes Entity Framework Core migrations. From the `GlowCare.API` directory, run:

```bash
dotnet restore
dotnet ef database update
```

If the `dotnet ef` command is unavailable, install the EF Core CLI tool:

```bash
dotnet tool install --global dotnet-ef
```

The repository includes a local tool manifest (`dotnet-tools.json`); you may also restore its tools from the repository root:

```bash
dotnet tool restore
```

When running in the Development environment, the application is configured to apply pending migrations and initialize seed data at startup. In non-Development environments, migrations should be applied explicitly as part of deployment.

### 4. Run the backend API

From `GlowCare.API`:

```bash
dotnet run
```

The API exposes Swagger UI at the local address printed by the application, followed by `/swagger` (for example, `https://localhost:<port>/swagger`).

### 5. Run the frontend

Open a second terminal:

```bash
cd glowcare-frontend
npm install
npm run dev
```

Vite prints the local frontend URL in the terminal (commonly `http://localhost:5173`).

The frontend Axios client uses `VITE_API_URL` when it is defined; otherwise it uses `/api`. Check `vite.config.ts` for the development proxy configuration. If your local backend address differs from the configured proxy target, update the proxy configuration or set an appropriate frontend API URL.

### 6. Build the frontend

```bash
npm run build
```

Optional lint command:

```bash
npm run lint
```

## Configuration

Important configuration sections:

| Setting | Purpose |
|---|---|
| `ConnectionStrings:DefaultConnection` | SQL Server connection |
| `Jwt:Issuer` | Expected JWT issuer |
| `Jwt:Audience` | Expected JWT audience |
| `Jwt:ExpirationMinutes` | Token lifetime |
| `Jwt:SecretKey` | JWT signing secret; User Secrets/environment variable |
| `StoreSettings:Currency` | Store currency (configured as EGP in the supplied settings) |
| `StoreSettings:FreeShippingThreshold` | Order amount threshold for free shipping |
| `StoreSettings:ShippingCost` | Shipping fee |
| `StoreSettings:TaxRate` | Tax rate |
| `Admin:Email` / `Admin:FullName` | Initial admin account identity |
| `Admin:Password` | Initial admin password; User Secrets/environment variable |
| `Paymob:*` | Paymob payment configuration |

The checked-in `appsettings.json` contains a machine-specific SQL Server connection string. Replace it with your own local SQL Server connection before running the project.

## Database

The database is managed through `AppDbContext` and EF Core migrations. Main domain areas include:

- **Identity and users:** application users, roles, addresses, phone numbers, seller profiles.
- **Catalog:** products, product images, categories, brands, ingredients, skin types, and product-to-skin-type/ingredient relationships.
- **Shopping and orders:** carts, cart items, orders, order items, order status history, payments.
- **Promotions and engagement:** promo codes, promo-code usage, reviews, wishlists, wishlist items, banners.

The context configures relational relationships, unique indexes, product constraints, row-version concurrency for product stock, and consistent decimal precision for decimal columns.

## API Documentation

Swagger is registered in the backend and includes a JWT Bearer security scheme. To test protected endpoints:

1. Register or sign in through the authentication endpoints.
2. Copy the JWT returned by the API.
3. In Swagger, select **Authorize**.
4. Paste the token (the Swagger description asks for the token without the `Bearer ` prefix).
5. Call the protected endpoints permitted for that account's role.

Controllers are grouped by application area, including authentication, users, products, categories, brands, skin types, ingredients, carts, orders, payments, reviews, wishlists, banners, sellers, and administration.

## Project Structure

```text
GlowCare-main/
├── GlowCare.API/
│   ├── Controllers/       # HTTP endpoints
│   ├── Data/               # AppDbContext, seed data, migrations
│   ├── DTOs/               # Request and response models
│   ├── Enums/              # Order, payment and status enums
│   ├── Helpers/            # Strongly typed settings and helpers
│   ├── Middleware/         # Global exception handling
│   ├── Models/             # Domain and Identity entities
│   ├── Services/
│   │   ├── Interfaces/
│   │   └── Implementations/
│   ├── Program.cs          # Dependency injection and HTTP pipeline
│   └── appsettings.json
└── glowcare-frontend/
    ├── src/
    │   ├── components/     # Shared UI components
    │   ├── context/        # Auth, cart and wishlist state
    │   ├── pages/          # Customer, seller and admin pages
    │   ├── routes/         # Protected and role-based route guards
    │   ├── services/api/   # Axios client and API modules
    │   └── types/          # TypeScript types and enums
    ├── package.json
    └── vite.config.ts
```

## Security Notes

- Never commit JWT signing keys, admin passwords, or Paymob secrets.
- Use HTTPS and secure environment-specific settings in deployment.
- Change default/demo credentials before sharing a running environment.
- Restrict CORS origins to trusted frontend hosts.
- Configure Paymob callback verification and redirect URLs before enabling real transactions.
- Review authorization rules and validate all inputs before production release.

## Known Setup Considerations

- The supplied connection string references a developer-specific SQL Server instance. Update it locally.
- The backend expects a JWT secret under `Jwt:SecretKey`; provide it through User Secrets or environment variables.
- Development startup runs migrations and seed initialization automatically.
- Paymob functionality cannot be fully exercised without valid account credentials and configured integrations.
- The README documents the repository structure and configuration found in the supplied source archive. Verify the local environment and run end-to-end tests before presenting the application as production-ready.

---

**Project:** GlowCare  
**Type:** Full-Stack Skincare E-Commerce Marketplace  
**Backend:** ASP.NET Core 8 Web API  
**Frontend:** React + TypeScript  
**Database:** SQL Server
