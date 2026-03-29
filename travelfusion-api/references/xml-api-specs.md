# Travelfusion XML API Specifications

This document provides the exact XML request and response structures for all Travelfusion commands.

## Table of Contents

1. [XML Envelope Structure](#xml-envelope-structure)
2. [Search Commands](#search-commands)
   - [StartRouting](#startrouting)
   - [CheckRouting](#checkrouting)
   - [ProcessDetails](#processdetails)
   - [ProcessTerms](#processterms)
   - [StartRoutingHotel](#startroutinghotel)
   - [CheckRoutingHotel](#checkroutinghotel)
   - [ProcessDetailsHotel](#processdetailshotel)
3. [Booking Commands](#booking-commands)
   - [StartBooking](#startbooking)
   - [CheckBooking](#checkbooking)
   - [GetBookingDetails](#getbookingdetails)
   - [CommitBooking](#commitbooking)
   - [StartBookingHotel](#startbookinghotel)
   - [CheckBookingHotel](#checkbookinghotel)
   - [CheckDetailsHotel](#checkdetailshotel)
   - [CheckTermsHotel](#checktermshotel)
   - [StartDetailsHotel](#startdetailshotel)
   - [StartTermsHotel](#starttermshotel)
4. [Post-Booking Commands](#post-booking-commands)
   - [ManageBookingAvailabilityPlane](#managebookingavailabilityplane)
   - [StartBookingCancelPlane](#startbookingcancelplane)
   - [CheckBookingCancelPlane](#checkbookingcancelplane)
   - [StartManageBookingPlane](#startmanagebookingplane)
   - [StartBookingCancelHotel](#startbookingcancelhotel)
   - [CheckBookingCancelHotel](#checkbookingcancelhotel)
5. [Utility Commands](#utility-commands)
   - [Login](#login)
   - [GetCurrencies](#getcurrencies)
   - [ResolveLocation](#resolvelocation)
   - [GetErrorCodes](#geterrorcodes)
   - [GetAirlinesData](#getairlinesdata)
   - [GetAirportsData](#getairportsdata)
   - [GetCitiesData](#getcitiesdata)
   - [GetSuppliersTravellerInfo](#getsupplierstravellerinfo)
   - [GetBranchSupplierList](#getbranchsupplierlist)
   - [ListSupplierRoutes](#listsupplierroutes)
   - [GetHotelIdList](#gethotelidlist)
   - [GetHotelDetails](#gethoteldetails)
   - [GetMultipleHotelDetails](#getmultiplehoteldetails)
   - [NewPassword](#newpassword)
   - [GetPasswordExpiryPolicy](#getpasswordexpirypolicy)
   - [ProcessCardVerification](#processcardverification)
   - [GetExtraServiceCharge](#getextraservicecharge)
   - [CalculateExtraServiceCharge](#calculateextraservicecharge)
6. [Car Commands](#car-commands)
   - [StartRoutingCar](#startroutingcar)
   - [CheckRoutingCar](#checkroutingcar)
   - [ProcessDetailsCar](#processdetailscar)
7. [PrePackaged Commands](#prepackaged-commands)
   - [GetPrePackagedSupplierSummary](#getprepackagedsuppliersummary)
   - [StartRoutingPrePackaged](#startroutingprepackaged)
   - [CheckRoutingPrePackaged](#checkroutingprepackaged)

---

## 1. XML Envelope Structure

All requests and responses are wrapped in a `<CommandList>` element.

### Request Envelope
```xml
<CommandList>
  <CommandName>
    <XmlLoginId>[Required] Your XML customer login ID</XmlLoginId>
    <LoginId>[Required] The end user login ID (obtained via Login command)</LoginId>
    <!-- Command-specific elements -->
  </CommandName>
</CommandList>
```

### Response Envelope
```xml
<CommandList>
  <CommandName millis="[Execution time in ms]">
    <LoginId>The end user login ID</LoginId>
    <!-- Command-specific elements -->
  </CommandName>
</CommandList>
```

### Error Response
```xml
<CommandList>
  <CommandExecutionFailure>
    <CommandName ecode="[Error Code]" etext="[Error Description]" edetail="[Detailed Error]" edate="[Timestamp]" />
  </CommandExecutionFailure>
</CommandList>
```

---

## 2. Search Commands

### StartRouting
Initiate a flight search.

**Request XML**
```xml
<CommandList>
  <StartRouting>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <Mode>plane</Mode>
    <ProductType>[Optional] plane, train, hotel etc.</ProductType>
    <Origin>
      <Descriptor>[Required] City/Airport TLA, location ID, or lat,long</Descriptor>
      <Type>[Required] airportcode, citycode, airportgroup, auto, locationid, coordinate, trainstationcode</Type>
      <ResolutionTypeList>[Optional] Order of assessment for Type='auto'</ResolutionTypeList>
      <Radius>[Optional] Search radius in metres</Radius>
    </Origin>
    <Destination>
      <Descriptor>...</Descriptor>
      <Type>...</Type>
    </Destination>
    <OutwardDates>
      <DateOfSearch>[Required] dd/mm/yyyy-hh:mm</DateOfSearch>
      <DepartDateFilter>[Optional] Range of allowed dates</DepartDateFilter>
      <DiscardBefore>[Optional] dd/mm/yyyy-hh:mm</DiscardBefore>
      <DiscardAfter>[Optional] dd/mm/yyyy-hh:mm</DiscardAfter>
      <ArriveDateFilter>[Optional] Similar to DepartDateFilter</ArriveDateFilter>
    </OutwardDates>
    <ReturnDates>[Optional] Same structure as OutwardDates</ReturnDates>
    <AdditionalTripList>[Optional] For multi-bound/open-jaw itineraries</AdditionalTripList>
    <MaxChanges>[Required] Max acceptable changes per leg</MaxChanges>
    <MaxHops>[Required] Max acceptable hops per leg</MaxHops>
    <BookingChange>[Optional] Parameters for changing an existing booking</BookingChange>
    <SupplierList>[Optional] List of specific suppliers to query</SupplierList>
    <RealOperatorFilter>[Optional] Filter by operator codes</RealOperatorFilter>
    <VendingOperatorFilter>[Optional] Filter by vending operator codes</VendingOperatorFilter>
    <Timeout>[Required] Max time in seconds for suppliers to respond</Timeout>
    <TravelClass>[Optional] Economy With Restrictions, Business, etc.</TravelClass>
    <TravellerList>
      <Traveller>
        <Age>[Required] Age of the traveller</Age>
      </Traveller>
    </TravellerList>
    <NumberOfBags>[Optional] Number of bags to bundle in price</NumberOfBags>
    <ShowCardCharges>[Optional] true/false</ShowCardCharges>
    <ShowLuggageCharges>[Optional] true/false</ShowLuggageCharges>
    <ShowCheckInCharges>[Optional] true/false</ShowCheckInCharges>
    <ShowSpeedyBoardingCharges>[Optional] true/false</ShowSpeedyBoardingCharges>
    <MinimumCardChargeTypeList>[Optional] List of card types to calculate cheapest charge</MinimumCardChargeTypeList>
    <IncrementalResults>[Required] Must be true</IncrementalResults>
    <BookingProfile>[Optional] Customer profile information</BookingProfile>
    <PerformSearch>[Optional] true/false (default true)</PerformSearch>
  </StartRouting>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <StartRouting>
    <RoutingId>[Required] ID for polling results</RoutingId>
    <RouterList>
      <Router>
        <Supplier>Supplier identifier</Supplier>
        <LogoNameSuffix>[Optional] Suffix for logo filename</LogoNameSuffix>
        <RequestedLocations>
          <Origin><Type>...</Type><Code>...</Code></Origin>
          <Destination>...</Destination>
        </RequestedLocations>
        <RequiredParameterList>[Optional] Extra parameters needed for this supplier</RequiredParameterList>
      </Router>
    </RouterList>
  </StartRouting>
</CommandList>
```

### CheckRouting
Poll for flight search results.

**Request XML**
```xml
<CommandList>
  <CheckRouting>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <RoutingId>[Required] ID from StartRouting response</RoutingId>
  </CheckRouting>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <CheckRouting>
    <RoutingId>...</RoutingId>
    <RouterList>
      <Router>
        <Supplier>...</Supplier>
        <Complete>[Required] true/false</Complete>
        <GroupList>
          <Group>
            <OutwardList>
              <Outward>
                <Id>Leg ID</Id>
                <Price>...</Price>
                <SegmentList>
                  <Segment>
                    <Origin>...</Origin>
                    <Destination>...</Destination>
                    <DepartDate>...</DepartDate>
                    <ArriveDate>...</ArriveDate>
                    <TFOperator><Name>...</Name><Code>...</Code></TFOperator>
                    <FlightId><Code>...</Code><Number>...</Number></FlightId>
                  </Segment>
                </SegmentList>
              </Outward>
            </OutwardList>
            <ReturnList>...</ReturnList>
            <Price>Roundtrip price</Price>
          </Group>
        </GroupList>
      </Router>
    </RouterList>
    <Summary>
      <Distance>...</Distance>
      <Origin>...</Origin>
      <Destination>...</Destination>
    </Summary>
  </CheckRouting>
</CommandList>
```

### ProcessDetails
Retrieve extra journey details for a selected flight.

**Request XML**
```xml
<CommandList>
  <ProcessDetails>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <RoutingId>...</RoutingId>
    <OutwardId>[Required] ID of selected outward leg</OutwardId>
    <ReturnId>[Optional] ID of selected return leg</ReturnId>
    <HandoffParametersOnly>[Optional] true/false</HandoffParametersOnly>
  </ProcessDetails>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <ProcessDetails>
    <RoutingId>...</RoutingId>
    <Router>
      <!-- Updated flight details, price, and required parameters -->
    </Router>
    <SupplierHandoffData>[Optional] Data for deep-linking to supplier site</SupplierHandoffData>
    <SupportedCardList>[Optional] Cards supported for this booking</SupportedCardList>
    <FeesList>[Optional] Ancillary fees (luggage, check-in, etc.)</FeesList>
  </ProcessDetails>
</CommandList>
```

### ProcessTerms
Submit traveller and billing details to get the final price.

**Request XML**
```xml
<CommandList>
  <ProcessTerms>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <RoutingId>...</RoutingId>
    <OutwardId>...</OutwardId>
    <ReturnId>...</ReturnId>
    <BookingProfile>
      <CustomSupplierParameterList>...</CustomSupplierParameterList>
      <TravellerList>
        <Traveller>
          <Age>...</Age>
          <Name><Title>...</Title><NamePartList><NamePart>...</NamePart></NamePartList></Name>
        </Traveller>
      </TravellerList>
      <ContactDetails>
        <Name>...</Name>
        <Address>...</Address>
        <MobilePhone>...</MobilePhone>
        <Email>...</Email>
      </ContactDetails>
      <BillingDetails>
        <Name>...</Name>
        <Address>...</Address>
        <CreditCard>
          <Number>...</Number>
          <SecurityCode>...</SecurityCode>
          <ExpiryDate>mm/yy</ExpiryDate>
          <CardType>...</CardType>
        </CreditCard>
      </BillingDetails>
    </BookingProfile>
  </ProcessTerms>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <ProcessTerms>
    <RoutingId>...</RoutingId>
    <TFBookingReference>[Required] Reference for the booking attempt</TFBookingReference>
    <Router>Updated details and final price</Router>
    <SupplierResponseList>[Optional] Raw supplier responses (prebooking/confirmation)</SupplierResponseList>
  </ProcessTerms>
</CommandList>
```

### StartRoutingHotel
Initiate a hotel search (Deprecated, use FAST API).

**Request XML**
```xml
<CommandList>
  <StartRoutingHotel>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <Destination><Descriptor>...</Descriptor><Type>...</Type></Destination>
    <CheckinDates><DateOfSearch>...</DateOfSearch></CheckinDates>
    <CheckoutDates><DateOfSearch>...</DateOfSearch></CheckoutDates>
    <RoomList>
      <Room>
        <Type>...</Type>
        <TravellerList><Traveller><Age>...</Age></Traveller></TravellerList>
      </Room>
    </RoomList>
    <Timeout>...</Timeout>
  </StartRoutingHotel>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <StartRoutingHotel>
    <RoutingId>...</RoutingId>
    <RouterList>...</RouterList>
  </StartRoutingHotel>
</CommandList>
```

### CheckRoutingHotel
Poll for hotel search results.

**Request XML**
```xml
<CommandList>
  <CheckRoutingHotel>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <RoutingId>...</RoutingId>
  </CheckRoutingHotel>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <CheckRoutingHotel>
    <RoutingId>...</RoutingId>
    <RouterList>
      <Router>
        <ResultList>
          <Result>
            <HotelId>...</HotelId>
            <Name>...</Name>
            <Price><Amount>...</Amount><Currency>...</Currency></Price>
          </Result>
        </ResultList>
      </Router>
    </RouterList>
  </CheckRoutingHotel>
</CommandList>
```

### ProcessDetailsHotel
Retrieve details for a selected hotel option.

**Request XML**
```xml
<CommandList>
  <ProcessDetailsHotel>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <RoutingId>...</RoutingId>
    <OptionId>...</OptionId>
  </ProcessDetailsHotel>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <ProcessDetailsHotel>
    <SupplierHandoffData>...</SupplierHandoffData>
  </ProcessDetailsHotel>
</CommandList>
```

---

## 3. Booking Commands

### StartBooking
Submit the booking to the supplier.

**Request XML**
```xml
<CommandList>
  <StartBooking>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <TFBookingReference>...</TFBookingReference>
    <ExpectedPrice>
      <Amount>[Required] Price from ProcessTerms</Amount>
      <Currency>[Required] Currency from ProcessTerms</Currency>
    </ExpectedPrice>
    <FakeBooking>[Optional] Settings for simulated booking</FakeBooking>
  </StartBooking>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <StartBooking>
    <TFBookingReference>...</TFBookingReference>
  </StartBooking>
</CommandList>
```

### CheckBooking
Poll for booking status.

**Request XML**
```xml
<CommandList>
  <CheckBooking>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <TFBookingReference>...</TFBookingReference>
  </CheckBooking>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <CheckBooking>
    <TFBookingReference>...</TFBookingReference>
    <Status>[Required] Succeeded, BookingInProgress, Failed, Unconfirmed, UnconfirmedBySupplier</Status>
    <SupplierReference>[Optional] Supplier's booking reference</SupplierReference>
    <CardVerificationRequired>[Optional] true/false</CardVerificationRequired>
    <SupplierConfirmationDataItemList>[Optional] Ticket numbers, etc.</SupplierConfirmationDataItemList>
  </CheckBooking>
</CommandList>
```

### GetBookingDetails
Retrieve full details of a completed booking.

**Request XML**
```xml
<CommandList>
  <GetBookingDetails>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <TFBookingReference>[Optional] TF reference</TFBookingReference>
    <SupplierReference>[Optional] Supplier reference</SupplierReference>
    <BookingProfile>[Optional] Profile data for commit preview</BookingProfile>
  </GetBookingDetails>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <GetBookingDetails>
    <Status>...</Status>
    <TFReference>...</TFReference>
    <SupplierReference>...</SupplierReference>
    <TicketInfo>[Optional] Ticket numbers, prices, commissions</TicketInfo>
    <RouterHistory>History of routers from search to booking</RouterHistory>
  </GetBookingDetails>
</CommandList>
```

### CommitBooking
Commit an on-hold booking.

**Request XML**
```xml
<CommandList>
  <CommitBooking>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <TFBookingReference>...</TFBookingReference>
    <BookingProfile>
      <BillingDetails>...</BillingDetails>
    </BookingProfile>
  </CommitBooking>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <CommitBooking>
    <TFBookingReference>...</TFBookingReference>
    <Status>Succeeded/Failed/Unconfirmed</Status>
  </CommitBooking>
</CommandList>
```

### StartBookingHotel
Submit a hotel booking.

**Request XML**
```xml
<CommandList>
  <StartBookingHotel>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <TFBookingReference>...</TFBookingReference>
  </StartBookingHotel>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <StartBookingHotel>
    <TFBookingReference>...</TFBookingReference>
  </StartBookingHotel>
</CommandList>
```

### CheckBookingHotel
Poll for hotel booking status.

**Request XML**
```xml
<CommandList>
  <CheckBookingHotel>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <TFBookingReference>...</TFBookingReference>
  </CheckBookingHotel>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <CheckBookingHotel>
    <Status>...</Status>
    <SupplierReference>...</SupplierReference>
  </CheckBookingHotel>
</CommandList>
```

### CheckDetailsHotel
Poll for hotel details result.

**Request XML**
```xml
<CommandList>
  <CheckDetailsHotel>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <RoutingId>...</RoutingId>
    <OptionId>...</OptionId>
  </CheckDetailsHotel>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <CheckDetailsHotel>
    <Router>...</Router>
    <SupplierHandoffData>...</SupplierHandoffData>
  </CheckDetailsHotel>
</CommandList>
```

### CheckTermsHotel
Poll for hotel terms result.

**Request XML**
```xml
<CommandList>
  <CheckTermsHotel>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <TFBookingReference>...</TFBookingReference>
  </CheckTermsHotel>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <CheckTermsHotel>
    <Status>TermsSucceeded/TermsInProgress/TermsFailed</Status>
    <Router>...</Router>
  </CheckTermsHotel>
</CommandList>
```

### StartDetailsHotel
Initiate hotel details retrieval.

**Request XML**
```xml
<CommandList>
  <StartDetailsHotel>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <RoutingId>...</RoutingId>
    <OptionId>...</OptionId>
  </StartDetailsHotel>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <StartDetailsHotel>
    <OptionId>...</OptionId>
  </StartDetailsHotel>
</CommandList>
```

### StartTermsHotel
Initiate hotel terms retrieval.

**Request XML**
```xml
<CommandList>
  <StartTermsHotel>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <RoutingId>...</RoutingId>
    <BookingProfile>...</BookingProfile>
  </StartTermsHotel>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <StartTermsHotel>
    <TFBookingReference>...</TFBookingReference>
  </StartTermsHotel>
</CommandList>
```

---

## 4. Post-Booking Commands

### ManageBookingAvailabilityPlane
Check supported post-booking updates for a supplier.

**Request XML**
```xml
<CommandList>
  <ManageBookingAvailabilityPlane>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <Supplier>[Required] Supplier identifier</Supplier>
  </ManageBookingAvailabilityPlane>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <ManageBookingAvailabilityPlane>
    <Supplier>...</Supplier>
    <ChangeOptions>[Required] Pipe-separated list (OUT_DATE, LUGGAGE, CANCEL, etc.)</ChangeOptions>
    <AuthOptionList>
      <AuthOption>
        <AuthOptionItemList>
          <AuthOptionItem><Name>...</Name><DisplayText>...</DisplayText></AuthOptionItem>
        </AuthOptionItemList>
      </AuthOption>
    </AuthOptionList>
    <DetailList>[Optional] Details that can be modified (Email, Phone, etc.)</DetailList>
  </ManageBookingAvailabilityPlane>
</CommandList>
```

### StartBookingCancelPlane
Initiate a flight cancellation.

**Request XML**
```xml
<CommandList>
  <StartBookingCancelPlane>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <TFBookingReference>[Required] Reference to cancel</TFBookingReference>
    <BookingProfile>[Optional] Custom parameters for cancellation</BookingProfile>
  </StartBookingCancelPlane>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <StartBookingCancelPlane>
    <TFBookingReference>...</TFBookingReference>
  </StartBookingCancelPlane>
</CommandList>
```

### CheckBookingCancelPlane
Poll for flight cancellation status.

**Request XML**
```xml
<CommandList>
  <CheckBookingCancelPlane>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <TFBookingReference>...</TFBookingReference>
  </CheckBookingCancelPlane>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <CheckBookingCancelPlane>
    <Status>[Required] CancelSucceeded, CancelInProgress, CancelFailed, etc.</Status>
    <SupplierConfirmationDataItemList>[Optional] Cancellation reference</SupplierConfirmationDataItemList>
  </CheckBookingCancelPlane>
</CommandList>
```

### StartManageBookingPlane
Initiate a post-booking session (equivalent to StartRouting).

**Request XML**
```xml
<CommandList>
  <StartManageBookingPlane>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <Mode>Plane</Mode>
    <Supplier>...</Supplier>
    <TFBookingReference>...</TFBookingReference>
    <AuthOption>
      <AuthOptionItemList>
        <AuthOptionItem><Name>...</Name><Value>...</Value></AuthOptionItem>
      </AuthOptionItemList>
    </AuthOption>
    <Timeout>...</Timeout>
    <BookingProfile>...</BookingProfile>
  </StartManageBookingPlane>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <StartManageBookingPlane>
    <RoutingId>...</RoutingId>
    <RouterList>...</RouterList>
    <Summary>...</Summary>
  </StartManageBookingPlane>
</CommandList>
```

### StartBookingCancelHotel
Initiate a hotel cancellation.

**Request XML**
```xml
<CommandList>
  <StartBookingCancelHotel>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <TFBookingReference>...</TFBookingReference>
  </StartBookingCancelHotel>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <StartBookingCancelHotel>
    <TFBookingReference>...</TFBookingReference>
  </StartBookingCancelHotel>
</CommandList>
```

### CheckBookingCancelHotel
Poll for hotel cancellation status.

**Request XML**
```xml
<CommandList>
  <CheckBookingCancelHotel>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <TFBookingReference>...</TFBookingReference>
  </CheckBookingCancelHotel>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <CheckBookingCancelHotel>
    <Status>CancelSucceeded/CancelInProgress/CancelFailed</Status>
    <SupplierReference>...</SupplierReference>
  </CheckBookingCancelHotel>
</CommandList>
```

---

## 5. Utility Commands

### Login
Obtain a LoginId for subsequent requests.

**Request XML**
```xml
<CommandList>
  <Login>
    <Username>[Required] Case-insensitive username</Username>
    <Password>[Required] Password</Password>
  </Login>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <Login>
    <LoginId>[Required] The generated or existing LoginId</LoginId>
  </Login>
</CommandList>
```

### GetCurrencies
Retrieve a list of world currencies and their USD rates.

**Request XML**
```xml
<CommandList>
  <GetCurrencies>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
  </GetCurrencies>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <GetCurrencies>
    <CurrencyList>
      <Currency>
        <Name>...</Name>
        <Code>...</Code>
        <UsdRate>...</UsdRate>
      </Currency>
    </CurrencyList>
  </GetCurrencies>
</CommandList>
```

### ResolveLocation
Resolve a textual location name to Travelfusion IDs and codes.

**Request XML**
```xml
<CommandList>
  <ResolveLocation>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <Name>[Required] Textual name of location</Name>
    <RequiredFieldList>
      <RequiredField>[Required] RecommendedDisplayText, Id, Type, Code, etc.</RequiredField>
    </RequiredFieldList>
  </ResolveLocation>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <ResolveLocation>
    <LocationList>
      <Location>
        <RecommendedDisplayText>...</RecommendedDisplayText>
        <Id>...</Id>
        <Type>City/Airport/etc.</Type>
        <Code>...</Code>
        <Country><Name>...</Name><Code>...</Code></Country>
      </Location>
    </LocationList>
  </ResolveLocation>
</CommandList>
```

### GetErrorCodes
Retrieve a list of error codes and descriptions.

**Request XML**
```xml
<CommandList>
  <GetErrorCodes>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
  </GetErrorCodes>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <GetErrorCodes>
    <ErrorCodeGroupList>
      <ErrorCodeGroup>
        <Name>...</Name>
        <Code>...</Code>
        <Description>...</Description>
        <ErrorCodeList>
          <ErrorCode><Name>...</Name><Code>...</Code><Description>...</Description></ErrorCode>
        </ErrorCodeList>
      </ErrorCodeGroup>
    </ErrorCodeGroupList>
  </GetErrorCodes>
</CommandList>
```

### GetAirlinesData
Retrieve a list of airlines recognized by Travelfusion.

**Request XML**
```xml
<CommandList>
  <GetAirlinesData>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <TfOperatorCodeList>[Optional] Specific codes requested</TfOperatorCodeList>
    <IncludeTrainOperator>[Optional] true/false</IncludeTrainOperator>
  </GetAirlinesData>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <GetAirlinesData>
    <AirlineList>
      <Airline>
        <TFCode>...</TFCode>
        <IataCode>...</IataCode>
        <AirlineNameList>
          <AirlineName><Language>...</Language><Name>...</Name></AirlineName>
        </AirlineNameList>
      </Airline>
    </AirlineList>
  </GetAirlinesData>
</CommandList>
```

### GetAirportsData
Retrieve a list of airports recognized by Travelfusion.

**Request XML**
```xml
<CommandList>
  <GetAirportsData>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
  </GetAirportsData>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <GetAirportsData>
    <AirportList>
      <Airport>
        <IataCode>...</IataCode>
        <Country><CountryName>...</CountryName><CountryCode>...</CountryCode></Country>
        <City><CityName>...</CityName><CityCode>...</CityCode></City>
        <AirportNameList>
          <AirportName><Language>...</Language><Name>...</Name></AirportName>
        </AirportNameList>
      </Airline>
    </AirportList>
  </GetAirportsData>
</CommandList>
```

### GetCitiesData
Retrieve a list of cities recognized by Travelfusion.

**Request XML**
```xml
<CommandList>
  <GetCitiesData>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
  </GetCitiesData>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <GetCitiesData>
    <CityList>
      <City>
        <IataCode>...</IataCode>
        <Country><CountryName>...</CountryName><CountryCode>...</CountryCode></Country>
        <CityNameList>
          <CityName><Language>...</Language><Name>...</Name></CityName>
        </CityNameList>
      </City>
    </CityList>
  </GetCitiesData>
</CommandList>
```

### GetSuppliersTravellerInfo
Retrieve age boundaries for traveller types per supplier.

**Request XML**
```xml
<CommandList>
  <GetSuppliersTravellerInfo>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
  </GetSuppliersTravellerInfo>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <GetSuppliersTravellerInfo>
    <SupplierList>
      <Supplier Name="..." Mode="...">
        <TravellerAgeList>
          <TravellerAge Type="ADULTS" Min="..." Max="..." />
        </TravellerAgeList>
      </Supplier>
    </SupplierList>
  </GetSuppliersTravellerInfo>
</CommandList>
```

### GetBranchSupplierList
Retrieve the list of active suppliers for your branch.

**Request XML**
```xml
<CommandList>
  <GetBranchSupplierList>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
  </GetBranchSupplierList>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <GetBranchSupplierList>
    <BranchSupplierList>
      <Supplier>...</Supplier>
    </BranchSupplierList>
  </GetBranchSupplierList>
</CommandList>
```

### ListSupplierRoutes
Retrieve the list of routes covered by a specific supplier.

**Request XML**
```xml
<CommandList>
  <ListSupplierRoutes>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <Supplier>[Required] Supplier identifier</Supplier>
    <OneWayOnlyAirportRoutes>[Optional] true/false (default true)</OneWayOnlyAirportRoutes>
  </ListSupplierRoutes>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <ListSupplierRoutes>
    <RouteList>
      <AirportRoutes>LUXYYT AEPGIB ...</AirportRoutes>
      <CityRoutes>TYOPAR NYCPAR ...</CityRoutes>
    </RouteList>
  </ListSupplierRoutes>
</CommandList>
```

### GetHotelIdList
Retrieve a list of hotel IDs available for export.

**Request XML**
```xml
<CommandList>
  <GetHotelIdList>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <IsTest>[Required] true/false</IsTest>
  </GetHotelIdList>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <GetHotelIdList>
    <HotelIdList>ID1,ID2,...</HotelIdList>
  </GetHotelIdList>
</CommandList>
```

### GetHotelDetails
Retrieve detailed information for a specific hotel.

**Request XML**
```xml
<CommandList>
  <GetHotelDetails>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <HotelId>[Required] Travelfusion Hotel ID</HotelId>
  </GetHotelDetails>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <GetHotelDetails>
    <Hotel>
      <HotelId>...</HotelId>
      <Name>...</Name>
      <Address>...</Address>
      <City>...</City>
      <Country>...</Country>
      <StarRating>...</StarRating>
      <Description>...</Description>
      <ImageList><Image>...</Image></ImageList>
      <FacilityList><Facility>...</Facility></FacilityList>
    </Hotel>
  </GetHotelDetails>
</CommandList>
```

### GetMultipleHotelDetails
Retrieve detailed information for multiple hotels in one request.

**Request XML**
```xml
<CommandList>
  <GetMultipleHotelDetails>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <HotelIdList>[Required] Comma-separated list of Hotel IDs</HotelIdList>
  </GetMultipleHotelDetails>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <GetMultipleHotelDetails>
    <HotelList>
      <Hotel>...</Hotel>
    </HotelList>
  </GetMultipleHotelDetails>
</CommandList>
```

### NewPassword
Change your account password.

**Request XML**
```xml
<CommandList>
  <NewPassword>
    <Username>...</Username>
    <PasswordCurrent>...</PasswordCurrent>
    <PasswordNew>...</PasswordNew>
  </NewPassword>
</CommandList>
```

### GetPasswordExpiryPolicy
Retrieve password expiry details.

**Request XML**
```xml
<CommandList>
  <GetPasswordExpiryPolicy>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
  </GetPasswordExpiryPolicy>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <GetPasswordExpiryPolicy>
    <ChangedAt>dd/mm/yyyy-hh:mm</ChangedAt>
    <ExpiresAt>dd/mm/yyyy-hh:mm</ExpiresAt>
  </GetPasswordExpiryPolicy>
</CommandList>
```

### ProcessCardVerification
Submit return URL and get redirect URL for card verification.

**Request XML**
```xml
<CommandList>
  <ProcessCardVerification>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <Command>setclientreturnurl</Command>
    <TFBookingReference>...</TFBookingReference>
    <ReturnUrl>[Required] URL to return user to after verification</ReturnUrl>
  </ProcessCardVerification>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <ProcessCardVerification>
    <CardVerificationData>
      <VerificationType>url</VerificationType>
      <Url>[Required] URL to redirect user to</Url>
    </CardVerificationData>
  </ProcessCardVerification>
</CommandList>
```

### GetExtraServiceCharge
Retrieve extra service charges (Deprecated).

**Request XML**
```xml
<CommandList>
  <GetExtraServiceCharge>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <SupplierList><Supplier>...</Supplier></SupplierList>
  </GetExtraServiceCharge>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <GetExtraServiceCharge>
    <Supplier>
      <Name>...</Name>
      <Service>
        <ServiceName>Baggage/Meal/etc.</ServiceName>
        <ChargeList><Charge>...</Charge></ChargeList>
      </Service>
    </Supplier>
  </GetExtraServiceCharge>
</CommandList>
```

### CalculateExtraServiceCharge
Calculate extra service charges (Deprecated).

**Request XML**
```xml
<CommandList>
  <CalculateExtraServiceCharge>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <Supplier>...</Supplier>
    <CalculationProfile>...</CalculationProfile>
  </CalculateExtraServiceCharge>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <CalculateExtraServiceCharge>
    <Service><ServiceName>...</ServiceName><Charge>...</Charge></Service>
    <TotalCharge>...</TotalCharge>
  </CalculateExtraServiceCharge>
</CommandList>
```

---

## 6. Car Commands

### StartRoutingCar
Initiate a car rental search.

**Request XML**
```xml
<CommandList>
  <StartRoutingCar>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <Pickup><Descriptor>...</Descriptor><Type>...</Type><Radius>...</Radius></Pickup>
    <Setdown>...</Setdown>
    <PickupDates><DateOfSearch>...</DateOfSearch></PickupDates>
    <SetdownDates><DateOfSearch>...</DateOfSearch></SetdownDates>
    <SupplierList><Supplier>...</Supplier></SupplierList>
    <Timeout>...</Timeout>
    <TravellerList><Traveller><Age>...</Age></Traveller></TravellerList>
    <IncrementalResults>...</IncrementalResults>
    <BookingProfile>...</BookingProfile>
    <PerformSearch>...</PerformSearch>
  </StartRoutingCar>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <StartRoutingCar>
    <RoutingId>...</RoutingId>
    <RouterList>
      <Router>
        <Supplier>...</Supplier>
        <Vendor><Name>...</Name><Url>...</Url></Vendor>
        <Complete>...</Complete>
        <RequestedLocations>...</RequestedLocations>
      </Router>
    </RouterList>
  </StartRoutingCar>
</CommandList>
```

### CheckRoutingCar
Poll for car rental search results.

**Request XML**
```xml
<CommandList>
  <CheckRoutingCar>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <RoutingId>...</RoutingId>
  </CheckRoutingCar>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <CheckRoutingCar>
    <RoutingId>...</RoutingId>
    <RouterList>
      <Router>
        <ResultList>
          <Result>
            <Id>...</Id>
            <PickupList><Pickup><Price>...</Price><Location>...</Location></Pickup></PickupList>
            <AcrissVehicleType>...</AcrissVehicleType>
            <Make>...</Make>
            <Model>...</Model>
          </Result>
        </ResultList>
        <LocationDetailsList>...</LocationDetailsList>
      </Router>
    </RouterList>
  </CheckRoutingCar>
</CommandList>
```

### ProcessDetailsCar
Retrieve handoff data for a selected car.

**Request XML**
```xml
<CommandList>
  <ProcessDetailsCar>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <RoutingId>...</RoutingId>
    <ResultId>...</ResultId>
    <PickupId>...</PickupId>
    <SetdownId>...</SetdownId>
    <HandoffParametersOnly>...</HandoffParametersOnly>
  </ProcessDetailsCar>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <ProcessDetailsCar>
    <SupplierHandoffData>
      <Method>POST/GET</Method>
      <Url>...</Url>
      <ParameterList><Parameter><Name>...</Name><Value>...</Value></Parameter></ParameterList>
    </SupplierHandoffData>
  </ProcessDetailsCar>
</CommandList>
```

---

## 7. PrePackaged Commands

### GetPrePackagedSupplierSummary
Retrieve summary of pre-packaged suppliers and routes.

**Request XML**
```xml
<CommandList>
  <GetPrePackagedSupplierSummary>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
  </GetPrePackagedSupplierSummary>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <GetPrePackagedSupplierSummary>
    <PrePackagedSupplierSummaryList>
      <PrePackagedSupplierSummary>
        <Supplier>...</Supplier>
        <SupportedDurationList>...</SupportedDurationList>
        <RouteList>
          <Route>
            <Origin><Code>...</Code></Origin>
            <Destination><Code>...</Code></Destination>
          </Route>
        </RouteList>
      </PrePackagedSupplierSummary>
    </PrePackagedSupplierSummaryList>
  </GetPrePackagedSupplierSummary>
</CommandList>
```

### StartRoutingPrePackaged
Initiate a pre-packaged holiday search.

**Request XML**
```xml
<CommandList>
  <StartRoutingPrePackaged>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <Origin><Descriptor>...</Descriptor><Type>...</Type></Origin>
    <Destination>...</Destination>
    <NumberOfAdults>...</NumberOfAdults>
    <DepartureDates><DateOfSearch>...</DateOfSearch></DepartureDates>
    <Duration><Type>...</Type><Quantity>...</Quantity></Duration>
    <SupplierList><Supplier>...</Supplier></SupplierList>
    <Timeout>...</Timeout>
  </StartRoutingPrePackaged>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <StartRoutingPrePackaged>
    <RoutingId>...</RoutingId>
    <RouterList>...</RouterList>
  </StartRoutingPrePackaged>
</CommandList>
```

### CheckRoutingPrePackaged
Poll for pre-packaged holiday search results.

**Request XML**
```xml
<CommandList>
  <CheckRoutingPrePackaged>
    <XmlLoginId>...</XmlLoginId>
    <LoginId>...</LoginId>
    <RoutingId>...</RoutingId>
  </CheckRoutingPrePackaged>
</CommandList>
```

**Response XML**
```xml
<CommandList>
  <CheckRoutingPrePackaged>
    <RoutingId>...</RoutingId>
    <RouterList>
      <Router>
        <ResultList>
          <Result>
            <Id>...</Id>
            <FlightResultId>...</FlightResultId>
            <HotelResultId>...</HotelResultId>
            <Price>...</Price>
            <SupplierHandoffData>...</SupplierHandoffData>
          </Result>
        </ResultList>
        <FlightResultList>...</FlightResultList>
        <HotelResultList>...</HotelResultList>
      </Router>
    </RouterList>
  </CheckRoutingPrePackaged>
</CommandList>
```
