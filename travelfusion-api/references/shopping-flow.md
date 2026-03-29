# Shopping Flow Reference

The shopping flow searches for flights and retrieves pricing/availability. It consists of four sequential commands:

```
StartRouting → CheckRouting (poll) → ProcessDetails → ProcessTerms
```

**Key rules:**
- `IncrementalResults` MUST be `true`
- Poll CheckRouting with ≥2 second delay between calls
- ProcessTerms price is the ONLY authoritative price
- Do NOT auto-submit ProcessDetails for multiple flights — only on explicit user selection
- Do NOT cache card charges — they vary per booking

---

## 1. StartRouting

Initiates a search. Returns a `RoutingId` used in all subsequent calls.

### Request Elements

| Element | Required | Description |
|---------|----------|-------------|
| `Mode` | Yes | Always `plane` for flights |
| `ProductType` | No | Default `scheduledflights`. Also: `charterflights`, `lowcostflights` |
| `IncrementalResults` | **Yes** | MUST be `true` |
| `Timeout` | No | Recommended: 4s initial, retry at 15s if no RoutingId |

### Origin / Destination

```xml
<Origin>
  <Descriptor Type="airportcode">LHR</Descriptor>
</Origin>
<Destination>
  <Descriptor Type="citycode">PAR</Descriptor>
</Destination>
```

**Descriptor Type values:**

| Type | Description |
|------|-------------|
| `airportcode` | IATA 3-letter airport code |
| `citycode` | IATA 3-letter city code (searches all airports in city) |
| `airportgroup` | TF-defined group of airports (NOT available with AdditionalTripList) |
| `auto` | TF auto-resolves the code |
| `locationid` | TF location ID from ResolveLocation |
| `coordinate` | Lat/Lon format: `51.4775:-0.4614` |
| `trainstationcode` | Train station code (for train searches) |

Optional sub-elements:
- `ResolutionTypeList` — restrict which location types to resolve to (e.g., `<ResolutionType>Airport</ResolutionType>`)
- `Radius` — search radius in km for coordinate/city (ignored with AdditionalTripList)

### Dates

```xml
<OutwardDates>
  <DateOfSearch>15/03/2026-00:00</DateOfSearch>
  <DepartDateFilter>
    <DiscardBefore>15/03/2026-06:00</DiscardBefore>
    <DiscardAfter>15/03/2026-23:59</DiscardAfter>
  </DepartDateFilter>
  <ArriveDateFilter>
    <DiscardBefore>15/03/2026-08:00</DiscardBefore>
    <DiscardAfter>16/03/2026-12:00</DiscardAfter>
  </ArriveDateFilter>
</OutwardDates>
```

- `DateOfSearch` — format: `dd/mm/yyyy-hh:mm`
- `DepartDateFilter` / `ArriveDateFilter` — optional filters to narrow results
- `ReturnDates` — same structure, omit for one-way

### Travellers

```xml
<TravellerList>
  <Traveller>
    <Age>30</Age>
  </Traveller>
  <Traveller>
    <Age>8</Age>
  </Traveller>
</TravellerList>
```

Age determines adult/child/infant pricing. Each traveller listed individually.

### Travel Class

```xml
<TravelClass>Economy Without Restrictions</TravelClass>
```

| Value | Index |
|-------|-------|
| Economy With Restrictions | 0 |
| Economy Without Restrictions | 1 |
| Economy Premium | 2 |
| Business | 3 |
| First | 4 |

### Supplier Filtering

```xml
<SupplierList>
  <SupplierFilter Type="select">
    <Supplier>ryanair</Supplier>
    <Supplier>easyjet</Supplier>
  </SupplierFilter>
</SupplierList>
```

- `Type`: `select` (include only these) or `reject` (exclude these)
- `AllowPartial`: if `true`, partial matches allowed

**RealOperatorFilter** — filter by actual operating airline:

```xml
<RealOperatorFilter Type="select">
  <OperatorList>
    <Operator>BA</Operator>
  </OperatorList>
</RealOperatorFilter>
```

**VendingOperatorFilter** — filter by selling/vending airline (same structure).

### Charge Display Options

| Element | Effect |
|---------|--------|
| `ShowCardCharges` | Include card surcharges in results |
| `ShowLuggageCharges` | Include luggage fees |
| `ShowCheckInCharges` | Include check-in fees |
| `ShowSpeedyBoardingCharges` | Include speedy boarding fees |
| `NumberOfBags` | Number of bags for price calculation |
| `MinimumCardChargeTypeList` | Request cheapest card charge per type |
| `UseNewCardChargesFormat` CSP | Use `CardTypeChargeList` instead of deprecated `CardChargeList` |

