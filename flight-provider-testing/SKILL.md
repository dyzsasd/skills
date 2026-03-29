---
name: flight-provider-testing
description: >
  End-to-end testing and fixture-based parsing tests for flight providers
  (Sabre, TravelFusion, Nuitee, etc.) in the jinko-connector project.
  Use when asked to: run E2E tests for a flight provider, test bookability
  across airlines/routes, generate parsing tests from XML fixtures,
  add parsing tests for an airline, create E2E test scripts, debug booking
  failures, or produce bookability reports. Covers the full Shop -> OfferPrice
  -> OrderCreate -> OrderRetrieve flow via the standard flight connection
  interface. Triggers on: "e2e test", "bookability test", "test provider",
  "parsing test", "add airline test", "test booking flow", "flight test".
---

# Flight Provider Testing

Two testing approaches for the jinko-connector flight providers.

## 1. E2E Bookability Tests (bash scripts against running server)

Run `scripts/flight_provider_e2e.sh` — a provider-agnostic script that tests
Shop -> OfferPrice -> OrderCreate -> OrderRetrieve via the standard HTTP API.

### Usage

```bash
# Full flow for any provider
scripts/flight_provider_e2e.sh --provider sabre
scripts/flight_provider_e2e.sh --provider travelfusion --price-only
scripts/flight_provider_e2e.sh --provider sabre --routes JFK-LAX --airlines AA,DL

# The script is at:
~/.claude/skills/flight-provider-testing/scripts/flight_provider_e2e.sh
# Copy to project: cp it to e2e/ directory when needed
```

### Standard API endpoints (all providers)

```
POST /api/v1/flights/shop?provider={provider}
POST /api/v1/flights/offer-price?provider={provider}
POST /api/v1/flights/order-create?provider={provider}
POST /api/v1/flights/order-retrieve?provider={provider}
```

### Key headers

- `X-Session-ID: {from shop response .id.value}` — required for price/book/retrieve
- `X-Offer-Metadata: {from offer .metadata.value}` — required for price/book/retrieve
- `X-Debug-Dir: /path/to/dir` — saves raw provider XML per request

### Request format (proto JSON, identical for all providers)

Shop: `{trace_id, passengers[{passenger:{passenger_type}, count}], trip_requests[{origin, destination, departure_date, origin_type, destination_type}]}`

OfferPrice: `{trace_id, passengers[...], offers:{offers:[]}}` + headers

OrderCreate: `{trace_id, passengers[{passenger_type, individual:{birthdate, gender, given_name, surname, passport, nationality}}], contact_info}` + headers

OrderRetrieve: `{trace_id, query:{order:{order_id}}}` + headers

### Output

- CSV: `bookability_report.csv` with columns: route, airline_code, airline_name, shop, offer_price, order_create, order_retrieve, pnr, notes, debug_dir
- Issues summary text file
- Raw provider XML in organized subdirectories: `xml/{route}/{airline}/`
- JSON request/response logs: `json/{route}/{airline}/`

### When creating a new E2E test

1. Copy/adapt the general script or create a provider-specific wrapper
2. Define routes as `ORIGIN|DEST|ORIGIN_TYPE|DEST_TYPE|LABEL|TARGET_AIRLINES`
3. Keep passenger data simple (1 ADT) unless testing multi-pax
4. Use `X-Debug-Dir` header to capture raw XML per test case
5. Always produce a CSV report and issues summary

## 2. Fixture-Based Parsing Tests (Go unit tests)

Test XML/JSON-to-proto transformation using captured API response fixtures.

See [references/parsing-tests.md](references/parsing-tests.md) for the complete guide.

### Quick reference

**TravelFusion pattern:**
```
internal/connectors/travelfusion/metadata/transform/parsing_{airline}_test.go
testdata/captured_airlines/CheckRoutingRS_{airline}.xml
```

**Sabre pattern:**
```
internal/connectors/sabre/flights/parsing_{airline}_test.go
testdata/BargainFinderMaxRQ_*.xml
```

### Generating a new parsing test

1. Obtain the captured XML fixture (from E2E debug output or manual capture)
2. Place it in the appropriate `testdata/` directory
3. Read the fixture, extract ground-truth values (fares, baggage, segments)
4. Write the test file following the naming convention: `parsing_{AIRLINE}_test.go`
5. Each test function: `TestParsing_{AIRLINE}_{FareName}_{Aspect}`
6. Run: `go test -v -run TestParsing_{AIRLINE} ./internal/connectors/.../transform/`

## Workflow: Full Provider Validation

1. Start server: `make run`
2. Run E2E bookability test: `./e2e/sabre_bookability_e2e.sh` (or general script)
3. Review CSV report for failures
4. Use captured XML from debug dirs to create/update parsing tests
5. For failed airlines: inspect raw XML to determine if provider issue or connector bug
