# Testing Reference

## Test Inventory by Layer

| Layer | Example Files | Pattern |
|-------|--------------|---------|
| Handler | `flight/handlers/search/handler_test.go` | Gin TestMode + httptest |
| Service | `flight/services/search_service_test.go`, `hotel/services/quote_service_test.go` | Mock dependencies, unit test |
| Adapter | `flight/adapters/elasticsearch/query_builder_test.go`, `hotel/adapters/destination/nuitee_adapter_test.go` | Mock external clients |
| Repository | (tested via E2E with real/SQLite DB) | Integration-style |
| E2E (Go) | `shopping_cart/services/shopping_cart_e2e_test.go` | Full flow with DB + mock HTTP server |
| E2E (Shell) | `scripts/test_shopping_cart_payment_e2e.sh` | curl-based against running services |
| Integration | `flight/integration_tests/flight_multi_provider_e2e_test.go` | Hits live server, env-gated |
| Core | `core/middleware/auth_test.go`, `core/logger/logger_test.go` | Table-driven, httptest |

## HTTP Handler Test Template

```go
func setupTestRouter() (*gin.Engine, *Handler) {
    gin.SetMode(gin.TestMode)
    r := gin.New()
    log := corelogger.BuildDefault()
    mockSvc := &mockService{/* set return values */}
    h := NewHandler(mockSvc, log)
    r.POST("/api/v1/resource", h.Create)
    return r, h
}

func TestHandler_Create(t *testing.T) {
    router, _ := setupTestRouter()

    body := `{"field": "value"}`
    req := httptest.NewRequest("POST", "/api/v1/resource", strings.NewReader(body))
    req.Header.Set("Content-Type", "application/json")
    req.Header.Set("X-API-Key", "test-key")
    w := httptest.NewRecorder()

    router.ServeHTTP(w, req)

    assert.Equal(t, http.StatusOK, w.Code)
    // Parse and assert response body
}
```

## Mock Struct Pattern

All mocks are hand-written. Follow this exact pattern:

```go
type mockConnector struct {
    searchResult *entities.SearchResult
    err          error
}

func (m *mockConnector) Search(ctx context.Context, req entities.SearchRequest) (*entities.SearchResult, error) {
    return m.searchResult, m.err
}

// Compile-time interface check (optional but recommended)
var _ ports.ConnectorPort = (*mockConnector)(nil)
```

### Mock Logger (duplicated across test files — copy as needed)

```go
type MockLogger struct{}

func (m *MockLogger) Debug(ctx context.Context, msg string, fields ...logger.Field) {}
func (m *MockLogger) Info(ctx context.Context, msg string, fields ...logger.Field)  {}
func (m *MockLogger) Warn(ctx context.Context, msg string, fields ...logger.Field)  {}
func (m *MockLogger) Error(ctx context.Context, msg string, fields ...logger.Field) {}
func (m *MockLogger) Fatal(ctx context.Context, msg string, fields ...logger.Field) {}
func (m *MockLogger) With(fields ...logger.Field) logger.Logger                     { return m }
func (m *MockLogger) WithError(err error) logger.Logger                             { return m }
func (m *MockLogger) WithContext(reqCtx models.RequestContext) logger.Logger        { return m }
```

Alternative: use `logger.NewNoOpLogger()` for tests where log output is noise, or `logger.BuildDefault()` when logs aid debugging.

## Table-Driven Test Patterns

### Pattern A: Simple struct with name + expected

```go
tests := []struct {
    name        string
    input       string
    wantError   bool
    expected    string
}{
    {"valid input", "JFK", false, "John F. Kennedy"},
    {"empty input", "", true, ""},
}
for _, tt := range tests {
    t.Run(tt.name, func(t *testing.T) {
        result, err := svc.Lookup(tt.input)
        if tt.wantError {
            assert.Error(t, err)
            return
        }
        assert.NoError(t, err)
        assert.Equal(t, tt.expected, result)
    })
}
```

### Pattern B: With custom assertion callback

