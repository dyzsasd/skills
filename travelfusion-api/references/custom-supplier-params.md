# Custom Supplier Parameters (CSPs) Reference

Custom Supplier Parameters are dynamic key-value pairs that suppliers require at various stages of the booking flow. They appear in `RequiredParameterList` in API responses and are submitted via `CustomSupplierParameterList` in requests.

---

## CSP Structure

### In Responses (RequiredParameterList)

```xml
<RequiredParameterList>
  <RequiredParameter>
    <Name>DateOfBirth</Name>
    <Type>formatted_text</Type>
    <DisplayText>Date of Birth (dd/mm/yyyy)</DisplayText>
    <PerPassenger>true</PerPassenger>
    <IsOptional>false</IsOptional>
    <IsSometimesRequired>false</IsSometimesRequired>
  </RequiredParameter>
</RequiredParameterList>
```

| Field | Description |
|-------|-------------|
| `Name` | Parameter identifier — use as-is in submissions |
| `Type` | One of 7 types (see below) |
| `DisplayText` | Human-readable label / format hint |
| `PerPassenger` | `true` = submit per traveller in TravellerList; `false` = booking-level |
| `IsOptional` | `true` = can be omitted |
| `IsSometimesRequired` | `true` = conditionally required depending on other selections |

### In Requests (CustomSupplierParameterList)

**Booking-level CSPs** (PerPassenger=false):

```xml
<BookingProfile>
  <CustomSupplierParameterList>
    <CustomSupplierParameter>
      <Name>EndUserIPAddress</Name>
      <Value>192.168.1.1</Value>
    </CustomSupplierParameter>
    <CustomSupplierParameter>
      <Name>BookingOnHold</Name>
      <Value>y</Value>
    </CustomSupplierParameter>
  </CustomSupplierParameterList>
</BookingProfile>
```

**Per-passenger CSPs** (PerPassenger=true):

```xml
<BookingProfile>
  <TravellerList>
    <Traveller>
      <Age>30</Age>
      <Name>...</Name>
      <CustomSupplierParameterList>
        <CustomSupplierParameter>
          <Name>DateOfBirth</Name>
          <Value>15/06/1994</Value>
        </CustomSupplierParameter>
        <CustomSupplierParameter>
          <Name>PassportNumber</Name>
          <Value>AB1234567</Value>
        </CustomSupplierParameter>
      </CustomSupplierParameterList>
    </Traveller>
  </TravellerList>
</BookingProfile>
```

---

## 7 CSP Types

### 1. `text`

Free text input. Display a text box with the `DisplayText` as label.

```xml
<RequiredParameter>
  <Name>FrequentFlyerNumber</Name>
  <Type>text</Type>
  <DisplayText>Frequent Flyer Number</DisplayText>
  <PerPassenger>true</PerPassenger>
  <IsOptional>true</IsOptional>
</RequiredParameter>
```

Submit: the entered text as `<Value>`.

### 2. `boolean`

Yes/No selection. Display as radio buttons with `DisplayText` as label.

```xml
<RequiredParameter>
  <Name>BookingOnHold</Name>
  <Type>boolean</Type>
  <DisplayText>Place booking on hold?</DisplayText>
  <PerPassenger>false</PerPassenger>
  <IsOptional>true</IsOptional>
</RequiredParameter>
```

Submit: `y` or `n`.

### 3. `formatted_text`

Free text with a specific format described in `DisplayText`.

```xml
<RequiredParameter>
  <Name>DateOfBirth</Name>
  <Type>formatted_text</Type>
  <DisplayText>Date of Birth (dd/mm/yyyy)</DisplayText>
  <PerPassenger>true</PerPassenger>
  <IsOptional>false</IsOptional>
</RequiredParameter>
```

Submit: text matching the format in parentheses. Common formats:
- `dd/mm/yyyy` — dates
- 2-letter country code — country/nationality

### 4. `value_select`

Single-select dropdown. Parse `DisplayText` to extract label and options.

**DisplayText format:** `Label:value1(Display 1),value2(Display 2),value3(Display 3)`

- Text before `:` = label
- Text after `:` = comma-separated options
- Each option: `value(display text)` — submit the `value` part

```xml
<RequiredParameter>
  <Name>LuggageOptions</Name>
  <Type>value_select</Type>
  <DisplayText>Luggage:0kg(No luggage),15kg(1 bag 15kg),20kg(1 bag 20kg),23kg(1 bag 23kg)</DisplayText>
  <PerPassenger>true</PerPassenger>
  <IsOptional>true</IsOptional>
</RequiredParameter>
```

User selects "1 bag 20kg" → Submit: `<Value>20kg</Value>`

### 5. `multi_select`

Multi-select version of `value_select`. Same DisplayText parsing rules.

