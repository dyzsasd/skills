---
name: travelfusion-api
description: Travelfusion Direct Connect XML API integration for flight shopping, booking, and post-booking management. Use when building or working with Travelfusion API integrations, implementing flight search and booking flows, handling booking modifications or cancellations, processing payment card verification (3DS/SCA), working with Custom Supplier Parameters (CSPs), or any task involving the Travelfusion XML endpoint. Covers air, hotel, car, train, and pre-packaged travel products. Triggers on mentions of Travelfusion, TF API, Direct Connect, StartRouting, CheckRouting, ProcessDetails, ProcessTerms, StartBooking, CheckBooking, GetBookingDetails, or any TF command names.
---

# Travelfusion Direct Connect XML API

## Overview

Travelfusion Direct Connect is an XML-based API (v1.2, November 2025) for searching, booking, and managing travel products (flights, hotels, cars, trains) across 200+ suppliers. All communication is via HTTPS POST to `https://api.travelfusion.com/Xml` with UTF-8 XML payloads.

## Core Workflow

The API follows a sequential command flow. Each step must complete before the next begins.

### Flight Search and Book (Primary Flow)

```
Login -> StartRouting -> CheckRouting (poll) -> ProcessDetails -> ProcessTerms -> StartBooking -> CheckBooking (poll) -> GetBookingDetails
```

1. **Login** — Authenticate, obtain `XmlLoginId` (session token)
2. **StartRouting** — Submit search criteria (origin, destination, dates, travellers, suppliers)
3. **CheckRouting** — Poll for results (`IncrementalResults` MUST be `true`). Returns GroupList with flight options, prices, card charges, luggage charges
4. **ProcessDetails** — Select a specific flight group. Returns booking profile, CSPs, supported cards, fees. Only call when end user selects a flight
5. **ProcessTerms** — Submit traveller details, contact info, billing/card details, CSP answers. Returns authoritative price and `TFBookingReference`
6. **StartBooking** — Initiate booking with `TFBookingReference` and `ExpectedPrice`. On timeout, go directly to CheckBooking — do NOT retry
7. **CheckBooking** — Poll for booking result. Statuses: `Succeeded`, `BookingInProgress`, `Failed`, `Unconfirmed`, `UnconfirmedBySupplier`, `BookingOnHold`
8. **GetBookingDetails** — Retrieve full booking details, ticket numbers, coupon statuses

### Post-Booking Operations

| Operation | Reference |
|-----------|-----------|
| Modify booking (dates, names, seats, luggage, class) | See [post-booking.md](references/post-booking.md) |
| Cancel booking | See [post-booking.md](references/post-booking.md) |
| Check available changes | `ManageBookingAvailabilityPlane` in [post-booking.md](references/post-booking.md) |

### Decision Tree

```
What do you need?
|-- Search for flights -> See references/shopping-flow.md
|-- Book a selected flight -> See references/booking-flow.md
|-- Modify an existing booking -> See references/post-booking.md
|-- Cancel a booking -> See references/post-booking.md (Cancellations section)
|-- Handle card verification (3DS/SCA) -> See references/booking-flow.md (CC Verification)
|-- Handle Booking On Hold -> See references/booking-flow.md (Booking On Hold)
|-- Work with hotel/car/train/prepackaged -> See references/hotels-cars-trains.md
|-- Understand CSP types and handling -> See references/custom-supplier-params.md
|-- Seat selection, luggage, structured features -> See references/ancillaries.md
|-- Payment via tfPay/VCC -> See references/tfpay.md
|-- Online checkin -> See references/checkin.md
|-- Connection setup, login, error codes -> See references/guidelines.md
|-- XML request/response structures -> See references/xml-api-specs.md
|-- Order change notifications -> See references/order-change-notifications.md
```

## Critical Rules

These rules MUST be followed to avoid booking failures and data corruption:

1. **Never retry StartBooking on timeout** — Proceed to CheckBooking; the booking may have succeeded
2. **ProcessTerms price is the ONLY authoritative price** — Never use CheckRouting or ProcessDetails prices as final
3. **IncrementalResults MUST be `true`** in CheckRouting — The API requires it
4. **Never auto-submit ProcessDetails** for multiple flights — Only when end user manually selects
5. **Never submit multiple ProcessTerms** for the same session unless a `DataValidationFailure` was returned
6. **Never cache card charges** — They vary per booking
7. **Never assume currency** — Prices can be in any currency at any stage
8. **Never use MaxCacheDataAgeSeconds** without written TF permission
9. **GetAirlinesData** — Call only once/day at off-peak (23:00-06:00 GMT)
10. **GetSuppliersTravellerInfo** — Only once per 24 hours
11. **GetBranchSupplierList** — Only every 10 minutes

## Deprecated Commands (Do Not Use)

| Deprecated | Replacement |
|------------|-------------|
| `GetExtraServiceCharge` / `CalculateExtraServiceCharge` | Use `FeesList` from ProcessDetails |
| `StartRoutingHotel` / `CheckRoutingHotel` | Use Travelfusion FAST API for hotels |
| `NumberOfBags` CSP | Use `LuggageOptions` CSP |
| `BaggageWeight` CSP | Use `LuggageOptions` CSP |
| `CardChargeList` | Use `CardTypeChargeList` |
| `GetSupplierRoutes` | Use `ListSupplierRoutes` |

## Reference Files

| File | Contents | When to Read |
|------|----------|-------------|
| [shopping-flow.md](references/shopping-flow.md) | StartRouting, CheckRouting, ProcessDetails, ProcessTerms — all request/response fields, incremental results, multi-bound/open-jaw, alternative fares, cached data | Implementing flight search |
| [booking-flow.md](references/booking-flow.md) | StartBooking, CheckBooking, GetBookingDetails, Booking On Hold, CC Verification (Redirect and SCA/3DS), booking statuses | Implementing booking, payment, card verification |
| [post-booking.md](references/post-booking.md) | ManageBookingAvailability, Booking Changes API, Manage Booking API, Cancellations, Split-PNR cancellation | Modifying or cancelling bookings |
| [xml-api-specs.md](references/xml-api-specs.md) | Complete XML request/response structures for all commands | Building XML payloads or parsing responses |
| [custom-supplier-params.md](references/custom-supplier-params.md) | All 7 CSP types (text, boolean, formatted_text, value_select, multi_select, custom, notice), mandatory/optional/generic params | Handling supplier-specific parameters |
| [guidelines.md](references/guidelines.md) | Connection setup, endpoint, headers, timeouts, Login handling, password expiry, error codes, route lists, incremental updates | API setup, authentication, error handling |
| [ancillaries.md](references/ancillaries.md) | Seat selection, luggage options, structured features (16 types), alternative fares, compressed segments | Adding seats, bags, extras to bookings |
| [hotels-cars-trains.md](references/hotels-cars-trains.md) | Hotel Booking API (8 commands), Car Search, PrePackaged, Trains, Hotel Export | Non-flight travel products |
| [tfpay.md](references/tfpay.md) | tfPay Deposit/Credit, tfMerchant, tfVPay VCC (CreatePrepayVirtualCard, CancelPrepayVirtualCard) | Payment processing via Travelfusion |
| [checkin.md](references/checkin.md) | TF Online Checkin API (7 commands, 6 statuses) | Automated online checkin |
| [order-change-notifications.md](references/order-change-notifications.md) | TF Order Change Notification API, webhook setup, event types | Receiving booking change notifications |
