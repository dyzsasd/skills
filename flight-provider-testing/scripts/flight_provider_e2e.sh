#!/usr/bin/env bash
# =============================================================================
# sabre_bookability_e2e.sh — Multi-route, multi-airline Sabre bookability test
#
# Tests the full Shop -> OfferPrice -> OrderCreate -> OrderRetrieve flow
# for popular airlines on popular routes across US, EU, and Canada.
#
# Output:
#   - Per-test raw Sabre XML in $OUTPUT_DIR/xml/{route}/{airline}/
#   - CSV report: $OUTPUT_DIR/bookability_report.csv
#   - Issue summary printed to stdout
#
# Usage:
#   ./e2e/sabre_bookability_e2e.sh                         # full flow
#   ./e2e/sabre_bookability_e2e.sh --price-only             # stop after OfferPrice
#   ./e2e/sabre_bookability_e2e.sh --shop-only              # stop after Shop
#   ./e2e/sabre_bookability_e2e.sh --routes JFK-LAX,JFK-LHR # filter routes
#   ./e2e/sabre_bookability_e2e.sh --airlines AA,DL          # filter airlines
#   JINKO_BASE_URL=http://localhost:9000 ./e2e/sabre_bookability_e2e.sh
#
# Requirements: curl, jq
# =============================================================================

set -uo pipefail

# ─── Configuration ───────────────────────────────────────────────────────────

BASE_URL="${JINKO_BASE_URL:-http://localhost:8080}"
PROVIDER="sabre"
SLEEP_BETWEEN=2

# Departure dates: outbound = today + 60 days, return = today + 70 days
OUTBOUND_DATE=$(date -v+60d +"%Y-%m-%d" 2>/dev/null || date -d "+60 days" +"%Y-%m-%d")
RETURN_DATE=$(date -v+70d +"%Y-%m-%d" 2>/dev/null || date -d "+70 days" +"%Y-%m-%d")

# Output directory
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
OUTPUT_DIR="${SABRE_E2E_OUTPUT_DIR:-/tmp/sabre_bookability_${TIMESTAMP}}"
XML_DIR="${OUTPUT_DIR}/xml"
CSV_FILE="${OUTPUT_DIR}/bookability_report.csv"
ISSUES_FILE="${OUTPUT_DIR}/issues_summary.txt"
JSON_DIR="${OUTPUT_DIR}/json"

# Mode: full | price-only | shop-only
MODE="full"

# Filters (empty = all)
ROUTE_FILTER=""
AIRLINE_FILTER=""

# ─── Parse arguments ─────────────────────────────────────────────────────────

while [[ $# -gt 0 ]]; do
  case "$1" in
    --price-only)  MODE="price-only"; shift ;;
    --shop-only)   MODE="shop-only"; shift ;;
    --routes)      ROUTE_FILTER="$2"; shift 2 ;;
    --airlines)    AIRLINE_FILTER="$2"; shift 2 ;;
    --base-url)    BASE_URL="$2"; shift 2 ;;
    --help|-h)
      head -25 "$0" | tail -20
      exit 0
      ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

# ─── Colour helpers ──────────────────────────────────────────────────────────

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; BLUE='\033[0;34m'; BOLD='\033[1m'; NC='\033[0m'
info()    { echo -e "${CYAN}[INFO]${NC}  $*"; }
pass()    { echo -e "${GREEN}[PASS]${NC}  $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC}  $*"; }
fail()    { echo -e "${RED}[FAIL]${NC}  $*"; }
header()  { echo -e "\n${BOLD}${BLUE}$*${NC}"; }

# ─── Dependency check ────────────────────────────────────────────────────────

for cmd in jq curl; do
  if ! command -v "$cmd" &>/dev/null; then
    fail "$cmd is required but not installed."
    exit 1
  fi
done

# ─── UUID helper ─────────────────────────────────────────────────────────────

gen_uuid() {
  uuidgen 2>/dev/null | tr '[:upper:]' '[:lower:]' ||
  cat /proc/sys/kernel/random/uuid 2>/dev/null ||
  python3 -c "import uuid; print(uuid.uuid4())"
}

# ─── Route definitions ───────────────────────────────────────────────────────
# Format: ORIGIN|DESTINATION|ORIGIN_TYPE|DEST_TYPE|LABEL|TARGET_AIRLINES
# origin_type: 1=AIRPORT, 2=CITY
# target_airlines: comma-separated list of airline codes to look for

