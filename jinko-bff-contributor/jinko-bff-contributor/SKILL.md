---
name: jinko-bff-contributor
description: Contributing and testing guide for the jinko-mcp-bff Go BFF service. Use when implementing features, writing tests, creating migrations, debugging, or running local E2E tests in the Jinko Travel platform BFF. Triggers on mentions of jinko, mcp-bff, BFF contributor guide, adding a new domain, writing handler tests, running E2E tests locally, or working with the hexagonal architecture in this project.
---

# Jinko BFF Contributor Guide

Go BFF service for Jinko Travel. Hexagonal architecture with domain-centric packages. Gin HTTP framework, GORM ORM, River job queue, Stripe payments, Elasticsearch for flights.

## Quick Start

```bash
# Infrastructure
docker compose up -d                    # PostgreSQL (15432) + Redis (6379)

# Apply migrations
go run cmd/migrate/main.go --config=config.yaml up

# Run BFF (all modes: API + worker)
go run cmd/jinko-mcp-bff/main.go --config=config.yaml --mode=all

# Verify
make check                               # fmt + lint + test (full CI)
```

Required env: copy `.env.example` to `.env`, fill in `STRIPE_API_KEY`, `CONNECTOR_BASE_URL=http://localhost:8082`, database credentials.

## Architecture

Hexagonal / ports-and-adapters per domain:

```
internal/domain/{name}/
  entities/       # Domain models, value objects
  ports/          # Interface contracts (NO implementation)
  services/       # Business logic (depends ONLY on ports)
  handlers/       # Gin HTTP handlers (presentation layer)
  adapters/       # Infrastructure implementations
  repositories/   # Repository interfaces + GORM implementations
  converters/     # Type conversion between layers
  clients/        # External API clients
```

**Key rule**: Services depend on ports (interfaces), NEVER on adapters. All wiring in `internal/core/context/service_context.go` via Builder pattern.

For detailed architecture patterns, dependency injection, and adding new domains, see [references/architecture.md](references/architecture.md).

## Testing

### Run Tests

```bash
make test                                          # All tests with -race
go test ./internal/domain/hotel/services/...       # One package
go test -v -run TestSearchService ./internal/...   # Single test by name
make lint                                          # golangci-lint
```

### Test Conventions

- **File location**: Same package, `_test.go` next to source
- **Assertions**: Both stdlib (`t.Fatalf`, `t.Errorf`) and testify (`assert`, `require`) — either acceptable
- **Mocks**: Hand-written structs implementing interfaces (no code-gen framework)
- **Gin tests**: Always `gin.SetMode(gin.TestMode)` + `httptest.NewRecorder()` + `router.ServeHTTP(w, req)`
- **Table-driven**: `[]struct{ name string; ... }` with `t.Run(tt.name, ...)`
- **E2E in Go**: Dual-mode DB (`TEST_DATABASE_URL` for Postgres, else SQLite in-memory), env-gated with `t.Skip`
- **Integration**: Separate `integration_tests/` package, hits live server via HTTP

For detailed test patterns, mock examples, and E2E setup, see [references/testing.md](references/testing.md).

## Migrations

```bash
make migrate-generate NAME=add_checkout_field    # Generate UP + DOWN SQL
make migrate-apply                                # Apply locally
make migrate-status                               # Check status
```

Files: `migrations/YYYYMMDDHHMMSS_name.{up,down}.sql`. Server refuses to start if not up to date.

**CRITICAL**: Never run migrations on remote/production manually — CI handles that. Local PostgreSQL only.

## E2E Testing Locally

Full async flow requires: PostgreSQL, Redis, jinko-connector (port 8082), BFF (port 8081).

For TravelFusion flights with real provider: SSH SOCKS proxy (`ssh -D 1080 -N user@proxy-host`), set `TF_SOCKS_PROXY=socks5://localhost:1080` in connector `.env`.

For fake mode: set `FAKE_MODE=true` in connector `.env`.

```bash
export API_BASE_URL="http://localhost:8081"
export API_KEY="your-api-key"
export TENANT_ID="jinko"
./scripts/test_shopping_cart_payment_e2e.sh
```

Covers: cart creation, add flight, schedule quote, poll quote, confirm payment, schedule fulfillment, poll fulfillment.

## Error Handling

Two patterns coexist:

1. **Core `AppError`** (`internal/core/errors/`): For HTTP responses — `errors.NewNotFoundError("hotel")`, `.WithCause()`, `.WithDetail()`
2. **Domain sentinels** (`domain/xxx/errors.go`): For domain logic — `var ErrCartNotFound = errors.New("cart not found")`

Always wrap: `fmt.Errorf("context: %w", err)`

## Adding a New Feature Checklist

1. Define entities in `entities/`
2. Define port interfaces in `ports/`
3. Implement service logic in `services/` (depends only on ports)
4. Implement adapters in `adapters/` or `repositories/`
5. Create handlers in `handlers/` following the Gin handler pattern
6. Wire in `service_context.go` Builder
7. Register routes in `cmd/jinko-mcp-bff/main.go`
8. Write tests (unit for services, HTTP for handlers)
9. Generate migration if DB changes needed
10. Update swagger docs if API changed
11. Run `make check` before committing