```xml
<RequiredParameter>
  <Name>SpecialAssistance</Name>
  <Type>multi_select</Type>
  <DisplayText>Special Assistance:WCHC(Wheelchair - Cabin),BLND(Blind),DEAF(Deaf)</DisplayText>
  <PerPassenger>true</PerPassenger>
  <IsOptional>true</IsOptional>
</RequiredParameter>
```

Submit: semicolon-separated selected values.

User selects Wheelchair and Blind → Submit: `<Value>WCHC;BLND</Value>`

### 6. `custom`

Special-function parameters. **Always optional** by default. Ignore unless you specifically handle the named function.

```xml
<RequiredParameter>
  <Name>SeatOptions</Name>
  <Type>custom</Type>
  <DisplayText>...</DisplayText>
  <PerPassenger>true</PerPassenger>
  <IsOptional>true</IsOptional>
</RequiredParameter>
```

Known custom CSPs:
- `SeatOptions` — seat selection (see ancillaries.md for parsing/submission format)

Do NOT attempt to parse or submit unknown `custom` type CSPs.

### 7. `notice`

Data/flags only — **do NOT submit** these as parameters. Each `notice` CSP requires custom handling based on its `Name`.

```xml
<RequiredParameter>
  <Name>TitlesSupported</Name>
  <Type>notice</Type>
  <DisplayText>Mr,Mrs,Miss,Ms,Mstr,Dr</DisplayText>
  <PerPassenger>false</PerPassenger>
  <IsOptional>true</IsOptional>
</RequiredParameter>
```

Known notice CSPs:
- `TitlesSupported` — the `DisplayText` contains comma-separated title values the supplier accepts. Use these for the `<Title>` element in `<Name>`.

---

## Mandatory CSPs

These MUST be submitted regardless of whether they appear in `RequiredParameterList`.

### At StartRouting AND ProcessTerms

| CSP Name | Format | Description |
|----------|--------|-------------|
| `EndUserIPAddress` | IP address string | The end user's IP address |
| `EndUserBrowserAgent` | String | The end user's browser user-agent |
| `RequestOrigin` | domain+market | Originating domain and market identifier |
| `PointOfSale` | 2-letter ISO code | Country of sale (at StartRouting, or ProcessTerms if unavailable earlier) |

### At ProcessTerms Only

| CSP Name | Format | Description |
|----------|--------|-------------|
| `UserData` | `email,phone,nameOnCard` | Comma-separated: email address, phone number, name on payment card |

---

## Common CSPs

### Identity & Travel Documents (PerPassenger=true)

| Name | Type | Format | Notes |
|------|------|--------|-------|
| `DateOfBirth` | formatted_text | dd/mm/yyyy | |
| `PassportNumber` | text | — | |
| `PassportExpiryDate` | formatted_text | dd/mm/yyyy | |
| `PassportCountryOfIssue` | formatted_text | 2-letter country code | |
| `Nationality` | formatted_text | 2-letter country code | |
| `FrequentFlyerNumber` | text | — | Optional |

### Agent Credentials (PerPassenger=false)

| Name | Type | Notes |
|------|------|-------|
| `AgentLogin` | text | Agent account username |
| `AgentPassword` | text | Agent account password |
| `AgentIATANumber` | text | Agent IATA number |
| `AgentIdentifier` | text | Agent identifier |
| `UserLogin` | text | User login (if separate from agent) |
| `UserPassword` | text | User password |

### Agency & Payment (PerPassenger=false)

| Name | Type | Notes |
|------|------|-------|
| `AgencyInvoiceReference` | text | Agency invoice reference |
| `AgencyPaymentPassword` | text | Agency payment password |

### Fare Control (PerPassenger=false)

| Name | Type | Notes |
|------|------|-------|
| `SpecifiedFareBasisCodeOutward` | text | Force specific fare basis code (outward) |
| `SpecifiedFareBasisCodeReturn` | text | Force specific fare basis code (return) |
| `SpecifiedRBDCodeOutward` | text | Force specific RBD code (outward) |
| `SpecifiedRBDCodeReturn` | text | Force specific RBD code (return) |
| `VoucherCode` | text | Promotional voucher code |

### Contact Info (PerPassenger=false)

| Name | Type | Notes |
|------|------|-------|
| `ContactEmail` | text | Contact email address |
| `ContactPhone` | text | Contact phone number |

### Device & Session Info (PerPassenger=false)

| Name | Type | Notes |
|------|------|-------|
| `EndUserDeviceMACAddress` | text | Optional, end user's device MAC address |

---

## Feature-Enabling CSPs

These CSPs activate optional features when submitted. They may not appear in `RequiredParameterList`.

| Name | Submit Value | When | Effect |
|------|-------------|------|--------|
| `IncludeAlternativeFares` | `y` | ProcessDetails | Returns branded/alternative fare options |
| `IncludeStructuredFeatures` | `y` | ProcessDetails | Returns structured feature data for fare comparison |
| `UseNewCardChargesFormat` | `true` | StartRouting | Returns `CardTypeChargeList` instead of deprecated `CardChargeList` |
| `BookingOnHold` | `y` | ProcessTerms/StartBooking | Places booking on hold instead of confirming |
| `IsBookingForCommit` | `true` | ProcessTerms | Commit preview for on-hold bookings |

