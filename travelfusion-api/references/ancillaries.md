# Travelfusion Ancillary Services Reference

This document provides a comprehensive reference for Travelfusion ancillary services, including seat selection, luggage options, structured features, alternative fares, and compressed segments.

## Table of Contents

1. [Seat Selection](#seat-selection)
   - [SeatOptions CSP Format](#seatoptions-csp-format)
   - [Seat Attribute Codes](#seat-attribute-codes)
   - [Presenting Seat Map to Users](#presenting-seat-map-to-users)
   - [Submitting Seat Selection](#submitting-seat-selection)
2. [Luggage Options](#luggage-options)
   - [LuggageChargeList](#luggagechargelist)
   - [LuggageOptions CSP](#luggageoptions-csp)
   - [Luggage Pricing and Bundling](#luggage-pricing-and-bundling)
3. [Structured Features](#structured-features)
   - [Enabling Structured Features](#enabling-structured-features)
   - [Feature Types](#feature-types)
   - [Condition Types](#condition-types)
   - [Dependencies](#dependencies)
   - [Option Amount Formats](#option-amount-formats)
   - [XML Structure](#xml-structure)
4. [Alternative Fares](#alternative-fares)
   - [Enabling Alternative Fares](#enabling-alternative-fares)
   - [Selecting an Alternative Fare](#selecting-an-alternative-fare)
5. [Compressed Segments](#compressed-segments)
   - [Compressed Segment Format](#compressed-segment-format)
   - [Decompression and Interpretation](#decompression-and-interpretation)

---

## Seat Selection

Seat selection is controlled by the `SeatOptions` CustomSupplierParameter (CSP).

### SeatOptions CSP Format

The `SeatOptions` parameter is returned in the `ProcessDetails` response within the `RequiredParameterList`. It is a per-passenger parameter.

**Example XML:**
```xml
<RequiredParameter>
  <Name>SeatOptions</Name>
  <DisplayText>Please Select Seat Options: 5477-1A(W|E|1A@12.00GBP@319),5477-1B(N|E|1A@12.00GBP@319);;5470-22F(W@3.00GBP@319);;</DisplayText>
  <PerPassenger>true</PerPassenger>
  <IsOptional>true</IsOptional>
</RequiredParameter>
```

The `DisplayText` contains seat options for all segments of the journey, separated by `;`. Within each segment, individual seat options are separated by `,`.

**Seat Option Format:** `flight_number-seat_number(attributes@price@aircraft_type)`
- **flight_number**: The number of the flight segment.
- **seat_number**: The alphanumeric seat identifier (e.g., 1A).
- **attributes**: Pipe-separated seat attribute codes (e.g., `W|E|1A`).
- **price**: Optional. Formatted as `@amountCurrency` (e.g., `@12.00GBP`).
- **aircraft_type**: Optional. Formatted as `@code` (e.g., `@319`).

### Seat Attribute Codes

| Code | Description |
| :--- | :--- |
| W | Window seat |
| N | Regular seat (middle) |
| A | Aisle seat |
| C | Centre section seat |
| 1A | Seat not allowed for infant or passenger with infant |
| 1I | Seat is not suitable for infant |
| IE | Seat is not suitable for a child |
| 16+ | Seat for passenger aged sixteen or older |
| +Age | Seat for travellers aged at the specified value or older |
| B | Seat with bassinet facility |
| H | Seat with facilities for handicapped passenger |
| K | Bulkhead seat |
| PS | Preferred seat |
| F | Added seat |
| G | Comfort seat |
| E | Exit row |
| EL | Extra legroom |
| Q | Quiet zone |
| UF | Up front |
| UP | Seat is on upper deck |
| WG | Seat is over wing |
| FR | Front row |
| FC | Front cabin |
| AC | Aft cabin |
| CC | Centre cabin |
| L3R | Last three rows |
| L4R | Last four rows |
| O | Premium block seat |
| BD | Bed seat, adjusts to lie flat or nearly-flat |
| EP | Enhanced privacy (suite or room) |
| T | Unavailable seat, cannot be selected |
| CL | No seat: closet |
| D | No seat: exit door |
| EX | No seat: emergency exit |
| GN | No seat: galley |
| LA | No seat: lavatory |
| ST | No seat: stairs |
| NS | Not seat: general |

### Presenting Seat Map to Users

Parse the `DisplayText` to extract seat options for each segment. Segments with no seat options are represented by an empty string between semicolons (`;;`). Positions that are not selectable (e.g., closets, lavatories) are included in the data with their respective codes (e.g., `CL`, `LA`).

### Submitting Seat Selection

Submit the selected seats in the `ProcessTerms` request within the `BookingProfile`.

**Format:** `flight_number-seat_number` for each segment, separated by `;`.
- Specify a selection for every segment.
- Use an empty string if no seat is selected or no options were provided for a segment.

**Example XML:**
```xml
<CustomSupplierParameter>
  <Name>SeatOptions</Name>
  <Value>5477-1A;;;4550-29F;;</Value>
</CustomSupplierParameter>
```

---

## Luggage Options

Travelfusion uses a structured luggage framework that replaces the deprecated `NumberOfBags` and `BaggageWeight` parameters.

### LuggageChargeList

The `LuggageChargeList` is returned in the `CheckRouting` response when `ShowLuggageCharges` is set to `true` in the `StartRouting` request. It is intended for display purposes.

**XML Structure:**
```xml
<LuggageChargeList>
  <LuggageCharge>
    <ItemList>
      <Item>
        <Quantity>1</Quantity>
        <Weight>15 Kg</Weight>
        <Amount>25.00</Amount>
        <Currency>EUR</Currency>
      </Item>
    </ItemList>
  </LuggageCharge>
</LuggageChargeList>
```

### LuggageOptions CSP

The actual selection of luggage must be handled via the `LuggageOptions`, `OutwardLuggageOptions`, or `ReturnLuggageOptions` CSPs returned in the `ProcessDetails` response.

- **Type**: `value_select`
- **Included Luggage**: A zero-cost option indicates that luggage is included in the fare.
- **No Luggage**: Absence of these CSPs indicates no inclusive luggage allowance.

### Luggage Pricing and Bundling

- **PriceWithLuggage**: Found in `CheckRouting` response. Provides a bundled price including flight fare, requested luggage, and applicable card charges.
- **Submission**: Submit the chosen option value in the `ProcessTerms` request, even for free/included options.

---

## Structured Features

Structured Features provide a comprehensive framework for displaying airline-supported features and their conditions.

### Enabling Structured Features

Submit `IncludeStructuredFeatures` with value `y` in the `StartRouting` request.

### Feature Types

1. **Cancellation**: Rules for cancelling the booking.
2. **FlightChange**: Rules for changing flight dates or times.
3. **NameChange**: Rules for changing passenger names.
4. **HoldBag**: Checked baggage options.
5. **Seat**: Seat selection features.
6. **SmallCabinBag**: Small carry-on bag rules.
7. **LargeCabinBag**: Large carry-on bag rules.
8. **SpeedyBoarding**: Priority boarding options.
9. **Meal**: In-flight meal options.
10. **PriorityLane**: Fast-track security access.
11. **LoungeAccess**: Airport lounge access.
12. **NoShowPenalty**: Penalties for not showing up for a flight.
13. **FrequentFlyer**: Frequent flyer program details.
14. **PriorityCheckIn**: Priority check-in services.
15. **CheckIn**: General check-in options (Web vs. Airport).
16. **Product**: Miscellaneous airline products (e.g., name correction).

### Condition Types

| Type | Description |
| :--- | :--- |
| Provision | `Bundled` (included) or `Conditional`. |
| Channel | `Online`, `Airport`, `CallCentre`. |
| ChargeModel | `PerBooking`, `PerPassenger`, `PerLeg`, `PerSegment`. |
| TravellerType | `ADT`, `YTH`, `CHD`, `INF`, `SRC`, `STU`. |
| SupplierClass | The specific fare class (e.g., Light, Inclusive). |
| OperatorCode | IATA code of the carrier. |
| ChangeScale | `Minor` or `Substantial`. |
| Direction | `Outbound` or `Inbound`. |
| MaxTimeBeforeDeparture | Maximum minutes before departure to use the feature. |
| MinTimeBeforeDeparture | Minimum minutes before departure to use the feature. |
| MaxTimeAfterDeparture | Maximum minutes after departure to use the feature. |
| MinTimeAfterDeparture | Minimum minutes after departure to use the feature. |
| MaxTimeAfterBooking | Maximum minutes after booking creation. |
| MinTimeAfterBooking | Minimum minutes after booking creation. |
| Phase | `PreBooking` or `PostBooking`. |
| RouteType | `Domestic` or `International`. |
| Quantity / MaxQuantity | Number of items allowed. |
| Weight / MaxWeight | Weight limits in Kg. |
| Dimensions | Size limits (e.g., 45 x 36 x 20 cm). |
| Requires / Includes / Conflicts | Dependencies on other option IDs. |
| RefundPaymentChannel | `OriginalPayment`, `Credit`, `Miles`, `Cash`. |

### Dependencies

Features may depend on external factors:
- `TimeOfChange` / `TimeOfDeparture`
- `DateOfTravel` / `PeriodOfTravel` (Peak/Non-peak)
- `Phase` / `Channel`
- `Route` / `CabinSection`

### Option Amount Formats

- **Value**: Specific amount (e.g., `Value="35.50"`).
- **MinValue / MaxValue**: Price range.
- **Percentage**: Fee as a percentage of the fare.
- **IncursCharge="Y"**: Chargeable but amount not specified.
- **Usable="N"**: Feature not allowed for this fare.
- **Value="0.00" + Provision="Bundled"**: Included in the fare.

### XML Structure

```xml
<Features>
  <Feature Type="Cancellation">
    <Option Id="0" Currency="EUR" Value="0.00">
      <Condition Type="Provision" Value="Bundled" />
      <Condition Type="ChargeModel" Value="PerBooking" />
    </Option>
  </Feature>
</Features>
```

---

## Alternative Fares

Alternative fares (branded fares) allow up-selling different fare levels for the same flights.

### Enabling Alternative Fares

Submit `IncludeAlternativeFares` with value `y` in the `StartRouting` or `ProcessDetails` request.

### Selecting an Alternative Fare

1. **Identify Fares**: Alternative fares appear in the `AlternativeFares` element of the `ProcessDetails` response.
2. **Compare Prices**: Each fare is contained in a `Group` within a `GroupList`.
3. **Select**: Submit a new `ProcessDetails` request using the flight IDs associated with the selected alternative fare.
4. **Proceed**: Continue to the `ProcessTerms` stage.

---

## Compressed Segments

Compressed segments reduce XML response size by representing flight data in a compact string format.

### Compressed Segment Format

A comma-separated string containing segment details:
`origin,destination,depart,arrival,vending_op,op,flight_code,flight_num,class_code,[STOPS],supplier_class,ac_name,ac_code,duration`

**Travel Class Codes:**
- `0`: Economy With Restrictions
- `1`: Economy Without Restrictions
- `2`: Economy Premium
- `3`: Business
- `4`: First

**Stops List Format:**
`{stop_code,stop_arrival,stop_depart,stop_duration}` (Multiple stops separated by commas within `[]`).

### Decompression and Interpretation

- **Activation**: Requires configuration or submitting `UseCompressedSegments` (contact Travelfusion to activate).
- **Element**: Appears as `CompressedSegment` within `CompressedSegmentList`.
- **Handling**: Applications must be able to ignore extra fields added to the end of the string. Empty values appear as empty strings between commas.

**Example:**
`<CompressedSegment>DEL,MAA,18/12/2014-06:35,18/12/2014-09:25,SG1,SG1,SG301,301,0,[],Flex,,,150</CompressedSegment>`