ROUTES=(
  # US Domestic
  "JFK|LAX|1|1|JFK-LAX (US transcontinental)|AA,DL,UA,B6"
  "ORD|MIA|1|1|ORD-MIA (US midwest-south)|AA,DL,UA"
  "SFO|ATL|1|1|SFO-ATL (US coast-to-coast)|DL,UA,AA"

  # Transatlantic
  "JFK|LHR|1|1|JFK-LHR (transatlantic #1)|AA,BA,DL,VS"
  "ORD|FRA|1|1|ORD-FRA (transatlantic #2)|UA,LH"
  "LAX|CDG|1|1|LAX-CDG (transatlantic #3)|DL,AF,AA"

  # Intra-EU
  "LHR|CDG|1|1|LHR-CDG (EU short-haul)|BA,AF"
  "FRA|MAD|1|1|FRA-MAD (EU intra)|LH,IB"
  "AMS|FCO|1|1|AMS-FCO (EU intra)|KL,AZ"

  # US - Canada
  "JFK|YYZ|1|1|JFK-YYZ (US-CA east)|AA,AC,DL"
  "LAX|YVR|1|1|LAX-YVR (US-CA west)|AC,DL,UA,WS"
  "ORD|YUL|1|1|ORD-YUL (US-CA central)|AC,UA,AA"
)

# ─── Airline full names ─────────────────────────────────────────────────────

airline_name() {
  case "$1" in
    AA) echo "American Airlines" ;;
    DL) echo "Delta Air Lines" ;;
    UA) echo "United Airlines" ;;
    BA) echo "British Airways" ;;
    LH) echo "Lufthansa" ;;
    AF) echo "Air France" ;;
    IB) echo "Iberia" ;;
    KL) echo "KLM" ;;
    AC) echo "Air Canada" ;;
    WS) echo "WestJet" ;;
    B6) echo "JetBlue" ;;
    VS) echo "Virgin Atlantic" ;;
    AZ) echo "ITA Airways" ;;
    LX) echo "Swiss" ;;
    *)  echo "$1" ;;
  esac
}

# ─── HTTP helper ─────────────────────────────────────────────────────────────
# http_post <path> <json_body> <header1> <header2> ...
# Sets globals: HTTP_CODE, HTTP_BODY

http_post() {
  local path="$1"
  local body="$2"
  shift 2

  local header_args=(-H "Content-Type: application/json")
  for h in "$@"; do
    header_args+=(-H "$h")
  done

  local raw
  raw=$(curl -s -w "\n__HTTP__%{http_code}" \
    --max-time 120 \
    -X POST "${BASE_URL}${path}?provider=${PROVIDER}" \
    "${header_args[@]}" \
    -d "$body" 2>&1) || true

  HTTP_CODE=$(echo "$raw" | grep '__HTTP__' | tail -1 | sed 's/.*__HTTP__//')
  HTTP_BODY=$(echo "$raw" | sed '/__HTTP__/d')

  # Default if curl failed completely
  if [[ -z "$HTTP_CODE" ]]; then
    HTTP_CODE="000"
    HTTP_BODY="$raw"
  fi
}

# ─── CSV / Issue tracking ───────────────────────────────────────────────────

csv_rows=()
issues=()

csv_add() {
  csv_rows+=("$1")
}

issue_add() {
  issues+=("$1")
}

# ─── Passenger data ─────────────────────────────────────────────────────────

ORDER_PASSENGERS='[
  {
    "passenger_type": 1,
    "individual": {
      "birthdate": {"value": "1990-05-15"},
      "gender": 1,
      "given_name": {"value": "John"},
      "surname": {"value": "Testbook"},
      "passport": {
        "country_of_issue": {"value": "US"},
        "number": {"value": "T1234567"},
        "expiration": {"value": "2035-12-01"}
      },
      "nationality": {"value": "US"}
    }
  }
]'

CONTACT_INFO='[{"email": {"value": "sabre-e2e-test@jinko.test"}, "phone": {"value": "+14155551234"}}]'

# ─── Build shopping request body ────────────────────────────────────────────

