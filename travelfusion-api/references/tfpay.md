# tfPay Reference

## Table of Contents
- [tfPay Overview](#tfpay-overview)
- [tfPay Deposit](#tfpay-deposit)
- [tfPay Credit](#tfpay-credit)
- [tfMerchant](#tfmerchant)
- [tfVPay (Virtual Credit Cards)](#tfvpay-virtual-credit-cards)
  - [CreatePrepayVirtualCard](#createprepayvirtualcard)
  - [CancelPrepayVirtualCard](#cancelprepayvirtualcard)
  - [VCC Lifecycle Management](#vcc-lifecycle-management)

## tfPay Overview
tfPay is a payment solution where Travelfusion manages the payment and settlement for each booking. It offers several models to facilitate transactions with suppliers:
- **tfPay Deposit**: Pre-funded account.
- **tfPay Credit**: Post-paid account based on credit evaluation.
- **tfMerchant**: Travelfusion acts as the merchant of record.
- **tfVPay**: Standalone Virtual Credit Card (VCC) API.

## tfPay Deposit
In the Deposit model, the customer sets up a deposit account with Travelfusion in a chosen currency.
- **Mechanism**: The booking amount is deducted from the deposit balance.
- **Initial Deposit**: Travelfusion requires an initial deposit of EUR/GBP 5,000.00.
- **Transparency**: Online reports (reports.travelfusion.com) provide 24/7 access to account activity and balances.
- **Monitoring**: Travelfusion monitors account states and provides automated alerts if funds fall into the "red zone."

## tfPay Credit
The Credit option functions similarly to the Deposit option but does not require advance funding.
- **Evaluation**: Available after evaluation by the Travelfusion Finance Team.
- **Requirements**:
  1. Estimated booking numbers and monthly spending.
  2. A bank guarantee.
- **Settlement**: Customers clear their credit in specific periods or upon reaching a specific credit limit.

## tfMerchant
In this option, Travelfusion acts as the merchant processing the card submitted at the time of booking.
- **Functionality**: Travelfusion settles directly with each supplier.
- **Configuration**: Managed on a per-supplier basis.
- **API Indicators**: When active, a `SupplierInfo` item is returned at `ProcessTerms`:
```xml
<SupplierInfoList>
  <SupplierInfo>
    <DisplayName>Merchant Booking</DisplayName>
    <InfoType>text</InfoType>
    <Info>The booking is being processed through the merchant system</Info>
  </SupplierInfo>
</SupplierInfoList>
```
- **Fees**: Includes Merchant Fees, Handling Fees for Card Acceptance (e.g., 3% for Corporate, 5% for Amex), and Currency Exchange fees (1.5%).

## tfVPay (Virtual Credit Cards)
tfVPay is a standalone API for creating and managing Virtual Credit Cards, available to tfPay customers.

### CreatePrepayVirtualCard
Use this command to generate a new VCC.

**Request Fields:**
- `XmlLoginId`: Customer login ID.
- `LoginId`: End user login ID.
- `Locator` (Optional): Alpha-numeric reference (up to 128 chars).
- `ExpirationTime`: Format `dd/mm/yyyy`.
- `Currency`: Three-letter code (e.g., GBP).
- `Amount`: Scaled to 2 decimal places.

**Request Example:**
```xml
<CommandList>
  <CreatePrepayVirtualCard>
    <XmlLoginId>****</XmlLoginId>
    <LoginId>*****</LoginId>
    <Locator>TEST123</Locator>
    <ExpirationTime>01/12/2021</ExpirationTime>
    <Currency>GBP</Currency>
    <Amount>100.00</Amount>
  </CreatePrepayVirtualCard>
</CommandList>
```

**Response Example:**
```xml
<CommandList>
  <CreatePrepayVirtualCard>
    <LoginId>********</LoginId>
    <Reference>0VR9VWYWP5</Reference>
    <Locator>TEST123</Locator>
    <Credit>
      <Amount>100.00</Amount>
      <Currency>GBP</Currency>
    </Credit>
    <Card>
      <Number>5275470000008545</Number>
      <SecurityCode>333</SecurityCode>
      <ExpiryDate>03/22</ExpiryDate>
      <CardType>MasterCard</CardType>
    </Card>
    <Accounts>
      <Account Currency="EUR" Amount="750.60" Flags="WarningThreshold"/>
    </Accounts>
  </CreatePrepayVirtualCard>
</CommandList>
```

### CancelPrepayVirtualCard
Use this command to cancel an existing VCC.

**Request Example:**
```xml
<CommandList>
  <CancelPrepayVirtualCard>
    <XmlLoginId>*******</XmlLoginId>
    <LoginId>*************</LoginId>
    <Reference>[THE_REF_RETURNED_IN_CREATE_CARD_RESPONSE]</Reference>
  </CancelPrepayVirtualCard>
</CommandList>
```

### VCC Lifecycle Management
- **Insufficient Funds**: If the prepaid account lacks funds, the API returns error code `3-115-10855`.
- **Cancellation Restrictions**: A VCC cannot be cancelled if:
  - It has pending charges or has been authorized/charged (Error `3-115-10859`).
  - The booking is partially reconciled, reconciled, or refunded.
  - The booking has already been cancelled.
