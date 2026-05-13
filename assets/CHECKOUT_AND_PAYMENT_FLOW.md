# Checkout, Payment & Order Management Flow

This document describes the complete checkout process, payment gateway integrations, and order management system for the Yomilk Store application.

---

## Table of Contents

1. [Overview](#overview)
2. [Supported Payment Gateways](#supported-payment-gateways)
3. [Checkout Flow (Step-by-Step)](#checkout-flow-step-by-step)
4. [Payment Gateway Implementations](#payment-gateway-implementations)
5. [Data Flow: Cart → Checkout → Payment → Order](#data-flow-cart--checkout--payment--order)
6. [Order Status Management](#order-status-management)
7. [API Endpoints Reference](#api-endpoints-reference)
8. [Key Files Reference](#key-files-reference)

---

## Overview

The checkout system uses a **5-step stepper workflow** implemented in the cart component. It supports multiple payment gateways with different integration patterns:

- **Redirect-based**: PayNow
- **QR Code + Polling**: InnBucks
- **USSD/Mobile Money**: EcoCash
- **Offline**: Cash on Delivery, Account Balance

---

## Supported Payment Gateways

| Gateway | Type | Availability | Integration Pattern |
|---------|------|--------------|---------------------|
| **PayNow** | Online Payment | All users | Redirect to payment page → callback |
| **InnBucks** | Mobile Money (QR) | All users | Display QR code → poll for confirmation |
| **EcoCash** | Mobile Money (USSD) | All users | Submit phone number → offline payment |
| **Cash on Delivery** | Offline | Registered users only | No online processing |
| **Account Balance** | Credit-based | Registered users only | Deduct from account |

---

## Checkout Flow (Step-by-Step)

### Step 1: Personal Information

**Fields collected:**
- First Name, Last Name, Second Name
- Email Address
- Mobile Number (with country code validation)
- Company Name (optional)

**Behavior:**
- Auto-populated from user profile if logged in
- All required fields must be validated before proceeding

```
Component: src/app/features/cart/cart.component.ts (lines 129-151)
```

---

### Step 2: Billing & Shipping Address

**Billing Address Fields:**
- Address Line 1 & 2
- Country, City, Suburb
- Country Code & Name

**Shipping Address:**
- Option: "Use separate shipping address" checkbox
- If unchecked: billing address is used for shipping
- If checked: additional shipping address fields appear

**Data Source:**
- Delivery zones loaded from API: `GET /DeliveryZones/Places`

```
Component: src/app/features/cart/cart.component.ts (lines 70-118)
```

---

### Step 3: Payment Method Selection

**UI:** Radio button selection with payment gateway logos

**Available Methods by User Type:**

| User Type | Available Methods |
|-----------|-------------------|
| Visitor (Guest) | PayNow, InnBucks, EcoCash |
| Registered User | PayNow, InnBucks, EcoCash, Cash on Delivery, Account |

**Conditional Fields:**
- EcoCash: Requires phone number input when selected
- Account: Displays current account balance

```
Component: src/app/features/cart/cart.component.html (lines 438-558)
```

---

### Step 4: Order Processing

**Process:**
1. **Cart Preview**: Calls `/StoreInvoices/Carts` to get final totals
2. **Confirmation Dialog**: Displays line items, VAT, delivery charges, total
3. **Payment Processing**: Executes payment based on selected gateway
4. **Loading State**: Spinner animation during processing

```
Component: src/app/features/cart/cart.component.ts (lines 373-620)
```

---

### Step 5: Order Confirmation

**Success State:**
- Displays success message
- Option to continue shopping
- For registered users: link to invoice details

**Error State:**
- Displays error message
- Retry button available

**Navigation:**
- Registered users redirected to: `/profile/invoice-detail?invoiceNum=<number>`

```
Component: src/app/features/cart/cart.component.html (lines 652-683)
```

---

## Payment Gateway Implementations

### 1. PayNow (Redirect-Based)

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   User clicks   │───▶│  API: Initiate  │───▶│ Redirect to     │
│   "Pay Now"     │    │  Payment        │    │ PayNow page     │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                                                      │
                              ┌───────────────────────┘
                              ▼
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│  Order Created  │◀───│  Check Status   │◀───│ User completes  │
│  (Success)      │    │  (Poll API)     │    │ payment         │
└─────────────────┘    └─────────────────┘    └─────────────────┘
```

**API Endpoint:**
```http
POST /StoreInvoices/PayNow/InitiatePayment
```

**Request Payload:**
```json
{
  "cartId": "string",
  "returnUrl": "https://yoursite.com/check-order"
}
```

**Response:**
```json
{
  "redirectLink": "https://paynow.co.zw/...",
  "invoiceNum": "INV-001",
  "paymentReference": "PAY-REF-123",
  "pollUrl": "https://api.paynow.co.zw/status/..."
}
```

**Flow:**
1. User confirms order at Step 4
2. Frontend calls `cartService.createOrderPayNow(payload)`
3. API returns `redirectLink` and `pollUrl`
4. Order saved to localStorage as `activeOrder`
5. Browser opens PayNow page in new tab
6. User completes payment on PayNow
7. User redirected to `/check-order?ref=<reference>`
8. Frontend polls status until "Paid"
9. Order finalized via `cartService.createOrderApi()`

**Key Code:**
```typescript
// cart.service.ts (lines 275-277)
createOrderPayNow(data: any): Observable<any> {
  return this.http.post(`${this.apiUrl}StoreInvoices/PayNow/InitiatePayment`, data);
}
```

---

### 2. InnBucks (QR Code + Polling)

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│  User selects   │───▶│  API: Get       │───▶│ Display QR Code │
│  InnBucks       │    │  Payment Code   │    │ + Payment Code  │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                                                      │
         ┌────────────────────────────────────────────┘
         ▼
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│ Poll every 15s  │───▶│ Status =        │───▶│  Create Order   │
│ (max 10 times)  │    │ "Claimed"?      │    │  (Success)      │
└─────────────────┘    └─────────────────┘    └─────────────────┘
```

**API Endpoints:**

1. **Get Payment Code:**
```http
POST /StoreInvoices/InnBucks/GetPaymentCode
```

**Response:**
```json
{
  "code": "123456",
  "qrCode": "data:image/png;base64,...",
  "invoice": {
    "paymentReference": "INB-REF-123"
  }
}
```

2. **Poll Status:**
```http
POST /InnBucks/EnquireCode
{
  "code": "123456",
  "reference": "INB-REF-123"
}
```

**Status Values:**
- `"Claimed"` = Payment successful → create order
- Other = Still pending → continue polling

**Polling Configuration:**
- Interval: 15 seconds (configurable via `environment.innbucksInterval`)
- Max attempts: 10 (150 seconds total timeout)

**Flow:**
1. User confirms order at Step 4
2. Frontend calls `cartService.createOrderApiInnBucks(payload)`
3. API returns payment code + QR code image
4. UI displays QR code and payment code
5. User scans QR with InnBucks app OR dials `*569#` and enters code
6. Frontend polls `/InnBucks/EnquireCode` every 15 seconds
7. When status = "Claimed", order is created
8. On timeout or error, retry option shown

**Key Code:**
```typescript
// cart.component.ts (lines 408-472)
pollCode(code: string, reference: string) {
  let attemptCount = 0;
  const maxAttempts = 10;

  this.innBucksPolling$ = interval(environment.innbucksInterval).pipe(
    takeWhile(() => attemptCount < maxAttempts),
    switchMap(() => this.cartService.enquireInnBucksCode({ code, reference }))
  ).subscribe(response => {
    if (response.status === 'Claimed') {
      this.createOrder();
    }
    attemptCount++;
  });
}
```

---

### 3. EcoCash (Mobile Money / USSD)

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│  User enters    │───▶│  API: Create    │───▶│ Order Created   │
│  phone number   │    │  Order          │    │ (Awaiting Pay)  │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                                                      │
                              ┌───────────────────────┘
                              ▼
                       ┌─────────────────┐
                       │ User pays via   │
                       │ EcoCash USSD    │
                       │ (offline)       │
                       └─────────────────┘
```

**API Endpoint:**
```http
POST /StoreInvoices
```

**Request Payload:**
```json
{
  "cartId": "string",
  "paymentMethod": "Ecocash",
  "paymentPhoneNumber": "+263771234567"
}
```

**Requirements:**
- Valid EcoCash phone number (international format)
- Minimum order amount: $15 USD

**Flow:**
1. User selects EcoCash at Step 3
2. EcoCash phone number field appears (required)
3. Mobile number auto-syncs to EcoCash field
4. User confirms order at Step 4
5. Frontend calls `cartService.createOrderApi(payload)`
6. Order created immediately (no polling)
7. User completes EcoCash payment offline via USSD
8. Order confirmation displayed

**Note:** No real-time payment verification. Order is created with "Awaiting Payment" status.

---

### 4. Cash on Delivery

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│  User selects   │───▶│  API: Create    │───▶│ Order Created   │
│  COD            │    │  Order          │    │ (Ready for      │
└─────────────────┘    └─────────────────┘    │  Delivery)      │
                                              └─────────────────┘
                                                      │
                              ┌───────────────────────┘
                              ▼
                       ┌─────────────────┐
                       │ Payment         │
                       │ collected at    │
                       │ delivery        │
                       └─────────────────┘
```

**API Endpoint:**
```http
POST /StoreInvoices
```

**Request Payload:**
```json
{
  "cartId": "string",
  "paymentMethod": "CashOnDelivery"
}
```

**Requirements:**
- User must be registered (not available for guests)
- Valid delivery address

**Flow:**
1. User selects "Cash on Delivery" at Step 3 (only visible for registered users)
2. User proceeds through checkout
3. Frontend calls `cartService.createOrderApi(payload)`
4. Order created with "Cash on Delivery" status
5. Payment collected at delivery

---

### 5. Account Balance (Pay on Account)

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│  User selects   │───▶│  API: Create    │───▶│ Order Created   │
│  Account        │    │  Order (deduct  │    │ (Confirmed)     │
│  (shows balance)│    │  from balance)  │    │                 │
└─────────────────┘    └─────────────────┘    └─────────────────┘
```

**API Endpoint:**
```http
POST /StoreInvoices
```

**Request Payload:**
```json
{
  "cartId": "string",
  "paymentMethod": "Account"
}
```

**Requirements:**
- User must be registered
- Sufficient account balance

**Account Balance Display:**
```
"Available Account Balance: $XXX.XX"
```

**Balance Source:**
```http
GET /StoreBusinessPartners/{cardCode}
```

**Flow:**
1. User selects "Account" payment method
2. Current balance displayed in UI
3. User proceeds through checkout
4. Frontend calls `cartService.createOrderApi(payload)`
5. API deducts amount from account balance
6. Order confirmed immediately

---

## Data Flow: Cart → Checkout → Payment → Order

### Cart Management

**Service:** `CartService`
**Location:** `src/app/core/services/cart/cart.service.ts`

**State:**
```typescript
cartItems$: BehaviorSubject<any[]>   // Observable cart items
cartTotal$: BehaviorSubject<number>  // Observable cart total
```

**Operations:**
| Method | Description |
|--------|-------------|
| `addToCart(item, uom)` | Add or increment item quantity |
| `removeFromCart(index)` | Decrement or remove item |
| `clearCart()` | Clear all items |
| `getCartTotal()` | Calculate total with VAT |

**Storage:** LocalStorage key `'cart'` persists cart between sessions

### Order Preview (Cart Confirmation)

**Endpoint:**
```http
POST /StoreInvoices/Carts
```

**Request:**
```json
{
  "docCurrency": "USD",
  "comments": "",
  "paymentMethod": "PayNow",
  "documentLines": [
    {
      "lineNum": 0,
      "itemCode": "MILK-001",
      "itemDescription": "Fresh Milk 1L",
      "quantity": 2,
      "priceAfterVAT": 5.00,
      "warehouseCode": "WH01",
      "vatGroup": "V15",
      "vatRate": 15,
      "uoMEntry": 1,
      "uoMCode": "LTR"
    }
  ],
  "billToAddress": {
    "firstName": "John",
    "lastName": "Doe",
    "addressLine1": "123 Main St",
    "city": "Harare",
    "country": "Zimbabwe",
    "phoneNumber": "+263771234567"
  },
  "shipToAddress": { ... },
  "paymentPhoneNumber": "+263771234567",
  "returnUrl": "https://yomilk.com/check-order"
}
```

**Response:**
```json
{
  "cartId": "CART-123",
  "documentLines": [
    {
      "lineNum": 0,
      "itemCode": "MILK-001",
      "itemDescription": "Fresh Milk 1L",
      "quantity": 2,
      "lineTotal": 10.00,
      "vatAmount": 1.50,
      "priceAfterVAT": 5.00
    }
  ],
  "additionalExpenses": [
    {
      "lineNum": 0,
      "description": "Delivery",
      "amount": 3.00,
      "lineTotalAfterVAT": 3.45
    }
  ],
  "docCurrency": "USD",
  "docTotal": 14.95,
  "vatTotal": 1.95,
  "cartTime": "2024-01-15T10:30:00Z"
}
```

### Order Creation

**Endpoints by Payment Method:**

| Payment Method | Endpoint |
|----------------|----------|
| PayNow | `POST /StoreInvoices/PayNow/InitiatePayment` |
| InnBucks | `POST /StoreInvoices/InnBucks/GetPaymentCode` |
| EcoCash | `POST /StoreInvoices` |
| Cash on Delivery | `POST /StoreInvoices` |
| Account | `POST /StoreInvoices` |

**Order Creation Payload:**
```json
{
  "cartId": "CART-123"
}
```

**Response:**
```json
{
  "docEntry": 12345,
  "invoiceNum": "INV-001",
  "docCurrency": "USD",
  "docTotal": 14.95,
  "docStatus": "Open",
  "paymentMethod": "PayNow",
  "createdAt": "2024-01-15T10:35:00Z"
}
```

---

## Order Status Management

### Status by Payment Method

| Payment Method | Initial Status | Final Status |
|----------------|----------------|--------------|
| PayNow | Pending Payment | Paid (after callback) |
| InnBucks | Pending Payment | Paid (after polling confirms) |
| EcoCash | Awaiting Payment | Paid (after offline payment) |
| Cash on Delivery | Ready for Delivery | Paid (at delivery) |
| Account | Order Confirmed | Paid (immediate) |

### Order Confirmation Page

**Component:** `CheckOrderComponent`
**Location:** `src/app/features/check-order/check-order.component.ts`

**URL:** `/check-order?ref=<paymentReference>`

**Process:**
1. Receives payment reference from query params
2. Retrieves stored order from localStorage (`activeOrder`)
3. For PayNow: polls status until "Paid"
4. Calls `createOrderApi()` to finalize order
5. Displays success or error state
6. Clears localStorage on success

---

## API Endpoints Reference

### Order & Invoice Management

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/StoreInvoices` | POST | Create order |
| `/StoreInvoices/{docEntry}` | GET | Get order details |
| `/StoreInvoices/Carts` | POST | Preview order (get totals) |

### PayNow

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/StoreInvoices/PayNow/InitiatePayment` | POST | Initiate payment |
| `<pollUrl>` | GET | Check payment status |

### InnBucks

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/StoreInvoices/InnBucks/GetPaymentCode` | POST | Get payment code + QR |
| `/InnBucks/EnquireCode` | POST | Poll payment status |

### Account/Wallet

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/StoreBusinessPartners/{cardCode}` | GET | Get account balance |
| `/StoreIncomingPayments` | POST | Create payment |

### Delivery

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/DeliveryZones/Places` | GET | Get delivery zones/locations |

---

## Key Files Reference

| File | Purpose |
|------|---------|
| `src/app/features/cart/cart.component.ts` | Main checkout logic & payment handling |
| `src/app/features/cart/cart.component.html` | Checkout UI with stepper |
| `src/app/core/services/cart/cart.service.ts` | Cart management & order API calls |
| `src/app/features/check-order/check-order.component.ts` | Payment callback handler |
| `src/app/components/confirm-cart/confirm-cart.component.ts` | Order preview dialog |
| `src/environments/environment.ts` | API URLs & configuration |

---

## Configuration

| Setting | Value | Description |
|---------|-------|-------------|
| API Base URL | `https://yomilk.erpona.com:8092/api/` | Backend API endpoint |
| InnBucks Poll Interval | 30 seconds | Time between status checks |
| Minimum Order (EcoCash) | $15 USD | Minimum order amount |
| Default Currency | USD | Document currency |

---

## Error Handling

- **SweetAlert2** for modal notifications (success, error, warning)
- **Toast notifications** for info messages
- **Retry logic** for failed payments
- **Form validation** before submission
- **HTTP interceptors** for authentication errors
- **Polling timeout** (150 seconds for InnBucks)

---

## Analytics Integration

Events tracked via Google Analytics & Meta Pixel:

| Event | Trigger |
|-------|---------|
| `add_to_cart` | Item added to cart |
| `remove_from_cart` | Item removed from cart |
| `begin_checkout` | User starts checkout |
| `purchase` | Order completed successfully |

---

## Security

- **Bearer token authentication** via HTTP interceptors
- **Session management** for guest/cash customers
- **Phone number validation** (international format)
- **Sensitive data** stored temporarily in localStorage
- **HTTPS** for all API communications
