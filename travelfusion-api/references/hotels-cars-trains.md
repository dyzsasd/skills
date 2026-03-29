# Hotels, Cars, Trains, and Pre-Packaged Products Reference

This document provides a comprehensive reference for non-flight Travelfusion products, including Hotels, Cars, Trains, and Pre-Packaged products.

## Table of Contents
1. [Hotel Booking API](#hotel-booking-api)
    - [Command Sequence](#command-sequence)
    - [StartDetailsHotel / CheckDetailsHotel](#startdetailshotel--checkdetailshotel)
    - [StartTermsHotel / CheckTermsHotel](#starttermshotel--checktermshotel)
    - [StartBookingHotel / CheckBookingHotel](#startbookinghotel--checkbookinghotel)
    - [StartBookingCancelHotel / CheckBookingCancelHotel](#startbookingcancelhotel--checkbookingcancelhotel)
    - [Hotel Export: GetHotelIdList](#hotel-export-gethotelidlist)
    - [Static Data: GetHotelDetails / GetMultipleHotelDetails](#static-data-gethoteldetails--getmultiplehoteldetails)
    - [Deprecated Hotel Commands](#deprecated-hotel-commands)
2. [Car Search](#car-search)
    - [StartRoutingCar](#startroutingcar)
    - [CheckRoutingCar](#checkroutingcar)
    - [ProcessDetailsCar](#processdetailscar)
3. [Pre-Packaged Products](#pre-packaged-products)
    - [GetPrePackagedSupplierSummary](#getprepackagedsuppliersummary)
    - [StartRoutingPrePackaged](#startroutingprepackaged)
    - [CheckRoutingPrePackaged](#checkroutingprepackaged)
4. [Trains](#trains)
    - [Integration with Standard Search Flow](#integration-with-standard-search-flow)
    - [ListTrainStations](#listtrainstations)
    - [Station Codes](#station-codes)
    - [Discount Cards](#discount-cards)
5. [TF.Air (tfPay and tfMerchant)](#tfair-tfpay-and-tfmerchant)

---

## Hotel Booking API

The Hotel Booking API follows a multi-stage process to move from a search result to a confirmed booking.

### Command Sequence
The standard flow consists of 8 primary commands executed in pairs:
1. **StartDetailsHotel / CheckDetailsHotel**: Retrieve live details and required parameters.
2. **StartTermsHotel / CheckTermsHotel**: Submit booking profile and retrieve final terms.
3. **StartBookingHotel / CheckBookingHotel**: Execute the booking.
4. **StartBookingCancelHotel / CheckBookingCancelHotel**: Cancel an existing booking.

### StartDetailsHotel / CheckDetailsHotel
Retrieve specific details for a selected hotel option, including room extras and required parameters.

**StartDetailsHotel Request:**
- `RoutingId`: The ID from the search results.
- `OptionId`: The ID of the selected hotel option.
- `RoomExtraList` (Optional): List of `ExtraId` for selected room extras.

```xml
<CommandList>
  <StartDetailsHotel>
    <XmlLoginId>***</XmlLoginId>
    <LoginId>***</LoginId>
    <RoutingId>12345</RoutingId>
    <OptionId>67890</OptionId>
    <RoomExtraList>
      <RoomExtra>
        <ExtraId>EXTRA_1</ExtraId>
      </RoomExtra>
    </RoomExtraList>
  </StartDetailsHotel>
</CommandList>
```

**CheckDetailsHotel Response:**
- `Router`: Contains updated details, price, and `RequiredParameterList`.
- `RequiredParameterList`: May include hotel-specific parameters like `BedType`, `TravelPurpose`, or `GuestName`.

### StartTermsHotel / CheckTermsHotel
Submit the `BookingProfile` (traveller details, billing, etc.) to retrieve the final terms and a `TFBookingReference`.

**StartTermsHotel Request:**
- `RoutingId`: The ID from the details stage.
- `BookingProfile`: Contains `TravellerList`, `BillingDetails`, and `CustomSupplierParameterList`.

```xml
<CommandList>
  <StartTermsHotel>
    <XmlLoginId>***</XmlLoginId>
    <LoginId>***</LoginId>
    <RoutingId>12345</RoutingId>
    <BookingProfile>
      <TravellerList>
        <Traveller>
          <Age>30</Age>
          <Name><Title>Mr</Title><NamePartList><NamePart>John</NamePart><NamePart>Doe</NamePart></NamePartList></Name>
        </Traveller>
      </TravellerList>
      <BillingDetails>
        <CreditCard>
          <CardType>MasterCard</CardType>
          <CardNumber>***</CardNumber>
          <ExpiryDate>12/25</ExpiryDate>
          <CardHolderName>John Doe</CardHolderName>
          <Cvc>123</Cvc>
        </CreditCard>
      </BillingDetails>
    </BookingProfile>
  </StartTermsHotel>
</CommandList>
```

**CheckTermsHotel Response:**
- `Status`: `TermsInProgress`, `TermsSucceeded`, or `TermsFailed`.
- `TFBookingReference`: Unique reference for the booking attempt.

### StartBookingHotel / CheckBookingHotel
Initiate the final booking process using the reference obtained from the terms stage.

**StartBookingHotel Request:**
- `TFBookingReference`: The reference from `StartTermsHotel`.

```xml
<CommandList>
  <StartBookingHotel>
    <XmlLoginId>***</XmlLoginId>
    <LoginId>***</LoginId>
    <TFBookingReference>TF_REF_123</TFBookingReference>
  </StartBookingHotel>
</CommandList>
```

**CheckBookingHotel Response:**
- `Status`: `BookingInProgress`, `Succeeded`, or `Failed`.
- `SupplierReference`: The hotel's confirmation number.

### StartBookingCancelHotel / CheckBookingCancelHotel
Cancel a confirmed hotel booking.

**StartBookingCancelHotel Request:**
- `TFBookingReference`: The reference of the booking to cancel.

```xml
<CommandList>
  <StartBookingCancelHotel>
    <XmlLoginId>***</XmlLoginId>
    <LoginId>***</LoginId>
    <TFBookingReference>TF_REF_123</TFBookingReference>
  </StartBookingCancelHotel>
</CommandList>
```

**CheckBookingCancelHotel Response:**
- `Status`: `CancelInProgress`, `CancelSucceeded`, or `CancelFailed`.

### Hotel Export: GetHotelIdList
Retrieve a list of all available hotel IDs for export. This command is limited to 1-2 uses per day.

**Request:**
```xml
<CommandList>
  <GetHotelIdList>
    <XmlLoginId>***</XmlLoginId>
    <LoginId>***</LoginId>
    <IsTest>false</IsTest>
  </GetHotelIdList>
</CommandList>
```

### Static Data: GetHotelDetails / GetMultipleHotelDetails
Retrieve static information such as address, images, facilities, and descriptions for hotels.

**GetHotelDetails Request:**
```xml
<CommandList>
  <GetHotelDetails>
    <XmlLoginId>***</XmlLoginId>
    <LoginId>***</LoginId>
    <HotelId>HOTEL_ID_123</HotelId>
  </GetHotelDetails>
</CommandList>
```

### Deprecated Hotel Commands
- **StartRoutingHotel / CheckRoutingHotel**: These commands for hotel searching are deprecated. Use the **FAST API** for hotel searches instead.

---

## Car Search

Car searches follow a standard routing flow to find available rental vehicles.

### StartRoutingCar
Initiate a car search for specific pickup and setdown locations.

**Request Structure:**
- `Origin` / `Destination`: Pickup and setdown locations (airportcode or citycode).
- `PickupDates` / `SetdownDates`: Dates and times for the rental.
- `DriverAge`: Age of the primary driver.

```xml
<CommandList>
  <StartRoutingCar>
    <XmlLoginId>***</XmlLoginId>
    <LoginId>***</LoginId>
    <Origin>
      <Descriptor>LHR</Descriptor>
      <Type>airportcode</Type>
      <Radius>1</Radius>
    </Origin>
    <Destination>
      <Descriptor>LHR</Descriptor>
      <Type>airportcode</Type>
      <Radius>1</Radius>
    </Destination>
    <PickupDates>
      <DateOfSearch>01/12/2024-10:00</DateOfSearch>
    </PickupDates>
    <SetdownDates>
      <DateOfSearch>05/12/2024-10:00</DateOfSearch>
    </SetdownDates>
    <DriverAge>30</DriverAge>
  </StartRoutingCar>
</CommandList>
```

### CheckRoutingCar
Poll for car search results.

**Response Structure:**
- `ResultList`: Contains available car options with `AcrissVehicleType`, `Make`, `Model`, and `Price`.
- `LocationDetailsList`: Provides pickup/setdown location details (address, phone, opening hours).

### ProcessDetailsCar
Retrieve specific details or handoff parameters for a selected car result.

**Request:**
- `RoutingId`, `ResultId`, `PickupId`, `SetdownId`.

```xml
<CommandList>
  <ProcessDetailsCar>
    <XmlLoginId>***</XmlLoginId>
    <LoginId>***</LoginId>
    <RoutingId>123</RoutingId>
    <ResultId>456</ResultId>
    <PickupId>P1</PickupId>
    <SetdownId>S1</SetdownId>
  </ProcessDetailsCar>
</CommandList>
```

---

## Pre-Packaged Products

Pre-packaged products allow searching for combined travel deals (e.g., flight + hotel).

### GetPrePackagedSupplierSummary
Retrieve a summary of available pre-packaged suppliers, supported durations, and routes.

**Request:**
```xml
<CommandList>
  <GetPrePackagedSupplierSummary>
    <XmlLoginId>***</XmlLoginId>
    <LoginId>***</LoginId>
  </GetPrePackagedSupplierSummary>
</CommandList>
```

### StartRoutingPrePackaged
Initiate a search for pre-packaged deals.

**Request Parameters:**
- `Origin` / `Destination`
- `DepartureDates` / `DepartureDateRange`
- `Duration`: `Type` (e.g., nights) and `Quantity`.
- `NumberOfAdults`

```xml
<CommandList>
  <StartRoutingPrePackaged>
    <XmlLoginId>***</XmlLoginId>
    <LoginId>***</LoginId>
    <Origin>
      <Descriptor>LON</Descriptor>
      <Type>airportgroup</Type>
    </Origin>
    <Destination>
      <Descriptor>PAR</Descriptor>
      <Type>airportgroup</Type>
    </Destination>
    <DepartureDates>
      <DateOfSearch>10/12/2024</DateOfSearch>
    </DepartureDates>
    <Duration>
      <Type>nights</Type>
      <Quantity>3</Quantity>
    </Duration>
    <NumberOfAdults>2</NumberOfAdults>
  </StartRoutingPrePackaged>
</CommandList>
```

### CheckRoutingPrePackaged
Retrieve the results of the pre-packaged search.

**Response Structure:**
- `FlightResultList`: Available flight options.
- `HotelResultList`: Available hotel options.
- `ResultList`: Combined package options linking flight and hotel results.

---

## Trains

Train products are integrated into the standard flight search flow with specific location types and parameters.

### Integration with Standard Search Flow
To search for trains, use the `StartRouting` command with `Mode` set to `Plane` (or omitted) and specify train suppliers (e.g., `thetrainline`, `eurostar`).

**Key Differences:**
- **Location Type**: Use `trainstationcode` for specific stations.
- **Station Codes**: Use Travelfusion-specific 3-letter or 6-letter codes.
- **Summary**: The response includes a `StationList` in the `Summary` element.

### ListTrainStations
Retrieve a list of supported train stations and their codes.

**Request Example:**
```xml
<CommandList>
  <ListTrainStations>
    <XmlLoginId>***</XmlLoginId>
    <LoginId>***</LoginId>
    <Supplier>thetrainline</Supplier>
    <IsTest>false</IsTest>
  </ListTrainStations>
</CommandList>
```

### Station Codes
Travelfusion uses both 3-letter and 6-letter station codes.
- **6-letter codes**: Typically formatted as `[CountryCode][3-letter-code]` (e.g., `GB0EU0` for London Euston).
- **Transition**: As 3-letter codes are exhausted, new stations will only have 6-letter codes (indicated by `---` in the 3-letter field).

### Discount Cards
Discount cards are submitted as `CustomSupplierParameter` (CSP) in the `StartRouting` request.

**Example:**
```xml
<CustomSupplierParameter>
  <Supplier>DB</Supplier>
  <Name>DiscountType</Name>
  <Value>BC25-1</Value>
</CustomSupplierParameter>
```

---

## TF.Air (tfPay and tfMerchant)

TF.Air refers to Travelfusion's payment and settlement solutions (tfPay and tfMerchant), which allow agents to use Travelfusion as the merchant or use a deposit account.

### Overview
- **tfPay (Deposit/Credit)**: Agent maintains a deposit or credit account with Travelfusion. Travelfusion pays the supplier.
- **tfMerchant**: Travelfusion acts as the merchant for the transaction.

### Key Parameters and Indicators
- **UseTFPrepay CSP**: Submitted in `ProcessTerms` (Flights/Rail) or `StartTermsHotel` (Hotels).
    - Values: `Always` (Force TF payment) or `WhenApplicable`.
- **RequiredParameter**: `UseTFPrepay` may be returned in `ProcessDetails` to indicate availability.
- **SupplierInfo**: A successful prepay/merchant setup is confirmed in the `ProcessTerms` or `CheckTermsHotel` response:
    ```xml
    <SupplierInfo>
      <DisplayName>Prepay Booking</DisplayName>
      <InfoType>text</InfoType>
      <Info>The booking is being processed through the prepay system</Info>
    </SupplierInfo>
    ```

### Differences from Standard Flow
- **Taxes**: Additional taxes like `Merchant Fee` may appear in the `TaxItemList`.
- **Billing Details**: If `UseTFPrepay` is set to `Always`, the agent's credit card details submitted in the request may be ignored or omitted, as Travelfusion uses its own payment methods to settle with the supplier.