### MaxChanges / MaxHops

```xml
<MaxChanges>1</MaxChanges>
<MaxHops>3</MaxHops>
```

- `MaxChanges` — maximum number of stops/connections per leg
- `MaxHops` — maximum total flight segments per leg
- With `AdditionalTripList`: both apply to the **entire itinerary**, not per-leg

### BookingProfile (Optional at StartRouting)

```xml
<BookingProfile>
  <CustomSupplierParameterList>
    <CustomSupplierParameter>
      <Name>EndUserIPAddress</Name>
      <Value>192.168.1.1</Value>
    </CustomSupplierParameter>
  </CustomSupplierParameterList>
</BookingProfile>
```

CSPs submitted here can affect search results. Mandatory CSPs at StartRouting:
- `EndUserIPAddress`
- `EndUserBrowserAgent`
- `RequestOrigin` (domain + market)
- `PointOfSale` (2-letter ISO code)

### Multi-bound / Open-jaw (AdditionalTripList)

For multi-city itineraries (up to 6 bounds). Currently only `britishairways` supports this.

```xml
<AdditionalTripList>
  <AdditionalTrip>
    <Origin>
      <Descriptor Type="airportcode">CDG</Descriptor>
    </Origin>
    <Destination>
      <Descriptor Type="airportcode">FCO</Descriptor>
    </Destination>
    <Dates>
      <DateOfSearch>20/03/2026-00:00</DateOfSearch>
    </Dates>
  </AdditionalTrip>
</AdditionalTripList>
```

**Constraints:**
- Descriptor Type CANNOT be `airportgroup`
- `Radius` is ignored
- `MaxChanges` / `MaxHops` apply to entire itinerary
- All segments returned in a single `Outward` element (no separate Return)
- Standard Origin/Destination/OutwardDates = first bound; AdditionalTripList = subsequent bounds

### Booking Change (Rebooking)

To search for change options on an existing booking:

```xml
<BookingChange>
  <TFBookingReference>TF123456</TFBookingReference>
  <ChangeAttributeList>
    <ChangeAttribute>ChangeOutwardDate</ChangeAttribute>
    <ChangeAttribute>ChangeReturnDate</ChangeAttribute>
  </ChangeAttributeList>
</BookingChange>
```

Valid ChangeAttribute values: `ChangeOutwardDate`, `ChangeReturnDate`, `ChangeOrigin`, `ChangeDestination`

### PerformSearch

Optional, default `true`. If `false`, StartRouting validates parameters and returns routers without initiating actual search.

### Response

```xml
<StartRoutingResponse>
  <RoutingId>abc123</RoutingId>
  <RouterList>
    <Router>
      <Supplier>ryanair</Supplier>
      <LogoNameSuffix>ryanair</LogoNameSuffix>
      <RequestedLocations>...</RequestedLocations>
      <RequiredParameterList>...</RequiredParameterList>
      <Complete>false</Complete>
    </Router>
  </RouterList>
</StartRoutingResponse>
```

- `RoutingId` — used in all subsequent calls
- `RouterList` — suppliers being searched, with their `Complete` status
- `RequiredParameterList` — CSPs that may be needed (see custom-supplier-params.md)

---

## 2. CheckRouting (Polling)

### Request

```xml
<CheckRoutingRequest>
  <RoutingId>abc123</RoutingId>
</CheckRoutingRequest>
```

### Polling Pattern

1. Call CheckRouting after StartRouting returns
2. Wait **≥2 seconds** between polls
3. Each router returns results **once** — subsequent polls return new results only
4. Continue polling until all routers have `<Complete>true</Complete>`
5. Accumulate results client-side across all polls

### Response Structure

```xml
<CheckRoutingResponse>
  <RouterList>
    <Router>
      <Supplier>ryanair</Supplier>
      <Vendor>ryanair</Vendor>
      <Complete>true</Complete>
      <RequestedLocations>...</RequestedLocations>
      <RequiredParameterList>...</RequiredParameterList>
      <GroupList>
        <Group>
          <OutwardList>
            <Outward>...</Outward>
          </OutwardList>
          <ReturnList>
            <Return>...</Return>
          </ReturnList>
          <DisallowedPairingList>...</DisallowedPairingList>
        </Group>
      </GroupList>
      <Summary>...</Summary>
    </Router>
  </RouterList>
</CheckRoutingResponse>
```

