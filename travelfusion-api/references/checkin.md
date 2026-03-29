# TF Online Checkin Reference

## Table of Contents
- [Overview](#overview)
- [Commands](#commands)
  - [CheckinAvailabilityPlane](#checkinavailabilityplane)
  - [CheckinPlane](#checkinplane)
  - [GetCheckinDetailsPlane](#getcheckindetailsplane)
  - [CheckinDequeuePlane](#checkindequeueplane)
  - [GetCheckinBoardingPass](#getcheckinboardingpass)
  - [CheckinStaticInfo](#checkinstaticinfo)
  - [FakeCheckin](#fakecheckin)
- [Statuses](#statuses)
- [Workflow](#workflow)

## Overview
The TF Online Checkin API automates the check-in process using a "fire-and-forget" model. Users can request automated check-in at any time before a flight, and the API manages the execution when the airline's check-in window opens.

## Commands

### CheckinAvailabilityPlane
Interrogate the API to determine if automated check-in is supported for a specific route and airline.

**Request Example:**
```xml
<CommandList>
  <CheckinAvailabilityPlane>
    <XmlLoginId>***</XmlLoginId>
    <LoginId>***</LoginId>
    <Airline>
      <TFCode>FR</TFCode>
    </Airline>
    <Criteria>
      <AirportcodeRoute>LHR-MAD</AirportcodeRoute>
      <TravellerList>
        <Traveller>
          <Age>30</Age>
          <IdCountryOfIssue>FR</IdCountryOfIssue>
        </Traveller>
      </TravellerList>
    </Criteria>
  </CheckinAvailabilityPlane>
</CommandList>
```

**Response Highlights:**
- `IsAvailable`: Boolean indicating support.
- `AdvanceAvailabilityList`: Opening and closing times for check-in.
- `AuthOptionList`: Required login parameters (e.g., `BOOKING_REFERENCE`, `TRAVELLER_SURNAME`).
- `ParameterOptionList`: Required check-in data (e.g., `PASSPORT_NUMBER`, `PASSPORT_EXPIRY_DATE`).

### CheckinPlane
Instruct the API to queue an automated check-in or update an existing request.

**Request Example:**
```xml
<CommandList>
  <CheckinPlane>
    <XmlLoginId>***</XmlLoginId>
    <LoginId>***</LoginId>
    <TFBookingReference>B33A48G5T</TFBookingReference>
    <UserParameterList>
      <UserParameter>
        <Name>emailto</Name>
        <Value>jimsmith@email.com</Value>
      </UserParameter>
    </UserParameterList>
    <Airline>
      <TFCode>FR</TFCode>
    </Airline>
    <AuthOption>
      <AuthOptionItemList>
        <AuthOptionItem>
          <Name>BOOKING_REFERENCE</Name>
          <Value>ABCDEF</Value>
        </AuthOptionItem>
      </AuthOptionItemList>
    </AuthOption>
    <TravellerList>
      <Traveller>
        <Name>
          <NamePartList>
            <NamePart>Andy</NamePart>
            <NamePart>Smith</NamePart>
          </NamePartList>
        </Name>
        <ParameterOption>
          <Direction>outbound</Direction>
          <ParameterOptionItemList>
            <ParameterOptionItem>
              <Name>PASSPORT_NUMBER</Name>
              <Value>11111</Value>
            </ParameterOptionItem>
          </ParameterOptionItemList>
        </ParameterOption>
      </Traveller>
    </TravellerList>
  </CheckinPlane>
</CommandList>
```

### GetCheckinDetailsPlane
Retrieve the current status of a check-in request and flight details.

**Request Example:**
```xml
<CommandList>
  <GetCheckinDetailsPlane>
    <XmlLoginId>***</XmlLoginId>
    <LoginId>***</LoginId>
    <TFCheckinReference>R12XC004H</TFCheckinReference>
  </GetCheckinDetailsPlane>
</CommandList>
```

### CheckinDequeuePlane
Cancel an existing check-in request. This can be performed until a few hours before flight time.

**Request Example:**
```xml
<CommandList>
  <CheckinDequeuePlane>
    <XmlLoginId>***</XmlLoginId>
    <LoginId>***</LoginId>
    <TFCheckinReference>R12XC004H</TFCheckinReference>
  </CheckinDequeuePlane>
</CommandList>
```

### GetCheckinBoardingPass
Download boarding passes. Methods include `email` (re-sends email) or `inline` (returns hex-encoded data).

**Request Example:**
```xml
<CommandList>
  <GetCheckinBoardingPass>
    <TFCheckinReference>R12XC004H</TFCheckinReference>
    <Method>inline</Method>
  </GetCheckinBoardingPass>
</CommandList>
```

### CheckinStaticInfo
Retrieve all possible values for XML elements (Categories, Directions, UserParameters, etc.). Should be called at most once per day during off-peak hours.

### FakeCheckin
Test the API without connecting to airlines by using the `<FakeCheckin>` element within a `CheckinPlane` request.

## Statuses
The API reports status per traveller per flight direction:

1. **IN_PROGRESS**: Check-in initiated; waiting for the window to open or process to complete.
2. **COMPLETE**: Traveller successfully checked in.
3. **ERROR**: Process failed; requires user intervention (e.g., missing passport data).
4. **UNCONFIRMED**: Status cannot be determined yet; API will continue to retry.
5. **DEQUEUED**: Request was cancelled by the user.
6. **ABORT_FAILED**: Assigned to check-ins that remain non-final shortly before flight time.

## Workflow
1. **Availability Check**: Call `CheckinAvailabilityPlane` during the booking flow to confirm support and identify required parameters.
2. **Initiation**: Call `CheckinPlane` immediately after a successful booking sale.
3. **Updates**: If parameters (like passport numbers) are missing at sale time, call `CheckinPlane` again later with the `TFCheckinReference` to update details.
4. **Monitoring**: Periodically call `GetCheckinDetailsPlane` to track status.
5. **Retrieval**: Once status is `COMPLETE`, use `GetCheckinBoardingPass` if inline data is required.
