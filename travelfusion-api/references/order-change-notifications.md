# TF Order Change Notification Reference

## Overview
The TF Order Change Notification API (tfOrderChangeNotification) allows customers to monitor and retrieve changes to bookings, such as schedule changes, cancellations, or modifications made by travellers directly with the airline. 

The API follows a polling-based workflow rather than a push-based webhook system. It ensures that systems are updated with the latest booking details without being spammed by irrelevant data.

## Setup
Based on the provided documentation, the API is implemented via a polling mechanism using XML commands. There is no mention of webhook endpoint configuration in the standard Direct Connect XML API source. 

To implement the notification flow, you must integrate the following three commands into your scheduled synchronization process:
1. `GetBookingUpdates`
2. `GetLatestBookingDetails`
3. `AcknowledgeBookingUpdates`

## Event Types
Notifications are triggered by changes or cancellations originating from two primary sources:
- **Supplier**: Changes made by the airline (e.g., schedule changes, cancellations).
- **Travelfusion**: Changes processed through Travelfusion's systems.

The API filters these events to provide a distilled list of only relevant booking updates.

## Payload Structure

### 1. GetBookingUpdates Response
This payload identifies which bookings have changed.

**Key Attributes:**
- `timeOfEvent`: Timestamp of the change.
- `sourceOfEvent`: "Supplier" or "Travelfusion".
- `ackToken`: A unique token required to acknowledge the update later.
- `tfBookingReference`: The Travelfusion reference for the booking.
- `supplierReference`: The airline PNR.

**Example:**
```xml
<Booking 
  timeOfEvent="27/12/2023-10:34" 
  sourceOfEvent="Supplier" 
  ackToken="34e63620-94fa-45e2-86fb-82c98797405b" 
  parentBranchId="[Parent Branch Id]" 
  branchId="[Branch Id]" 
  branchName="[Branch Name]" 
  tfBookingReference="[Travelfusion Booking Reference]" 
  supplierReference="[Supplier PNR]" 
  supplierName="[Supplier Name]" 
/>
```

### 2. GetLatestBookingDetails Response
This payload provides the full, updated state of the booking.

**Booking Statuses:**
- `Pending`: Supplier system is currently updating.
- `OnHold`: Flights/ancillaries reserved but not yet charged.
- `Ticketed`: Payment taken and tickets/EMDs issued.
- `Cancelled`: Booking has been cancelled.

**Structure:**
The response follows the standard `GetBookingDetails` structure, including `Router`, `GroupList`, `BookingProfile`, `TicketInfo`, and `EmdList`.

## Handling
To process incoming notifications, follow this three-step workflow:

### Step 1: Request Updates
Periodically call `GetBookingUpdates` to retrieve a list of bookings that have changed or been cancelled.

### Step 2: Retrieve Latest Details
For each booking returned in Step 1, call `GetLatestBookingDetails` using the `TFBookingReference` or `SupplierReference`.
- Use this data to update your internal inventory and records.
- Handle EMD data, status changes, and segment modifications as provided in the detailed breakdown.

### Step 3: Acknowledge Updates
Call `AcknowledgeBookingUpdates` with the `ackToken` for each processed booking. This informs Travelfusion that the updates have been successfully ingested.

**Acknowledge Request Example:**
```xml
<CommandList>
  <AcknowledgeBookingUpdates>
    <XmlLoginId>[Login Id]</XmlLoginId>
    <LoginId>[Login Id]</LoginId>
    <BookingList>
      <Booking token="34e63620-94fa-45e2-86fb-82c98797405b"/>
    </BookingList>
  </AcknowledgeBookingUpdates>
</CommandList>
```

**Note on Reliability:** If the flow is interrupted, you can rerun the steps. Bookings remain in the update list until they are explicitly acknowledged.