### Outward / Return Leg

```xml
<Outward>
  <Id>outward_id_1</Id>
  <Index>0</Index>
  <CacheInfo>
    <CacheDataAgeSeconds>120</CacheDataAgeSeconds>
  </CacheInfo>
  <Price>
    <Amount>89.99</Amount>
    <Currency>GBP</Currency>
    <AmountWithoutTax>75.00</AmountWithoutTax>
    <PriceIncludesTax>true</PriceIncludesTax>
    <TaxIsEstimated>false</TaxIsEstimated>
    <TaxItemList>
      <TaxItem>
        <Name>Airport Tax</Name>
        <Amount>14.99</Amount>
        <Currency>GBP</Currency>
      </TaxItem>
    </TaxItemList>
    <PassengerPriceList>...</PassengerPriceList>
  </Price>
  <PriceWithLuggage>
    <Amount>109.99</Amount>
    <Currency>GBP</Currency>
  </PriceWithLuggage>
  <Duration>02:30</Duration>
  <SeatsRemaining>4</SeatsRemaining>
  <SegmentList>
    <Segment>...</Segment>
  </SegmentList>
  <StopList>...</StopList>
  <CompressedSegmentList>...</CompressedSegmentList>
</Outward>
```

**Price element details:**
- `Amount` — total price
- `Currency` — can be ANY currency, do NOT assume
- `AmountWithoutTax` — base fare
- `PriceIncludesTax` — whether Amount includes tax
- `TaxIsEstimated` — tax may change at booking
- `TaxItemList` — breakdown of individual taxes
- `PassengerPriceList` — per-passenger pricing

### Segment

```xml
<Segment>
  <Origin Type="Airport" Code="LHR" Terminal="5" SupplierDisplayName="London Heathrow"/>
  <Destination Type="Airport" Code="CDG" Terminal="2E" SupplierDisplayName="Paris CDG"/>
  <DepartDate>15/03/2026-08:30</DepartDate>
  <ArriveDate>15/03/2026-11:00</ArriveDate>
  <Duration>01:30</Duration>
  <TFOperator>BA</TFOperator>
  <TFVendingOperator>BA</TFVendingOperator>
  <Operator>
    <Name>British Airways</Name>
    <Code>BA</Code>
  </Operator>
  <VendingOperator>
    <Name>British Airways</Name>
    <Code>BA</Code>
  </VendingOperator>
  <FlightId>
    <Code>BA</Code>
    <Number>304</Number>
  </FlightId>
  <TravelClass>
    <TfClass>Economy Without Restrictions</TfClass>
    <SupplierClass>Y</SupplierClass>
    <SupplierFareBasisCode>YOWGB</SupplierFareBasisCode>
    <SupplierRBDCode>Y</SupplierRBDCode>
  </TravelClass>
  <AircraftType>A320</AircraftType>
  <SupplierInfoList>...</SupplierInfoList>
  <StopList>...</StopList>
  <SegmentMayEndWithAStop>false</SegmentMayEndWithAStop>
</Segment>
```

**MCT (Minimum Connection Time) attributes** on Segment:
- `mctViolated` — `true` if connection time is below minimum
- `mctInferred` — `true` if MCT was inferred (not from official data)
- `mctMinutes` — the MCT value in minutes

### Card Charges (CardTypeChargeList)

Three charge models (use `UseNewCardChargesFormat` CSP to get this format):

**1. Fixed Amount:**
```xml
<CardTypeCharge>
  <CardType>Visa Credit</CardType>
  <CardCharge>
    <Amount>2.50</Amount>
    <Currency>GBP</Currency>
  </CardCharge>
</CardTypeCharge>
```

**2. Percentage:**
```xml
<CardTypeCharge>
  <CardType>MasterCard</CardType>
  <CardChargePercentage>1.5</CardChargePercentage>
</CardTypeCharge>
```

**3. Compound (Matrix):**
```xml
<CardTypeCharge>
  <CardType>Visa Debit</CardType>
  <CardCharge>
    <Matrix>0+0=2.50,0+1=3.55,1+0=4.00,1+1=5.50</Matrix>
    <Currency>GBP</Currency>
  </CardCharge>
</CardTypeCharge>
```

Matrix format: `adults+children=charge` pairs. Example: `0+0=2.50` means 0 adults + 0 children = £2.50 base.

**Supported card types:** Visa Credit, Visa Delta, Visa Debit, Visa Electron, MasterCard, American Express, Air Plus, Diners Club, Connect, EuroCard, Discover, Maestro, Carte Bleue

