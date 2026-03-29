# Fixture-Based Parsing Tests

## TravelFusion Airlines

### File structure

```
internal/connectors/travelfusion/metadata/transform/
├── parsing_{airline}_test.go          # Test file per airline
├── toProtoShopResponse_test.go        # Shared test helpers
└── testdata/
    └── captured_airlines/
        └── CheckRoutingRS_{airline}.xml   # Captured XML fixture
```

### Test file template

```go
package transform

import (
    "testing"
    "github.com/stretchr/testify/assert"
    "github.com/stretchr/testify/require"
    protoModel "github.com/jinkoso/jinko-connector/pkg/flights/models/proto/v1"
    "google.golang.org/protobuf/types/known/wrapperspb"
)

// Ground truth CSV:
// FareGroup, Origin, Dest, Carrier, FlightNum, DepTime, ArrTime, BaggageKg, Price, Currency
// LightFare, LGW, CDG, EZY, 8041, 06:00, 08:30, 0, 45.99, GBP

func TestParsing_{AIRLINE}_{FareName}_OfferCount(t *testing.T) {
    routingID := "test-routing-id"
    routers, passengerMap := loadTFCheckRoutingXML(t, "captured_airlines/CheckRoutingRS_{AIRLINE}.xml")
    resp := ToProtoShopResponse(routingID, routers, passengerMap, testLogger())

    require.NotNil(t, resp)
    assert.Equal(t, {expected_count}, len(resp.TripOffers.TripOffers))
}

func TestParsing_{AIRLINE}_{FareName}_Pricing(t *testing.T) {
    // ... assert on total price, currency, tax breakdown
}

func TestParsing_{AIRLINE}_{FareName}_Baggage(t *testing.T) {
    // ... assert on baggage allowance per fare group
}

func TestParsing_{AIRLINE}_{FareName}_Segments(t *testing.T) {
    // ... assert on origin, destination, carrier, times
}
```

### Steps to add a new TF airline

1. Get XML: `testdata/captured_airlines/CheckRoutingRS_{AIRLINE}.xml`
   - From E2E debug: `X-Debug-Dir` captures `CheckRoutingRS_*.xml`
   - Or from manual API call
2. Extract ground truth: read XML, note fare groups, prices, baggage, segments
3. Write CSV comment at top of test file documenting expected values
4. Write test functions per fare group per aspect
5. Run: `go test -v -run TestParsing_{AIRLINE} ./internal/connectors/travelfusion/metadata/transform/`

### Shared helpers (toProtoShopResponse_test.go)

- `loadTFCheckRoutingXML(t, path)` — loads + unmarshals XML fixture
- `testLogger()` — returns a no-op logger for tests

## Sabre Airlines

### File structure

```
internal/connectors/sabre/flights/
├── parsing_{airline}_test.go
└── testdata/
    ├── common_testdata.go            # Shared helpers
    └── BargainFinderMaxRQ_*.xml      # Captured shop responses
```

### Pattern

Same approach: load XML fixture, transform to proto, assert on fields.
Sabre uses `BargainFinderMaxRQ` response XML as fixtures.

## Test naming convention

- File: `parsing_{AIRLINE}_test.go` (IATA 2-letter code, uppercase)
- Function: `TestParsing_{AIRLINE}_{FareName}_{Aspect}`
- Aspects: OfferCount, Pricing, Baggage, Segments, FareRules, Origins, Destinations

## Test libraries

- `github.com/stretchr/testify` (assert/require)
- Proto wrappers: `wrapperspb.StringValue()`, `wrapperspb.Int32Value()`
- Proto model alias: `protoModel "github.com/jinkoso/jinko-connector/pkg/flights/models/proto/v1"`

## Running tests

```bash
# Single airline
go test -v -run TestParsing_EZY ./internal/connectors/travelfusion/metadata/transform/

# All parsing tests for a connector
go test -v -run TestParsing ./internal/connectors/travelfusion/metadata/transform/
go test -v -run TestParsing ./internal/connectors/sabre/flights/...
```