---

## SCA / 3D Secure CSPs

Submitted in **StartBooking** request for Strong Customer Authentication.

### 3DS 2.0

| Name | Description |
|------|-------------|
| `SCAAResTransStatus` | Authentication result transaction status |
| `SCAAv` | Authentication value (CAVV) |
| `SCACResTransStatus` | Challenge result transaction status |
| `SCADSTransID` | Directory Server Transaction ID |
| `SCAThreeDSServerTransID` | 3DS Server Transaction ID |
| `SCAECI` | Electronic Commerce Indicator |
| `SCAMessageVersion` | 3DS message version (e.g., `2.1.0`, `2.2.0`) |

### 3DS 1.0

| Name | Description |
|------|-------------|
| `SCAAResTransStatus` | Authentication result transaction status |
| `SCAAv` | Authentication value (CAVV) |
| `SCAXID` | Transaction identifier (XID) |
| `SCAECI` | Electronic Commerce Indicator |
| `SCAMessageVersion` | 3DS message version (`1.0.2`) |
| `SCACAVVAlgorithm` | CAVV algorithm identifier |

### SCA Exemption

| Name | Description |
|------|-------------|
| `SCACorporateExempt` | Submit for genuine corporate card SCA exemption |

**Note:** SCA CSPs are submitted at **StartBooking** stage, not at ProcessTerms.

---

## Special Function CSPs

These CSPs are NOT returned in `RequiredParameterList`. They are submitted directly when needed and may require TF permission.

### MaxCacheDataAgeSeconds

```xml
<CustomSupplierParameter>
  <Name>MaxCacheDataAgeSeconds</Name>
  <Value>300</Value>
</CustomSupplierParameter>
```

- Integer value, maximum age of cached data in seconds
- **Requires written permission from Travelfusion**
- Submit in StartRouting to control cache freshness
- If cached data is older than this value, a fresh search is triggered

### Language

```xml
<CustomSupplierParameter>
  <Name>Language</Name>
  <Value>GB-EN</Value>
</CustomSupplierParameter>
```

- Locale code format (e.g., `GB-EN`, `FR-FR`, `DE-DE`)
- Affects language of supplier-provided text in responses

### AirPlus Fields

For AirPlus corporate payment:

| Name | Description |
|------|-------------|
| `AirPlusAccountingUnit` | AirPlus accounting unit |
| `AirPlusOrderIdentifier` | AirPlus order identifier |
| `AirPlusProjectNumber` | AirPlus project number |
| `AirPlusCostCenter` | AirPlus cost center |
| `AirPlusAction` | AirPlus action code |

---

## CSP Submission Stages

CSPs can be submitted at different stages. Here's when each stage accepts CSPs:

| Stage | BookingProfile Location | Notes |
|-------|------------------------|-------|
| **StartRouting** | Request-level `BookingProfile` | Mandatory CSPs + CSPs that affect search results |
| **ProcessDetails** | Request-level `BookingProfile` | Feature-enabling CSPs (IncludeAlternativeFares, etc.) |
| **ProcessTerms** | Request-level `BookingProfile` | All required CSPs from ProcessDetails response + traveller details + billing |
| **StartBooking** | Request-level `BookingProfile` | SCA/3DS CSPs, BookingOnHold |

### Per-Passenger CSPs in ProcessTerms

When `PerPassenger` is `true`, the CSP goes inside each `<Traveller>` element:

```xml
<BookingProfile>
  <TravellerList>
    <Traveller>
      <Age>30</Age>
      <Name>...</Name>
      <CustomSupplierParameterList>
        <CustomSupplierParameter>
          <Name>DateOfBirth</Name>
          <Value>15/06/1994</Value>
        </CustomSupplierParameter>
      </CustomSupplierParameterList>
    </Traveller>
  </TravellerList>
  <!-- Booking-level CSPs go here -->
  <CustomSupplierParameterList>
    <CustomSupplierParameter>
      <Name>EndUserIPAddress</Name>
      <Value>192.168.1.1</Value>
    </CustomSupplierParameter>
  </CustomSupplierParameterList>
</BookingProfile>
```

---

## Handling CSP Errors

If a CSP value is invalid, the API returns a `DataValidationFailure` error. The error response typically includes:
- Which parameter failed validation
- Expected format or allowed values

**Recovery:** Correct the invalid CSP value and resubmit the request. This is the only case where resubmitting ProcessTerms for the same session is acceptable.

---

## Deprecated CSPs

| Name | Replacement |
|------|-------------|
| `NumberOfBags` | Use `LuggageOptions` / `OutwardLuggageOptions` / `ReturnLuggageOptions` (value_select type) |
| `BaggageWeight` | Use `LuggageOptions` |