### Other Charge Lists

- `LuggageChargeList` — per-bag luggage surcharges
- `CheckInChargeList` — online/airport check-in fees
- `SpeedyBoardingChargeList` — priority boarding fees
- `MinimumCardChargeList` — cheapest card charge per type

### DisallowedPairingList

```xml
<DisallowedPairingList>
  <DisallowedPairing>
    <OutwardId>out_1</OutwardId>
    <ReturnId>ret_3</ReturnId>
  </DisallowedPairing>
</DisallowedPairingList>
```

Certain outward/return combinations cannot be booked together. Check before displaying.

### Compressed Segments

Some suppliers return `CompressedSegmentList` instead of full `SegmentList`. Compressed segments have the same structure but multiple legs may be merged. The full segment details are resolved in ProcessDetails.

### Cached Data

`CacheDataAgeSeconds` in `CacheInfo` indicates how old the cached price data is. Older cached data is less reliable. Currency may differ between cached and live results.

### Summary

```xml
<Summary>
  <Distance>350</Distance>
  <OutwardDate>15/03/2026</OutwardDate>
  <ReturnDate>20/03/2026</ReturnDate>
  <OriginLocation>...</OriginLocation>
  <DestinationLocation>...</DestinationLocation>
  <AirportList>...</AirportList>
  <CityList>...</CityList>
  <StationList>...</StationList>
</Summary>
```

---

## 3. ProcessDetails

Called when the user selects a specific outward (and optionally return) flight. Retrieves full details, supported payment methods, and optional alternative fares.

### Request

```xml
<ProcessDetailsRequest>
  <RoutingId>abc123</RoutingId>
  <OutwardId>outward_id_1</OutwardId>
  <ReturnId>return_id_1</ReturnId>
  <HandoffParametersOnly>false</HandoffParametersOnly>
  <BookingProfile>
    <CustomSupplierParameterList>
      <CustomSupplierParameter>
        <Name>IncludeAlternativeFares</Name>
        <Value>y</Value>
      </CustomSupplierParameter>
      <CustomSupplierParameter>
        <Name>IncludeStructuredFeatures</Name>
        <Value>y</Value>
      </CustomSupplierParameter>
    </CustomSupplierParameterList>
  </BookingProfile>
</ProcessDetailsRequest>
```

- `HandoffParametersOnly` — if `true`, returns only supplier handoff data (for redirect bookings)
- Submit `IncludeAlternativeFares` CSP to get branded/alternative fare options
- Submit `IncludeStructuredFeatures` CSP to get structured feature data

### Response

```xml
<ProcessDetailsResponse>
  <RoutingId>abc123</RoutingId>
  <Router>
    <Supplier>ryanair</Supplier>
    <RequiredParameterList>
      <RequiredParameter>
        <Name>LuggageOptions</Name>
        <Type>value_select</Type>
        <DisplayText>Luggage:0kg(No luggage),15kg(1 bag 15kg),20kg(1 bag 20kg)</DisplayText>
        <PerPassenger>true</PerPassenger>
        <IsOptional>true</IsOptional>
      </RequiredParameter>
    </RequiredParameterList>
    <SupportedCardList>
      <CardType>Visa Credit</CardType>
      <CardType>MasterCard</CardType>
    </SupportedCardList>
    <FeesList>
      <Luggage>...</Luggage>
      <SpeedyBoarding>...</SpeedyBoarding>
      <CheckIn>...</CheckIn>
    </FeesList>
    <SupplierHandoffData>
      <Method>POST</Method>
      <Url>https://supplier.example.com/book</Url>
      <ParameterList>
        <Parameter Name="ref" Value="abc"/>
      </ParameterList>
    </SupplierHandoffData>
    <GroupList>...</GroupList>
  </Router>
</ProcessDetailsResponse>
```

**Key response elements:**
- `RequiredParameterList` — CSPs needed for ProcessTerms (see custom-supplier-params.md)
- `SupportedCardList` — accepted payment card types with charges
- `FeesList` — ancillary fee schedules
- `SupplierHandoffData` — for redirect/handoff bookings (Method, Url, ParameterList)

### Alternative Fares

When `IncludeAlternativeFares` CSP is submitted, response includes:

```xml
<AlternativeFares>
  <GroupList>
    <Group>
      <OutwardList>
        <Outward>
          <Id>alt_outward_1</Id>
          <Price>...</Price>
          <SegmentList>...</SegmentList>
        </Outward>
      </OutwardList>
    </Group>
  </GroupList>
</AlternativeFares>
```

