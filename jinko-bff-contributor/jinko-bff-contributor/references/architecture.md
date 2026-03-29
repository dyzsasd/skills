# Architecture Reference

## Project Structure

```
cmd/
  jinko-mcp-bff/          # Main entry point (mode flag: api/worker/all)
  migrate/                # Migration CLI tool
  migration-checker/      # Startup migration validator
internal/
  core/                   # Shared infrastructure
    cache/                # Redis cache abstraction
    config/               # YAML config with ${ENV_VAR:default} syntax
    context/              # ServiceContext (DI container, Builder pattern)
    db/                   # GORM PostgreSQL wrapper
    errors/               # AppError with HTTP status mapping
    jobs/                 # River job queue (workers, pipelines)
    logger/               # Logger interface (Zap impl)
    metrics/              # Prometheus metrics
    middleware/            # Auth, CORS, request context
    migration/            # Migration runner
    models/               # Shared types: RequestContext, Amount
    telemetry/            # OpenTelemetry
  domain/                 # Business domains
    hotel/                # Hotel search, quote, fulfillment
    flight/               # Flight search (ES + mock adapters)
    shopping_cart/        # Multi-domain cart, quote orchestration, fulfillment
    payment/              # Stripe payment intents + checkout sessions
    tenant/               # Multi-tenant configuration
    traveler/             # Traveler/guest profiles
    common/               # Shared: DomainService interface, ServiceRegistry
  generated/              # OpenAPI-generated connector client (DO NOT MODIFY)
```

## Code Style

### Imports — 4 groups, blank-line separated

```go
import (
    // 1. Standard library
    "context"
    "fmt"

    // 2. Internal packages
    "mcp-bff/internal/core/logger"
    "mcp-bff/internal/domain/hotel/entities"

    // 3. Third-party
    "github.com/gin-gonic/gin"

    // 4. Aliased (for disambiguation)
    hotelServices "mcp-bff/internal/domain/hotel/services"
)
```

### Naming

| Element | Convention | Example |
|---------|-----------|---------|
| Packages | `snake_case` | `shopping_cart`, `semantic_search` |
| Types | `PascalCase` | `SearchService`, `AppError` |
| Constructors | `NewXxx` | `NewSearchService(...)` |
| Constants | `UPPER_SNAKE_CASE` | `SEARCH_SESSION_TTL` |
| Error codes | `PascalCase` | `ErrCodeInternal` |
| Sentinels | `ErrXxx` | `ErrCartNotFound` |
| JSON tags | `snake_case` | `json:"cart_id"` |
| Files | `snake_case.go` | `search_service.go` |

## Constructor Injection Pattern

```go
type SearchService struct {
    logger        logger.Logger
    tenantService tenant.Service
    sessionRepo   repositories.SessionRepository
}

func NewSearchService(
    logger logger.Logger,
    tenantService tenant.Service,
    sessionRepo repositories.SessionRepository,
) *SearchService {
    return &SearchService{
        logger:        logger,
        tenantService: tenantService,
        sessionRepo:   sessionRepo,
    }
}
```

## Gin Handler Pattern

Every handler follows this exact structure:

```go
func (h *Handler) DoSomething(c *gin.Context) {
    ctx := c.Request.Context()
    reqCtx := models.NewRequestContextFromGin(c)
    contextLogger := h.logger.WithContext(*reqCtx)

    var req RequestType
    if err := c.ShouldBindJSON(&req); err != nil {
        contextLogger.Error(ctx, "Invalid request", logger.Error(err))
        c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid request", "message": err.Error()})
        return
    }

    result, err := h.service.DoSomething(ctx, *reqCtx, req)
    if err != nil {
        contextLogger.Error(ctx, "Operation failed", logger.Error(err))
        c.JSON(http.StatusInternalServerError, gin.H{"error": "...", "message": err.Error()})
        return
    }

    c.JSON(http.StatusOK, result)
}
```

## Logging

Custom `logger.Logger` interface wrapping Zap. Always context-aware:

```go
contextLogger := s.logger.WithContext(reqCtx)
contextLogger.Info(ctx, "Operation completed",
    logger.String("session_id", result.SessionID),
    logger.Int("count", len(items)))
contextLogger.Error(ctx, "Failed", logger.Error(err))
```

Field helpers: `logger.String()`, `logger.Int()`, `logger.Bool()`, `logger.Any()`, `logger.Error()`.

## Adding a New Domain

1. Create directory structure under `internal/domain/{name}/`
2. Implement `common.DomainService` interface (8 methods):

```go
type DomainService interface {
    Quote(ctx, reqCtx, cartID, itemID) (*QuoteResult, error)
    GetQuoteStatus(ctx, reqCtx, cartID, itemID) (*QuoteStatusResult, error)
    PrepareFulfillment(ctx, reqCtx, cartID, itemID) (*PrepareFulfillmentResult, error)
    Fulfill(ctx, reqCtx, cartID, itemID) (*FulfillResult, error)
    GetFulfillmentStatus(ctx, reqCtx, cartID, itemID) (*FulfillmentStatusResult, error)
    ConfirmFulfillment(ctx, reqCtx, cartID, itemID) (*ConfirmFulfillmentResult, error)
    AbortFulfillment(ctx, reqCtx, cartID, itemID) error
    CompensateFulfillment(ctx, reqCtx, cartID, itemID) (*CompensateFulfillmentResult, error)
}
```

3. Register in `service_context.go`: `domainRegistry.Register("newdomain", newDomainService)`
4. Add pipeline in `internal/core/jobs/pipeline/definitions.go` (e.g., Book + Poll steps)
5. Zero changes to workers, orchestration, or River infrastructure

## Async Fulfillment (River Jobs)

Three queues: `fulfillment` (booking), `polling` (poll with backoff), `payment` (Stripe capture).

Pipeline pattern: steps return `StepState` (Completed/Pending/Failed). Pending re-enqueues with backoff: 30s, 30s, 2m, 2m, 5m, 5m, 10m, 10m, 30m.

Dual-client: `database/sql` for job insertion (within GORM transactions), `pgx` for worker processing.

## Worker Deployment Modes

```bash
./main -mode api      # HTTP only (Gin)
./main -mode worker   # River workers only
./main -mode all      # Both (local dev default)
```

Production: separate k8s Deployments for api and worker pods, same Docker image.

## Key Dependencies

| Package | Purpose |
|---------|---------|
| `gin-gonic/gin` | HTTP framework |
| `gorm.io/gorm` | ORM + PostgreSQL |
| `redis/go-redis/v9` | Redis |
| `uber.org/zap` | Logging (behind interface) |
| `stretchr/testify` | Test assertions |
| `stripe/stripe-go/v76` | Payments |
| `elastic/go-elasticsearch/v8` | Flight search |
| `riverqueue/river` | Durable job queue |
| `jackc/pgx/v5` | PostgreSQL driver for River |

## Do NOT

- Skip error handling
- Use `panic` in production code
- Add direct DB queries outside repository layer
- Import adapters from services
- Modify `internal/generated/`
