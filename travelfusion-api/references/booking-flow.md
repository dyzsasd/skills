# Travelfusion Booking Flow Reference

This document provides a comprehensive reference for the Travelfusion booking flow, including starting a booking, polling for status, handling card verification, and managing bookings on hold.

## Table of Contents

1. [StartBooking](#startbooking)
2. [CheckBooking](#checkbooking)
3. [GetBookingDetails](#getbookingdetails)
4. [Booking On Hold Workflow](#booking-on-hold-workflow)
5. [Credit Card Verification](#credit-card-verification)
6. [FakeBooking for Testing](#fakebooking-for-testing)

---

## StartBooking

The `StartBooking` request executes the booking. It is an asynchronous request that returns immediately while the booking process continues in the background.

### Request Parameters
- **TFBookingReference**: The reference obtained from the `ProcessTerms` response.
- **ExpectedPrice**: The total price (Amount and Currency) that the client system expects to be charged. Travelfusion verifies this against the actual price before proceeding.
- **FakeBooking**: (Optional) Used to simulate a booking for development and testing.

### Critical Handling Rules
- **Never retry on timeout**: If the `StartBooking` request times out or returns an error, do NOT retry. Assume the booking may have been initiated and proceed directly to `CheckBooking`.
- **Recommended Timeout**: 180 seconds for the read timeout.

### XML Example
```xml
<CommandList>
  <StartBooking>
    <XmlLoginId>USER_XML_LOGIN_ID</XmlLoginId>
    <LoginId>USER_LOGIN_ID</LoginId>
    <TFBookingReference>B1KL3B76P</TFBookingReference>
    <ExpectedPrice>
      <Amount>22.00</Amount>
      <Currency>GBP</Currency>
    </ExpectedPrice>
  </StartBooking>
</CommandList>
```

### Response
The response contains the `TFBookingReference` but no other useful status information. Use `CheckBooking` to retrieve the status.

---

## CheckBooking

The `CheckBooking` request is used to poll for the final status of a booking.

### Polling Strategy
- Submit the request every 5 seconds while the status is `BookingInProgress`.
- Continue polling until a final status is reached or card verification is required.

### Status Values and Handling

| Status | Meaning | Action |
| :--- | :--- | :--- |
| `Succeeded` | Booking confirmed by the supplier. | Inform the user and display the `SupplierReference`. |
| `BookingInProgress` | Booking is still being processed. | Continue polling at 5-second intervals. |
| `Failed` | Booking failed (e.g., card declined). | Inform the user and check the error code in `SupplierReference`. |
| `Unconfirmed` | Travelfusion cannot confirm the status. | Contact Travelfusion support; do not re-attempt booking. |
| `UnconfirmedBySupplier` | Supplier issued a PNR but status is pending. | Manually follow up with Travelfusion support. |
| `BookingOnHold` | Booking is reserved but not yet paid/ticketed. | Proceed to the [Booking On Hold](#booking-on-hold-workflow) flow. |
| `BookingNotLaunched` | The booking process was never started. | Safe to re-attempt or investigate the cause. |
| `Duplicate` | A duplicate booking was detected. | Blocked by Travelfusion to prevent multiple charges. |

### XML Example (Request)
```xml
<CommandList>
  <CheckBooking>
    <XmlLoginId>USER_XML_LOGIN_ID</XmlLoginId>
    <LoginId>USER_LOGIN_ID</LoginId>
    <TFBookingReference>B1KL3B76P</TFBookingReference>
  </CheckBooking>
</CommandList>
```

### XML Example (Response - Succeeded)
```xml
<CommandList>
  <CheckBooking>
    <TFBookingReference>B1KL3B76P</TFBookingReference>
    <Status>Succeeded</Status>
    <SupplierReference>39EGIZ2P5F</SupplierReference>
  </CheckBooking>
</CommandList>
```

---

## GetBookingDetails

The `GetBookingDetails` command retrieves the full record of a booking, including ticket numbers, EMDs, and history.

### Key Response Elements
- **TicketInfo**: Contains `TicketList` with individual ticket details.
- **EmdList**: Electronic Miscellaneous Documents (e.g., for bags, seats).
- **RouterHistory**: The history of routers used for the booking.

### Ticket Status Values
- `TICKETED`: Payment taken and ticket issued.
- `VOIDED`: Ticket cancelled shortly after issuance.
- `REFUNDED`: Unused value returned to the traveller.
- `EXCHANGED`: Ticket reissued due to changes.

### TFCouponStatus Codes
Travelfusion standardizes coupon statuses into the following 20 codes:
`OPN` (Open), `CHK` (Checked-in), `APC` (At Passenger Control), `BDD` (Boarded), `NSH` (No Show), `SSP` (Suspended), `UNV` (Unavailable), `RTO` (Returned to Operations), `IRG` (Irregular Operations), `NTF` (Not Found), `USD` (Used), `EXR` (Exchanged), `RFD` (Refunded), `VOI` (Voided), `CLS` (Closed), `PRT` (Printed), `PEX` (Printed/Exchanged), `PTK` (Passive Ticket), `FIM` (Flight Interruption Manifest), `GTV` (Ghost Ticket).

### XML Example (Request)
```xml
<CommandList>
  <GetBookingDetails>
    <XmlLoginId>USER_XML_LOGIN_ID</XmlLoginId>
    <LoginId>USER_LOGIN_ID</LoginId>
    <TFBookingReference>B1KL3B76P</TFBookingReference>
  </GetBookingDetails>
</CommandList>
```

---

## Booking On Hold Workflow

Some suppliers allow reserving a flight without immediate payment.

### 1. Detection
In the `ProcessDetails` response, check for the `BookingOnHold` parameter in the `RequiredParameterList`. Additionally, a remark in `SupplierInfoList` will show the expiry period (e.g., `3d1h59m`).
```xml
<RequiredParameter>
  <Name>BookingOnHold</Name>
  <Type>boolean</Type>
  <DisplayText>Request booking-on-hold (y/n)...</DisplayText>
</RequiredParameter>
```

### 2. Requesting Hold
Submit `BookingOnHold` with value `y` in the `ProcessTerms` request.
```xml
<CustomSupplierParameter>
  <Name>BookingOnHold</Name>
  <Value>y</Value>
</CustomSupplierParameter>
```

### 3. Verification
After `StartBooking`, the `CheckBooking` status will be `BookingOnHold`.

### 4. Commit Preview
Before committing, call `GetBookingDetails` with the `IsBookingForCommit` parameter to refresh the price and check validity.
```xml
<CustomSupplierParameter>
  <Name>IsBookingForCommit</Name>
  <Value>true</Value>
</CustomSupplierParameter>
```

### 5. Commit Booking
Submit the `CommitBooking` command with the same `BillingDetails` used in `ProcessTerms`.
```xml
<CommitBooking>
  <TFBookingReference>B1KL3B76P</TFBookingReference>
  <BookingProfile>
    <BillingDetails>...</BillingDetails>
  </BookingProfile>
</CommitBooking>
```

### 6. Cancellation
To cancel a held booking, use `StartBookingCancelPlane` followed by `CheckBookingCancelPlane`.

---

## Credit Card Verification

### Redirect Verification (3-D Secure 1.0)
1. **Detection**: `CheckBooking` returns `CardVerificationRequired` = `true`.
2. **Set Return URL**: Call `ProcessCardVerification` with `setclientreturnurl`.
   ```xml
   <ProcessCardVerification>
     <Command>setclientreturnurl</Command>
     <TFBookingReference>B1KL3B76P</TFBookingReference>
     <ReturnUrl>https://your-site.com/callback</ReturnUrl>
   </ProcessCardVerification>
   ```
3. **Redirect**: The response provides a `Url`. Redirect the user's browser to this URL.
4. **Resume**: Once the user returns to your `ReturnUrl`, resume `CheckBooking` polling.

### SCA Verification (3-D Secure 1.0 and 2.0)
If the supplier supports pre-authentication, SCA parameters will appear in the `RequiredParameterList` of `ProcessDetails`. Submit these values within the `BookingProfile` of the `StartBooking` request.

#### 3DS 2.0 Parameters
- `SCAAResTransStatus`: transStatus from ARes
- `SCAAv`: Authentication Value (AV)
- `SCACResTransStatus`: transStatus from CRes
- `SCADSTransID`: dsTransID
- `SCAThreeDSServerTransID`: threeDSServerTransID
- `SCAECI`: ECI
- `SCAMessageVersion`: messageVersion

#### 3DS 1.0 Parameters
- `SCAAResTransStatus`: AuthenticationResponse
- `SCAAv`: CAVV
- `SCAXID`: XID
- `SCAECI`: ECI
- `SCAMessageVersion`: threeDSVersion
- `SCACAVVAlgorithm`: CAVV Algorithm

---

## FakeBooking for Testing

Use the `FakeBooking` element in `StartBooking` to test your integration without making real bookings.

### Parameters
- **EnableFakeBooking**: Set to `true`.
- **FakeBookingSimulatedDelaySeconds**: Time to wait before returning the final status.
- **FakeBookingStatus**: The status to return (e.g., `Succeeded`, `Failed`).
- **EnableFakeCardVerification**: Set to `true` to simulate the redirect flow.

### XML Example
```xml
<StartBooking>
  <TFBookingReference>B1KL3B76P</TFBookingReference>
  <FakeBooking>
    <EnableFakeBooking>true</EnableFakeBooking>
    <FakeBookingSimulatedDelaySeconds>15</FakeBookingSimulatedDelaySeconds>
    <FakeBookingStatus>Succeeded</FakeBookingStatus>
    <EnableFakeCardVerification>true</EnableFakeCardVerification>
  </FakeBooking>
</StartBooking>
```