To book an alternative fare: re-submit ProcessDetails with the alternative fare's `OutwardId`/`ReturnId`.

### Structured Features

When `IncludeStructuredFeatures` CSP is submitted, response includes structured feature data describing fare attributes (baggage allowance, refundability, change fees, etc.) in a machine-readable format. See ancillaries.md for details.

**Recommended timeout: 150 seconds**

---

## 4. ProcessTerms

Finalizes the search by submitting traveller details, contact info, and payment method. Returns the **authoritative price**.

### Request

```xml
<ProcessTermsRequest>
  <RoutingId>abc123</RoutingId>
  <OutwardId>outward_id_1</OutwardId>
  <ReturnId>return_id_1</ReturnId>
  <BookingProfile>
    <CustomSupplierParameterList>
      <CustomSupplierParameter>
        <Name>EndUserIPAddress</Name>
        <Value>192.168.1.1</Value>
      </CustomSupplierParameter>
      <CustomSupplierParameter>
        <Name>UserData</Name>
        <Value>user@email.com,+441234567890,John Smith</Value>
      </CustomSupplierParameter>
    </CustomSupplierParameterList>
    <TravellerList>
      <Traveller>
        <Age>30</Age>
        <Name>
          <Title>Mr</Title>
          <NamePartList>
            <NamePart>
              <Type>First</Type>
              <Value>John</Value>
            </NamePart>
            <NamePart>
              <Type>Last</Type>
              <Value>Smith</Value>
            </NamePart>
          </NamePartList>
        </Name>
      </Traveller>
    </TravellerList>
    <ContactDetails>
      <Name>
        <Title>Mr</Title>
        <NamePartList>
          <NamePart><Type>First</Type><Value>John</Value></NamePart>
          <NamePart><Type>Last</Type><Value>Smith</Value></NamePart>
        </NamePartList>
      </Name>
      <Address>
        <Line1>123 Main St</Line1>
        <City>London</City>
        <PostCode>SW1A 1AA</PostCode>
        <CountryCode>GB</CountryCode>
      </Address>
      <Phone>
        <Type>landline</Type>
        <CountryCode>44</CountryCode>
        <AreaCode>20</AreaCode>
        <Number>12345678</Number>
      </Phone>
      <Email>user@email.com</Email>
    </ContactDetails>
    <BillingDetails>
      <Name>...</Name>
      <Address>...</Address>
      <CreditCard>
        <Company>Visa</Company>
        <NameOnCard>John Smith</NameOnCard>
        <Number>4111111111111111</Number>
        <SecurityCode>123</SecurityCode>
        <ExpiryDate>
          <Month>12</Month>
          <Year>2027</Year>
        </ExpiryDate>
        <CardType>Visa Credit</CardType>
      </CreditCard>
    </BillingDetails>
  </BookingProfile>
</ProcessTermsRequest>
```

### Name Format

```xml
<Name>
  <Title>Mr</Title>  <!-- Mr, Mrs, Miss, or supplier-specific via TitlesSupported CSP -->
  <NamePartList>
    <NamePart>
      <Type>First</Type>
      <Value>John</Value>
    </NamePart>
    <NamePart>
      <Type>Last</Type>
      <Value>Smith</Value>
    </NamePart>
  </NamePartList>
</Name>
```

### Address Format

```xml
<Address>
  <Line1>123 Main Street</Line1>
  <Line2>Apt 4B</Line2>
  <City>London</City>
  <County>Greater London</County>
  <PostCode>SW1A 1AA</PostCode>
  <CountryCode>GB</CountryCode>
</Address>
```

### Phone Format

```xml
<Phone>
  <Type>landline</Type>  <!-- or mobile -->
  <CountryCode>44</CountryCode>
  <AreaCode>20</AreaCode>
  <Number>12345678</Number>
</Phone>
```

### CreditCard

```xml
<CreditCard>
  <Company>Visa</Company>
  <NameOnCard>John Smith</NameOnCard>
  <Number>4111111111111111</Number>
  <SecurityCode>123</SecurityCode>
  <ExpiryDate>
    <Month>12</Month>
    <Year>2027</Year>
  </ExpiryDate>
  <StartDate>            <!-- optional, for some UK cards -->
    <Month>01</Month>
    <Year>2020</Year>
  </StartDate>
  <CardType>Visa Credit</CardType>
  <IssueNumber>1</IssueNumber>  <!-- optional -->
</CreditCard>
```