```go
tests := []struct {
    name       string
    request    entities.SearchRequest
    wantErr    bool
    checkQuery func(t *testing.T, query map[string]interface{})
}{
    {
        name:    "filters by origin",
        request: entities.SearchRequest{Origin: "JFK"},
        checkQuery: func(t *testing.T, query map[string]interface{}) {
            // Custom per-case assertion logic
            assert.Contains(t, query, "origin")
        },
    },
}
```

## E2E Test Setup (Go)

Dual-mode database — auto-detects PostgreSQL or falls back to SQLite:

```go
func setupTestDB(t *testing.T) *TestDB {
    dsn := os.Getenv("TEST_DATABASE_URL")
    if dsn != "" {
        db, err = gorm.Open(postgres.Open(dsn), &gorm.Config{})
    } else {
        db, err = gorm.Open(sqlite.Open("file::memory:?cache=shared"), &gorm.Config{})
        db.AutoMigrate(&models.Cart{}, &models.CartItem{}, ...)
    }
    cleanupTestData(t, db)
    return &TestDB{DB: db}
}
```

Mock external services with `httptest.NewServer`:

```go
mockServer := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
    switch r.URL.Path {
    case "/api/v1/flights/offer-price":
        json.NewEncoder(w).Encode(mockOfferPriceResponse)
    default:
        w.WriteHeader(404)
    }
}))
defer mockServer.Close()
```

## Integration Tests (env-gated)

Tests that require running services are gated:

```go
func TestMultiProviderFlight(t *testing.T) {
    if os.Getenv("FLIGHT_MULTI_PROVIDER") != "true" {
        t.Skip("FLIGHT_MULTI_PROVIDER not enabled")
    }
    // ...hits live server at MCPBFFBaseURL
}
```

Step logging for readability:

```go
t.Log("Step 1: Creating shopping cart...")
t.Logf("  Created cart ID: %d", cart.ID)
```

## Singleton Service Tests (graceful skip)

```go
service, err := GetLocationService()
if err != nil {
    t.Skipf("Skipping: %v", err)  // Skip, don't fail
    return
}
```

Use when service depends on data files that may not exist in all environments.

## Assertion Styles

Both are acceptable in this codebase:

**stdlib** (no dependency):
```go
if err != nil { t.Fatalf("unexpected error: %v", err) }
if got != want { t.Errorf("got %v, want %v", got, want) }
```

**testify** (preferred for new code):
```go
require.NoError(t, err)           // Fatal on error
assert.Equal(t, want, got)        // Non-fatal comparison
assert.Contains(t, str, "substr") // Substring check
require.NotNil(t, result)         // Fatal nil check
```

Convention: `require` for preconditions (stop test), `assert` for assertions (continue test).

## Package Naming in Tests

- Most tests: `package samename` (white-box, access unexported)
- Black-box tests: `package samename_test` — used in `core/logger/`, `core/pubsub/`, `hotel/adapters/destination/`

## Pointer Helpers (local utility, copy as needed)

```go
func stringPtr(s string) *string    { return &s }
func float64Ptr(f float64) *float64 { return &f }
```

No shared pointer helper package exists — define locally in test files.

## Shell E2E Scripts

Located in `scripts/`. Use `curl` + `jq` against running services:

```bash
export API_BASE_URL="http://localhost:8081"
export API_KEY="your-api-key"
export TENANT_ID="jinko"
./scripts/test_shopping_cart_payment_e2e.sh
```

Available scripts:
- `test_shopping_cart_payment_e2e.sh` — Full cart → quote → payment → fulfillment
- `test_flight_search.sh` — Flight search
- `test_flight_check.sh` — Flight price check
- `test_multi_provider_flights.sh` — Multi-provider flight search
- `test_travelfusion_e2e.sh` — TravelFusion end-to-end
- `test_destination_search.sh` — Hotel destination search

## Test Data / Fixtures

- **Mock CSV routes**: `flight/adapters/mock/routes/` — `{ORIGIN}-{DEST}.csv` (e.g., `JFK-LHR.csv`)
- **Static JSON data**: `flight/data/` — `airports_enriched.json`, `airlines.json`, `currency_rates.json`, `deeplink_patterns.json`
