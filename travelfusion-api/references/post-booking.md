# Travelfusion Post-Booking Operations Reference

This document provides a comprehensive reference for all post-booking operations available via the Travelfusion Direct Connect XML API, including availability checks, booking changes, ancillary management, and cancellations.

## Table of Contents

1. [ManageBookingAvailabilityPlane](#managebookingavailabilityplane)
2. [Booking Changes API](#booking-changes-api)
3. [Manage Booking API](#manage-booking-api)
4. [Cancellations API](#cancellations-api)
5. [Split-PNR Cancellation](#split-pnr-cancellation)
6. [Cancel For Any Reason (tfCFAR)](#cancel-for-any-reason-tfcfar)

---

## ManageBookingAvailabilityPlane

Use this command to check which post-booking updates are supported by a specific supplier. This request must be cached for at least 10 minutes.

### Request

Submit the `ManageBookingAvailabilityPlane` command with the supplier name.

```xml
<CommandList>
  <ManageBookingAvailabilityPlane>
    <XmlLoginId>XMLLOGINID</XmlLoginId>
    <LoginId>LOGINID</LoginId>
    <Supplier>airfranceklm</Supplier>
  </ManageBookingAvailabilityPlane>
</CommandList>
```

### Response

The response contains the available change options and authentication requirements.

```xml
<CommandList>
  <ManageBookingAvailabilityPlane>
    <LoginId>LOGINID</LoginId>
    <Supplier>airasiaarms</Supplier>
    <ChangeOptions>OUT_DATE|RET_DATE|ORIGIN|DESTINATION|LUGGAGE|INSURANCE|SEATS|DETAILS|TRAVEL_CLASS|REDUCED_MOBILITY_ASSISTANCE|MEALS|CANCEL</ChangeOptions>
    <AuthOptionList>
      <AuthOption>
        <AuthOptionItemList>
          <AuthOptionItem>
            <Name>BOOKING_REFERENCE</Name>
            <DisplayText>Booking reference</DisplayText>
          </AuthOptionItem>
        </AuthOptionItemList>
      </AuthOption>
    </AuthOptionList>
    <DetailList>
      <Detail Name="TitleAndFirstName" PerPassenger="true"/>
      <Detail Name="Email" PerPassenger="false"/>
    </DetailList>
  </ManageBookingAvailabilityPlane>
</CommandList>
```

### Change Options

| Option | Description | API to Use |
| :--- | :--- | :--- |
| `OUT_DATE` | Change outward flight date | Booking Changes API |
| `RET_DATE` | Change return flight date | Booking Changes API |
| `ORIGIN` | Change journey origin | Booking Changes API |
| `DESTINATION` | Change journey destination | Booking Changes API |
| `LUGGAGE` | Add or modify luggage | Manage Booking API |
| `INSURANCE` | Add or modify insurance | Manage Booking API |
| `SEATS` | Select or change seats | Manage Booking API |
| `DETAILS` | Modify passenger or booking details | Manage Booking API |
| `TRAVEL_CLASS` | Change travel class | Manage Booking API |
| `MEALS` | Add or modify meal selection | Manage Booking API |
| `CANCEL` | Cancel the booking | Cancellations API |

---

## Booking Changes API

Use this API to modify routing-related attributes (dates, origin, destination). The flow is identical to the standard Search and Book flow but requires a `BookingChange` block in the `StartRouting` request.

### 1. StartRouting (Change Request)

Include the `BookingChange` block with the original `TFBookingReference` and flags for the attributes being modified.

```xml
<StartRouting>
  <XmlLoginId>****</XmlLoginId>
  <LoginId>****</LoginId>
  <Mode>Plane</Mode>
  <Origin>
    <Descriptor>STN</Descriptor>
    <Type>airportcode</Type>
  </Origin>
  <Destination>
    <Descriptor>ALC</Descriptor>
    <Type>airportcode</Type>
  </Destination>
  <OutwardDates>
    <DateOfSearch>21/10/2026-00:00</DateOfSearch>
  </OutwardDates>
  <BookingChange>
    <TFBookingReference>Z1VRPKORR</TFBookingReference>
    <ChangeAttributeList>
      <ChangeOutwardDate>true</ChangeOutwardDate>
      <ChangeReturnDate>false</ChangeReturnDate>
      <ChangeOrigin>false</ChangeOrigin>
      <ChangeDestination>false</ChangeDestination>
    </ChangeAttributeList>
  </BookingChange>
  <TravellerList>
    <Traveller><Age>45</Age></Traveller>
  </TravellerList>
</StartRouting>
```

### 2. ProcessTerms (Price Calculation)

The `ProcessTerms` response for a change includes specific tax items representing the cost of the modification.

```xml
<Price>
  <Amount>71.75</Amount>
  <Currency>GBP</Currency>
  <TaxItemList>
    <TaxItem>
      <Name>Amount Already Paid</Name>
      <Amount>-219.36</Amount>
      <Currency>GBP</Currency>
    </TaxItem>
    <TaxItem>
      <Name>Net Total Price</Name>
      <Amount>197.36</Amount>
      <Currency>GBP</Currency>
    </TaxItem>
    <TaxItem>
      <Name>Change Booking Fee</Name>
      <Amount>70.00</Amount>
      <Currency>GBP</Currency>
    </TaxItem>
  </TaxItemList>
</Price>
```

### Booking Change Statuses

| Status | Description |
| :--- | :--- |
| `BookingChangeInProgress` | Change is being processed after `StartBooking`. |
| `BookingChanged` | The original booking has been successfully replaced. |
| `BookingChangeSucceeded` | The new (changed) booking is confirmed. |
| `BookingChangeFailed` | The change attempt failed; original booking remains active. |
| `BookingChangeUnconfirmed` | Status of the change is uncertain. |

---

## Manage Booking API

Use this API for non-routing changes such as adding ancillaries or updating passenger details.

### 1. StartManageBookingPlane

Initiates a management session. Equivalent to `StartRouting`.

```xml
<StartManageBookingPlane>
  <XmlLoginId>XMLLOGINID</XmlLoginId>
  <LoginId>LOGINID</LoginId>
  <Mode>Plane</Mode>
  <Supplier>airasiaarms</Supplier>
  <TFBookingReference>Z19O21U3G</TFBookingReference>
  <AuthOption>
    <AuthOptionItemList>
      <AuthOptionItem>
        <Name>BOOKING_REFERENCE</Name>
        <Value>K932VW</Value>
      </AuthOptionItem>
    </AuthOptionItemList>
  </AuthOption>
</StartManageBookingPlane>
```

### 2. ProcessDetails (ManagedTravellerList)

The response includes a `ManagedTravellerList` containing current passenger info and available options.

```xml
<ManagedTravellerList>
  <ManagedTraveller>
    <Name>
      <Title>Mr</Title>
      <NamePartList>
        <NamePart>John</NamePart>
        <NamePart>Doe</NamePart>
      </NamePartList>
    </Name>
    <TravellerType>Adult</TravellerType>
    <Age>39</Age>
    <RequiredParameterList>
      <RequiredParameter>
        <Name>MealType</Name>
        <Type>value_select</Type>
        <DisplayText>Select Meal...</DisplayText>
      </RequiredParameter>
    </RequiredParameterList>
  </ManagedTraveller>
</ManagedTravellerList>
```

### DETAILS Change Option

When `DETAILS` is available, the following `Name` values can be used in `CustomSupplierParameter`:
- `FullName`, `FirstNameAndLastName`, `FirstName`, `LastName`, `Title`, `DateOfBirth`, `Nationality`, `Email`, `HomePhone`, `BookingMobilePhone`, `PassportNumber`, `PassportExpiryDate`.

---

## Cancellations API

Cancellations are performed in a 3-step process.

### Step 1: GetBookingDetails (Verify)

Check if the booking is cancellable and retrieve the refund quote. Include `IsBookingForCancellation` set to `true`.

```xml
<GetBookingDetails>
  <TFBookingReference>Z1VRPKORR</TFBookingReference>
  <BookingProfile>
    <CustomSupplierParameterList>
      <CustomSupplierParameter>
        <Name>IsBookingForCancellation</Name>
        <Value>true</Value>
      </CustomSupplierParameter>
    </CustomSupplierParameterList>
  </BookingProfile>
</GetBookingDetails>
```

### Step 2: StartBookingCancelPlane (Initiate)

Start the asynchronous cancellation process.

```xml
<StartBookingCancelPlane>
  <TFBookingReference>Z1VRPKORR</TFBookingReference>
</StartBookingCancelPlane>
```

### Step 3: CheckBookingCancelPlane (Poll)

Poll for the final cancellation status.

```xml
<CheckBookingCancelPlane>
  <TFBookingReference>Z1VRPKORR</TFBookingReference>
</CheckBookingCancelPlane>
```

### Cancellation Statuses

| Status | Action |
| :--- | :--- |
| `CancelSucceeded` | Booking successfully cancelled. |
| `CancelInProgress` | Cancellation is still being processed. |
| `CancelFailed` | Cancellation failed; can be re-attempted. |
| `CancelUnconfirmed` | Status uncertain; continue polling. |

---

## Split-PNR Cancellation

Allows cancelling a booking for a subset of travellers.

### 1. GetBookingDetails (Split Request)

Include `IsBookingForSplitChange` to receive `SplitTravellerID` values.

```xml
<GetBookingDetails>
  <TFBookingReference>AAAAAAAA</TFBookingReference>
  <BookingProfile>
    <CustomSupplierParameterList>
      <CustomSupplierParameter>
        <Name>IsBookingForCancellation</Name>
        <Value>true</Value>
      </CustomSupplierParameter>
      <CustomSupplierParameter>
        <Name>IsBookingForSplitChange</Name>
        <Value>true</Value>
      </CustomSupplierParameter>
    </CustomSupplierParameterList>
  </BookingProfile>
</GetBookingDetails>
```

### 2. StartBookingCancelPlane (Split)

Provide the list of traveller IDs to be cancelled in `ChangeTravellerIDList`.

```xml
<StartBookingCancelPlane>
  <TFBookingReference>AAAAAAAA</TFBookingReference>
  <ChangeTravellerIDList>
    <TravellerID>1</TravellerID>
  </ChangeTravellerIDList>
</StartBookingCancelPlane>
```

### 3. CheckBookingCancelPlane (Split Result)

The response provides new references for the remaining and cancelled portions.
- `ChangedTFBookingReference`: Reference for travellers still flying.
- `CancelTFBookingReference`: Reference for the cancelled portion.

---

## Cancel For Any Reason (tfCFAR)

tfCFAR allows passengers to pay a small fee (15-20%) at booking time to receive a large refund (~80%) if they cancel up to 24 hours before departure.

### 5-Step Workflow

1.  **Search Stage**: View tfCFAR surcharge and refund amounts in `SupplierInfo` (e.g., `9.59 GBP, 76.77 GBP`).
2.  **Details Stage**: Select the `CancelForAnyReason` CSP (values: `y` or `n`).
3.  **Terms Stage**: Submit `CancelForAnyReason` with value `y` in the `BookingProfile`.
4.  **Booking Stage**: Proceed with booking as usual. Travelfusion sends a confirmation email with a refund link.
5.  **Refund Procedure**:
    - Passenger visits the Travelfusion refund page.
    - Authenticates with PNR and name.
    - Reviews the refund amount and clicks "Cancel".
    - Travelfusion processes the refund (adds credit to tfPay account for agents).

### Conditions and Limitations
- Cancellation must be initiated at least 24 hours prior to departure.
- Initially covers only the base flight cost (ancillaries may not be covered).
- Refund is processed via the original payment method or tfPay account.