### Mandatory CSPs at ProcessTerms

| CSP | Format | Description |
|-----|--------|-------------|
| `EndUserIPAddress` | IP address | End user's IP |
| `EndUserBrowserAgent` | String | End user's browser user agent |
| `RequestOrigin` | domain+market | Originating domain and market |
| `PointOfSale` | 2-letter ISO | Country of sale |
| `UserData` | email,phone,name | Comma-separated: email, phone, name on card |

### Response

```xml
<ProcessTermsResponse>
  <RoutingId>abc123</RoutingId>
  <TFBookingReference>TF123456</TFBookingReference>
  <Router>
    <Supplier>ryanair</Supplier>
    <GroupList>
      <Group>
        <OutwardList>
          <Outward>
            <Price>
              <Amount>92.50</Amount>  <!-- THIS IS THE AUTHORITATIVE PRICE -->
              <Currency>GBP</Currency>
            </Price>
          </Outward>
        </OutwardList>
      </Group>
    </GroupList>
    <SupplierResponseList>...</SupplierResponseList>
  </Router>
</ProcessTermsResponse>
```

**Critical:** The price in ProcessTerms response is the **ONLY authoritative price**. All previous prices (CheckRouting, ProcessDetails) are indicative only. Display this price to the user for final confirmation before booking.

- `TFBookingReference` — the booking reference used in StartBooking and all post-booking operations
- `SupplierResponseList` — supplier-specific response data

**Recommended timeout: 150 seconds**

### DataValidationFailure

If ProcessTerms returns a `DataValidationFailure`, correct the invalid fields and resubmit. This is the **only** case where resubmitting ProcessTerms for the same session is acceptable.

---

## Incremental Results Polling (GetIncrementalUpdates)

Alternative to CheckRouting polling. Uses long-polling for more efficient result retrieval.

### Request

```xml
<GetIncrementalUpdatesRequest>
  <RoutingId>abc123</RoutingId>
  <PreviousResultId>0</PreviousResultId>
</GetIncrementalUpdatesRequest>
```

- `PreviousResultId` — start at `0`, then use the `ResultId` from the previous response

### Response

```xml
<GetIncrementalUpdatesResponse>
  <RoutingId>abc123</RoutingId>
  <ResultId>5</ResultId>
  <Complete>false</Complete>
  <RouterList>
    <Router>
      <Supplier>ryanair</Supplier>
      <Complete>true</Complete>
      <GroupList>...</GroupList>
    </Router>
  </RouterList>
</GetIncrementalUpdatesResponse>
```

- `ResultId` — pass as `PreviousResultId` in next request
- `Complete` — `true` when all routers finished
- Long-polls: server holds connection until new results available (or timeout)
- More efficient than CheckRouting polling for high-traffic integrations

---

## Recommended Timeouts

| Command | Timeout |
|---------|---------|
| StartRouting | 4s initial, retry at 15s |
| CheckRouting | 7s per poll |
| ProcessDetails | 150s |
| ProcessTerms | 150s |

---

## Flow Diagram

```
1. StartRouting
   ├─ Send search criteria (origin, destination, dates, travellers, class)
   ├─ Include mandatory CSPs (EndUserIPAddress, EndUserBrowserAgent, RequestOrigin, PointOfSale)
   └─ Receive RoutingId + RouterList

2. CheckRouting (poll loop)
   ├─ Send RoutingId
   ├─ Wait ≥2 seconds between polls
   ├─ Accumulate results from each poll
   ├─ Check DisallowedPairingList before displaying combinations
   └─ Continue until all routers Complete=true

3. ProcessDetails (user selects a flight)
   ├─ Send RoutingId + OutwardId + ReturnId
   ├─ Optionally request IncludeAlternativeFares / IncludeStructuredFeatures
   ├─ Receive RequiredParameterList (CSPs needed for booking)
   ├─ Receive SupportedCardList (accepted payment methods)
   └─ Receive SupplierHandoffData (if redirect booking)

4. ProcessTerms (user confirms selection)
   ├─ Send RoutingId + OutwardId + ReturnId + full BookingProfile
   ├─ Include traveller details, contact, billing, payment card
   ├─ Include all mandatory + required CSPs
   ├─ Receive TFBookingReference
   ├─ Receive AUTHORITATIVE price → display to user
   └─ If DataValidationFailure → fix and resubmit

→ Proceed to booking-flow.md (StartBooking → CheckBooking → GetBookingDetails)
```