build_shop_body() {
  local origin="$1" dest="$2" origin_type="$3" dest_type="$4" trace_id="$5"

  jq -n \
    --arg trace_id "$trace_id" \
    --arg origin "$origin" \
    --arg dest "$dest" \
    --argjson origin_type "$origin_type" \
    --argjson dest_type "$dest_type" \
    --arg out_date "$OUTBOUND_DATE" \
    --arg ret_date "$RETURN_DATE" \
    '{
      "trace_id": {"value": $trace_id},
      "passengers": [
        {"passenger": {"passenger_type": 1}, "count": 1}
      ],
      "trip_requests": [
        {
          "origin_type": $origin_type,
          "origin": {"value": $origin},
          "destination_type": $dest_type,
          "destination": {"value": $dest},
          "departure_date": {"value": $out_date}
        },
        {
          "origin_type": $dest_type,
          "origin": {"value": $dest},
          "destination_type": $origin_type,
          "destination": {"value": $origin},
          "departure_date": {"value": $ret_date}
        }
      ]
    }'
}

# ─── Find offer for a specific airline ──────────────────────────────────────
# Returns offer index or empty string if not found.
# Prefers direct (1 segment per slice) over connecting.

find_airline_offer() {
  local shop_json="$1" airline="$2"

  # Try direct first (single segment per slice for both slices of RT)
  local idx
  idx=$(echo "$shop_json" | jq -r --arg al "$airline" '
    .trip_offers.trip_offers |
    to_entries[] |
    select(
      (.value.slices | length) >= 2 and
      (.value.slices[0].segments | length) == 1 and
      (.value.slices[1].segments | length) == 1 and
      (
        .value.slices[0].segments[0].marketing_carrier_code.value == $al or
        .value.slices[0].segments[0].validating_carrier.value == $al
      )
    ) |
    .key
  ' 2>/dev/null | head -1)

  if [[ -n "$idx" && "$idx" != "null" ]]; then
    echo "$idx"
    return
  fi

  # Fallback: connecting flights where at least one segment has the airline
  idx=$(echo "$shop_json" | jq -r --arg al "$airline" '
    .trip_offers.trip_offers |
    to_entries[] |
    select(
      (.value.slices | length) >= 2 and
      (
        [.value.slices[].segments[].marketing_carrier_code.value] | any(. == $al)
      )
    ) |
    .key
  ' 2>/dev/null | head -1)

  if [[ -n "$idx" && "$idx" != "null" ]]; then
    echo "$idx"
  fi
}

# ─── Save JSON response for debugging ───────────────────────────────────────

save_json() {
  local dir="$1" step="$2" json="$3"
  mkdir -p "$dir"
  echo "$json" | jq . > "${dir}/${step}.json" 2>/dev/null || echo "$json" > "${dir}/${step}.json"
}

# ─── Test one airline on one route ──────────────────────────────────────────
# test_airline_on_route <origin> <dest> <origin_type> <dest_type> <route_label> <airline>

test_airline_on_route() {
  local origin="$1" dest="$2" origin_type="$3" dest_type="$4"
  local route_label="$5" airline="$6"
  local route_key="${origin}-${dest}"
  local al_name
  al_name=$(airline_name "$airline")

  local test_debug_dir="${XML_DIR}/${route_key}/${airline}"
  local test_json_dir="${JSON_DIR}/${route_key}/${airline}"
  mkdir -p "$test_debug_dir" "$test_json_dir"

  local trace_id
  trace_id=$(gen_uuid)

  local shop_status="SKIP" price_status="SKIP" book_status="SKIP" retrieve_status="SKIP"
  local pnr="" error_msg="" offer_type=""

  info "  [${airline}] ${al_name} — Shopping ${route_label}..."

  # ── Step 1: Shop ──────────────────────────────────────────────────────────
  local shop_body
  shop_body=$(build_shop_body "$origin" "$dest" "$origin_type" "$dest_type" "$trace_id")
  save_json "$test_json_dir" "01_shop_request" "$shop_body"

  http_post "/api/v1/flights/shop" "$shop_body" \
    "X-Debug-Dir: ${test_debug_dir}"

  save_json "$test_json_dir" "02_shop_response" "$HTTP_BODY"

  if [[ "$HTTP_CODE" != "200" ]]; then
    shop_status="FAIL"
    error_msg="Shop HTTP ${HTTP_CODE}"
    fail "  [${airline}] Shop failed (HTTP ${HTTP_CODE})"
    csv_add "${route_key},${airline},${al_name},${shop_status},${price_status},${book_status},${retrieve_status},${pnr},\"${error_msg}\",${test_debug_dir}"
    issue_add "[${route_key}/${airline}] Shop failed: HTTP ${HTTP_CODE}"
    return
  fi

  local session_id offer_count
  session_id=$(echo "$HTTP_BODY" | jq -r '.id.value // empty')
  offer_count=$(echo "$HTTP_BODY" | jq '.trip_offers.trip_offers | length' 2>/dev/null || echo "0")

  if [[ -z "$session_id" || "$offer_count" == "0" || "$offer_count" == "null" ]]; then
    shop_status="FAIL"
    error_msg="Shop returned 0 offers"
    fail "  [${airline}] Shop returned 0 offers"
    csv_add "${route_key},${airline},${al_name},${shop_status},${price_status},${book_status},${retrieve_status},${pnr},\"${error_msg}\",${test_debug_dir}"
    issue_add "[${route_key}/${airline}] Shop returned 0 offers"
    return
  fi

  # Find offer for target airline
  local offer_idx
  offer_idx=$(find_airline_offer "$HTTP_BODY" "$airline")

  if [[ -z "$offer_idx" ]]; then
    shop_status="PASS"
    price_status="N/A"
    book_status="N/A"
    retrieve_status="N/A"
    error_msg="Airline ${airline} not found in ${offer_count} offers"
    warn "  [${airline}] Not found in ${offer_count} offers"

    # Log which airlines ARE available for debugging
    local found_airlines
    found_airlines=$(echo "$HTTP_BODY" | jq -r '
      [.trip_offers.trip_offers[].slices[0].segments[0].marketing_carrier_code.value // empty] |
      unique | join(",")
    ' 2>/dev/null || echo "unknown")
    error_msg="${error_msg} (available: ${found_airlines})"

    csv_add "${route_key},${airline},${al_name},${shop_status},${price_status},${book_status},${retrieve_status},${pnr},\"${error_msg}\",${test_debug_dir}"
    return
  fi

  shop_status="PASS"

  # Determine if direct or connecting
  local seg_count_s0 seg_count_s1
  seg_count_s0=$(echo "$HTTP_BODY" | jq ".trip_offers.trip_offers[${offer_idx}].slices[0].segments | length" 2>/dev/null || echo "0")
  seg_count_s1=$(echo "$HTTP_BODY" | jq ".trip_offers.trip_offers[${offer_idx}].slices[1].segments | length" 2>/dev/null || echo "0")
  if [[ "$seg_count_s0" == "1" && "$seg_count_s1" == "1" ]]; then
    offer_type="direct"
  else
    offer_type="connecting(${seg_count_s0}+${seg_count_s1})"
  fi

  local offer_metadata
  offer_metadata=$(echo "$HTTP_BODY" | jq -r ".trip_offers.trip_offers[${offer_idx}].metadata.value")

  info "  [${airline}] Found offer #${offer_idx} (${offer_type}) out of ${offer_count} total"

  if [[ "$MODE" == "shop-only" ]]; then
    price_status="SKIP"
    book_status="SKIP"
    retrieve_status="SKIP"
    csv_add "${route_key},${airline},${al_name},${shop_status},${price_status},${book_status},${retrieve_status},${pnr},\"${offer_type}\",${test_debug_dir}"
    pass "  [${airline}] Shop OK (${offer_type}) [shop-only mode]"
    return
  fi

  sleep "$SLEEP_BETWEEN"

  # ── Step 2: OfferPrice ────────────────────────────────────────────────────
  info "  [${airline}] OfferPrice..."

  local price_body
  price_body=$(jq -n \
    --arg trace_id "$session_id" \
    '{
      "trace_id": {"value": $trace_id},
      "passengers": [
        {"passenger": {"passenger_type": 1}, "count": 1}
      ],
      "offers": {"offers": []}
    }')
  save_json "$test_json_dir" "03_offerprice_request" "$price_body"

  http_post "/api/v1/flights/offer-price" "$price_body" \
    "X-Session-ID: ${session_id}" \
    "X-Offer-Metadata: ${offer_metadata}" \
    "X-Debug-Dir: ${test_debug_dir}"

  save_json "$test_json_dir" "04_offerprice_response" "$HTTP_BODY"

  if [[ "$HTTP_CODE" != "200" ]]; then
    price_status="FAIL"
    local price_err
    price_err=$(echo "$HTTP_BODY" | jq -r '.message // .error // empty' 2>/dev/null | head -c 200)
    error_msg="OfferPrice HTTP ${HTTP_CODE}: ${price_err}"
    fail "  [${airline}] OfferPrice failed (HTTP ${HTTP_CODE}): ${price_err}"
    csv_add "${route_key},${airline},${al_name},${shop_status},${price_status},${book_status},${retrieve_status},${pnr},\"${error_msg}\",${test_debug_dir}"
    issue_add "[${route_key}/${airline}] OfferPrice failed: HTTP ${HTTP_CODE} — ${price_err}"
    return
  fi

  # Check for UC/HX segment statuses
  local has_bad_seg
  has_bad_seg=$(echo "$HTTP_BODY" | jq '
    [.priced_offers[]?.slices[]?.segments[]?.segment_status.value // ""] |
    any(. == "UC" or . == "HX")
  ' 2>/dev/null || echo "false")

  if [[ "$has_bad_seg" == "true" ]]; then
    price_status="FAIL"
    error_msg="OfferPrice: UC/HX segment status (unconfirmed/cancelled)"
    warn "  [${airline}] OfferPrice: UC/HX segments"
    csv_add "${route_key},${airline},${al_name},${shop_status},${price_status},${book_status},${retrieve_status},${pnr},\"${error_msg}\",${test_debug_dir}"
    issue_add "[${route_key}/${airline}] OfferPrice returned UC/HX segment status"
    return
  fi

  local priced_count
  priced_count=$(echo "$HTTP_BODY" | jq '.priced_offers | length' 2>/dev/null || echo "0")
  if [[ "$priced_count" == "0" || "$priced_count" == "null" ]]; then
    price_status="FAIL"
    error_msg="OfferPrice returned 0 priced offers"
    fail "  [${airline}] OfferPrice returned 0 priced offers"
    csv_add "${route_key},${airline},${al_name},${shop_status},${price_status},${book_status},${retrieve_status},${pnr},\"${error_msg}\",${test_debug_dir}"
    issue_add "[${route_key}/${airline}] OfferPrice returned 0 priced offers"
    return
  fi

  price_status="PASS"
  pass "  [${airline}] OfferPrice OK (${priced_count} priced offers)"

  if [[ "$MODE" == "price-only" ]]; then
    book_status="SKIP"
    retrieve_status="SKIP"
    csv_add "${route_key},${airline},${al_name},${shop_status},${price_status},${book_status},${retrieve_status},${pnr},\"${offer_type}\",${test_debug_dir}"
    return
  fi

  sleep "$SLEEP_BETWEEN"

  # ── Step 3: OrderCreate ───────────────────────────────────────────────────
  info "  [${airline}] OrderCreate..."

  local order_body
  order_body=$(jq -n \
    --arg trace_id "$session_id" \
    --argjson passengers "$ORDER_PASSENGERS" \
    --argjson contact "$CONTACT_INFO" \
    '{
      "trace_id": {"value": $trace_id},
      "passengers": $passengers,
      "contact_info": $contact
    }')
  save_json "$test_json_dir" "05_ordercreate_request" "$order_body"

  http_post "/api/v1/flights/order-create" "$order_body" \
    "X-Session-ID: ${session_id}" \
    "X-Offer-Metadata: ${offer_metadata}" \
    "X-Debug-Dir: ${test_debug_dir}"

  save_json "$test_json_dir" "06_ordercreate_response" "$HTTP_BODY"

  if [[ "$HTTP_CODE" != "200" ]]; then
    book_status="FAIL"
    local book_err
    book_err=$(echo "$HTTP_BODY" | jq -r '.message // .error // empty' 2>/dev/null | head -c 200)
    error_msg="OrderCreate HTTP ${HTTP_CODE}: ${book_err}"
    fail "  [${airline}] OrderCreate failed (HTTP ${HTTP_CODE}): ${book_err}"
    csv_add "${route_key},${airline},${al_name},${shop_status},${price_status},${book_status},${retrieve_status},${pnr},\"${error_msg}\",${test_debug_dir}"
    issue_add "[${route_key}/${airline}] OrderCreate failed: HTTP ${HTTP_CODE} — ${book_err}"
    return
  fi

  pnr=$(echo "$HTTP_BODY" | jq -r '.order_id.value // .id.value // empty' 2>/dev/null)
  if [[ -z "$pnr" ]]; then
    book_status="FAIL"
    error_msg="OrderCreate 200 but no PNR returned"
    fail "  [${airline}] OrderCreate 200 but no PNR"
    csv_add "${route_key},${airline},${al_name},${shop_status},${price_status},${book_status},${retrieve_status},${pnr},\"${error_msg}\",${test_debug_dir}"
    issue_add "[${route_key}/${airline}] OrderCreate returned 200 but no PNR"
    return
  fi

  book_status="PASS"
  pass "  [${airline}] OrderCreate OK — PNR: ${pnr}"

  sleep "$SLEEP_BETWEEN"

  # ── Step 4: OrderRetrieve ─────────────────────────────────────────────────
  info "  [${airline}] OrderRetrieve (PNR: ${pnr})..."

  local retrieve_body
  retrieve_body=$(jq -n \
    --arg trace_id "$session_id" \
    --arg pnr "$pnr" \
    '{
      "trace_id": {"value": $trace_id},
      "query": {
        "order": {
          "order_id": {"value": $pnr}
        }
      }
    }')
  save_json "$test_json_dir" "07_orderretrieve_request" "$retrieve_body"

  http_post "/api/v1/flights/order-retrieve" "$retrieve_body" \
    "X-Session-ID: ${session_id}" \
    "X-Offer-Metadata: ${offer_metadata}" \
    "X-Debug-Dir: ${test_debug_dir}"

  save_json "$test_json_dir" "08_orderretrieve_response" "$HTTP_BODY"

  if [[ "$HTTP_CODE" != "200" ]]; then
    retrieve_status="FAIL"
    local ret_err
    ret_err=$(echo "$HTTP_BODY" | jq -r '.message // .error // empty' 2>/dev/null | head -c 200)
    error_msg="OrderRetrieve HTTP ${HTTP_CODE}: ${ret_err}"
    fail "  [${airline}] OrderRetrieve failed (HTTP ${HTTP_CODE}): ${ret_err}"
    csv_add "${route_key},${airline},${al_name},${shop_status},${price_status},${book_status},${retrieve_status},${pnr},\"${error_msg}\",${test_debug_dir}"
    issue_add "[${route_key}/${airline}] OrderRetrieve failed: HTTP ${HTTP_CODE} — ${ret_err}"
    return
  fi

  retrieve_status="PASS"
  pass "  [${airline}] OrderRetrieve OK"

  csv_add "${route_key},${airline},${al_name},${shop_status},${price_status},${book_status},${retrieve_status},${pnr},\"${offer_type}\",${test_debug_dir}"
  pass "  [${airline}] FULL FLOW PASSED (Shop->Price->Book->Retrieve) PNR=${pnr}"
}

# ─── Check if airline is in filter ───────────────────────────────────────────

in_filter() {
  local item="$1" filter="$2"
  if [[ -z "$filter" ]]; then return 0; fi
  echo ",$filter," | grep -q ",${item},"
}

# ─── Main ────────────────────────────────────────────────────────────────────

main() {
  mkdir -p "$OUTPUT_DIR" "$XML_DIR" "$JSON_DIR"

  echo ""
  echo "=================================================================="
  echo "  Sabre Bookability E2E Test"
  echo "=================================================================="
  echo "  Base URL       : ${BASE_URL}"
  echo "  Mode           : ${MODE}"
  echo "  Outbound date  : ${OUTBOUND_DATE}"
  echo "  Return date    : ${RETURN_DATE}"
  echo "  Output dir     : ${OUTPUT_DIR}"
  echo "  Route filter   : ${ROUTE_FILTER:-all}"
  echo "  Airline filter : ${AIRLINE_FILTER:-all}"
  echo "=================================================================="
  echo ""

  # Health check
  if ! curl -sf --max-time 5 "${BASE_URL}/health/live" &>/dev/null; then
    fail "Server not reachable at ${BASE_URL}. Start it with: make run"
    exit 1
  fi
  pass "Server is reachable at ${BASE_URL}"
  echo ""

  local total_tests=0 total_pass=0 total_fail=0 total_na=0
  local start_time
  start_time=$(date +%s)

  for route_def in "${ROUTES[@]}"; do
    IFS='|' read -r origin dest origin_type dest_type label target_airlines <<< "$route_def"
    local route_key="${origin}-${dest}"

    # Apply route filter
    if ! in_filter "$route_key" "$ROUTE_FILTER"; then
      continue
    fi

    header "Route: ${label}"
    echo "  Outbound: ${origin} -> ${dest} (${OUTBOUND_DATE})"
    echo "  Return:   ${dest} -> ${origin} (${RETURN_DATE})"
    echo "  Target airlines: ${target_airlines}"
    echo ""

    IFS=',' read -ra airlines <<< "$target_airlines"
    for airline in "${airlines[@]}"; do
      # Apply airline filter
      if ! in_filter "$airline" "$AIRLINE_FILTER"; then
        continue
      fi

      ((total_tests++)) || true
      test_airline_on_route "$origin" "$dest" "$origin_type" "$dest_type" "$label" "$airline"
      echo ""
    done
  done

  local end_time
  end_time=$(date +%s)
  local elapsed=$(( end_time - start_time ))

  # ── Write CSV report ────────────────────────────────────────────────────
  {
    echo "route,airline_code,airline_name,shop,offer_price,order_create,order_retrieve,pnr,notes,debug_dir"
    for row in "${csv_rows[@]+"${csv_rows[@]}"}"; do
      echo "$row"
    done
  } > "$CSV_FILE"

  # ── Count results from CSV rows ─────────────────────────────────────────
  for row in "${csv_rows[@]+"${csv_rows[@]}"}"; do
    # A test fully passes if all executed steps are PASS
    local has_fail=false has_na=false
    if echo "$row" | grep -q "FAIL"; then has_fail=true; fi
    if echo "$row" | grep -q "N/A"; then has_na=true; fi

    if [[ "$has_fail" == "true" ]]; then
      ((total_fail++)) || true
    elif [[ "$has_na" == "true" ]]; then
      ((total_na++)) || true
    else
      ((total_pass++)) || true
    fi
  done

  # ── Write issues summary ─────────────────────────────────────────────────
  {
    echo "Sabre Bookability E2E — Issues Summary"
    echo "Generated: $(date -u +"%Y-%m-%d %H:%M:%S UTC")"
    echo "Mode: ${MODE}"
    echo "Routes: ${OUTBOUND_DATE} / ${RETURN_DATE}"
    echo "========================================"
    echo ""
    if [[ ${#issues[@]} -eq 0 ]]; then
      echo "No issues found."
    else
      local i=1
      for issue in "${issues[@]}"; do
        echo "${i}. ${issue}"
        ((i++)) || true
      done
    fi
  } > "$ISSUES_FILE"

  # ── Print summary ────────────────────────────────────────────────────────
  echo ""
  echo "=================================================================="
  header "RESULTS SUMMARY"
  echo "=================================================================="
  echo ""
  echo "  Tests run       : ${total_tests}"
  echo "  Full pass       : ${total_pass}"
  echo "  Failed          : ${total_fail}"
  echo "  Not available   : ${total_na}"
  echo "  Duration        : ${elapsed}s"
  echo ""
  echo "  CSV report      : ${CSV_FILE}"
  echo "  Issues summary  : ${ISSUES_FILE}"
  echo "  Raw XML         : ${XML_DIR}/"
  echo "  JSON logs       : ${JSON_DIR}/"
  echo ""

  if [[ ${#issues[@]} -gt 0 ]]; then
    header "ISSUES (${#issues[@]}):"
    local i=1
    for issue in "${issues[@]}"; do
      echo "  ${i}. ${issue}"
      ((i++)) || true
    done
    echo ""
  fi

  # Print CSV as table
  header "BOOKABILITY CSV:"
  echo ""
  if command -v column &>/dev/null; then
    cat "$CSV_FILE" | column -t -s','
  else
    cat "$CSV_FILE"
  fi
  echo ""

  echo "=================================================================="
  if [[ "$total_fail" -gt 0 ]]; then
    fail "Some tests failed. Check ${ISSUES_FILE} for details."
    echo "=================================================================="
    exit 1
  else
    pass "All tests passed!"
    echo "=================================================================="
  fi
}

main
