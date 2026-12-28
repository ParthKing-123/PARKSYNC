# ParkSync Enterprise Readiness & Deployment Roadmap
**System Architecture, Feature Matrix & Production Transformation Blueprint**

---

## 1. Executive Summary & Current State Audit

ParkSync has a solid architectural core:
- **Mobile Client**: Flutter application supporting Android, iOS, and Web, with a custom Neumorphic Butter (`#FFEFB3`) & Forest Green (`#013E37`) design system.
- **Backend Service**: Node.js with TypeScript and Express.js, using Prisma ORM.
- **Spatial Database**: PostgreSQL 16 extended with PostGIS for geo-spatial coordinates (`geometry(Point, 4326)`).
- **Authentication**: 4-digit SMS OTP verification via MessageCentral with fallback password login.
- **Backoffice**: Super Admin developer console for KYC document review ($\le 5\text{ MB}$ validation) and facility approvals.

### Current Production Gaps Identified:
1. **Real-Time Asynchrony**: Booking requests and approvals require manual page refreshes or polling. No WebSockets or Push Notifications are active.
2. **Financial Transactions**: Payments and payouts are currently simulated via mock transaction IDs; no live payment gateway or escrow ledger exists.
3. **Hardware & Gate Integration**: No dynamic encrypted QR pass rotation, ANPR (Automatic Number Plate Recognition), or barrier relay triggers exist for gated facilities.
4. **Security & API Hardening**: Admin routes currently lack strict `ADMIN` role middleware, rate limiting is absent on SMS OTP routes, and inputs lack Zod schema validation.
5. **Architectural Separation**: Business logic is placed directly inside controllers; state management in Flutter relies on a single monolithic `UserStateService`.

---

## 2. Features to ADD (Enterprise Capabilities)

### 2.1. Real-Time Communication & Instant State Sync
* **WebSockets Engine (`Socket.io`)**:
  - Live bidirectional socket connection between Seekers, Providers, and the Super Admin.
  - Channels:
    - `provider:{providerId}`: Emits instant `booking:created` alerts with audio-visual notifications when a driver requests a bay.
    - `booking:{bookingId}`: Streams real-time state changes (`CONFIRMED`, `ACTIVE`, `REJECTED`, `COMPLETED`) to the driver.
    - `space:{spaceId}:availability`: Broadcasts live available bay decrements/increments to all active map seekers.
* **Push Notifications (Firebase Cloud Messaging - FCM & APNs)**:
  - System triggers automated background alerts:
    - *Driver*: "Host approved your booking! Tap to view gate pass."
    - *Host*: "Incoming booking request from [Driver Name] for 2 hours."
    - *Trip Warning*: "Your parking session expires in 15 minutes. Tap to extend."
    - *Overstay Notice*: "Session overtime detected. Additional hourly charge applied."

---

### 2.2. Payment Gateway, Escrow & Automated Host Payouts
* **Multi-Gateway Payment Integration (Razorpay / Cashfree / Stripe)**:
  - Direct UPI Intent flow (Google Pay, PhonePe, Paytm, BHIM) on mobile.
  - Card & Netbanking checkout with PCI-DSS compliant tokenization.
  - Dynamic UPI QR with a 5-minute countdown timer on checkout.
* **Escrow Financial Ledger**:
  - Split settlement architecture:
    - $\text{Total Paid} = \text{Base Price} + \text{Platform Fee} (10\text{--}15\%) + \text{GST} (18\%)$.
    - Platform holds funds in escrow until the session is marked `COMPLETED`.
    - Automated host payout via Razorpay Route / Cashfree Payouts directly to host's verified bank account / UPI ID.
* **Automated GST & Invoicing Engine**:
  - SAC Code 997212 (Parking Services).
  - Generates downloadable PDF tax invoices with CGST + SGST or IGST breakdowns.
* **Cancellation & Refund Rule Engine**:
  - $\ge 2\text{ hours before session}$: $100\%$ refund.
  - $1\text{ to }2\text{ hours before session}$: $75\%$ refund.
  - $< 1\text{ hour or No-Show}$: $0\%$ refund (host compensated for reserved slot).

---

### 2.3. Smart Access Control, Dynamic QR & IoT Gate Hardware
* **Dynamic Time-Rotating Encrypted QR Gate Pass**:
  - Prevents screenshot sharing or ticket fraud.
  - Gate pass QR regenerates every 30 seconds using TOTP / signed HMAC-SHA256 tokens.
  - Gate attendant or automated turnstile scanner validates signature offline/online.
* **Geofenced Automated Check-In / Check-Out**:
  - Background geofencing triggers check-in prompt when vehicle arrives within 20 meters of the bay coordinates.
  - Auto-starts billing clock upon arrival confirmation; ends upon departure.
* **ANPR (Automatic Number Plate Recognition) & Barrier Relay API**:
  - REST/MQTT webhook for commercial facilities:
    - Camera reads plate `MH 12 AB 1234` $\rightarrow$ calls `POST /api/access/anpr-verify`.
    - If active booking exists, backend triggers barrier gate relay (ESP32/Raspberry Pi) to open automatically.

---

### 2.4. Advanced Parking Operations & Inventory Controls
* **Interactive Slot Matrix Visualizer**:
  - Displays actual bay grid (e.g. *Basement 1: Bay A-01 to A-24*).
  - Color-coded: Green (Available), Red (Occupied), Blue (Your Spot), Yellow (Reserved).
* **Dynamic Surge Pricing & Schedules**:
  - Hourly, overnight, weekend, and holiday rate multipliers.
  - Daily/Monthly recurring subscription passes for corporate commuters.
* **Overstay Penalties & Extension Flow**:
  - One-tap "Extend Session" from active booking sheet if the slot has no immediate next reservation.
  - Automated penalty surcharge calculation for unauthorized overstays.

---

### 2.5. Enterprise Security, Privacy & Compliance (DPDP Act 2023)
* **Phone Number Proxying / Number Masking**:
  - Seekers and hosts never see each other's true personal mobile numbers.
  - In-app calling via WebRTC or masked telephony bridge (Exotel / Twilio / Knowlarity).
* **Redis-Backed Rate Limiting**:
  - SMS OTP route: Max 3 OTP requests per phone per 15 minutes (mitigates SMS billing exhaustion).
  - Auth login route: Max 5 failed attempts per IP before temporary lockout (mitigates credential stuffing).
* **Zod Input Validation**:
  - Strict type checking, regex normalization, and XSS sanitization on all inbound JSON payloads.
* **JWT Token Rotation with Refresh Tokens**:
  - Short-lived Access Token (15 minutes).
  - Secure, HTTP-only, rotating Refresh Token (30 days) stored in encrypted device storage.

---

## 3. Features to REMOVE or PRUNE

| Component / Feature | Action | Rationale |
| :--- | :--- | :--- |
| **Unauthenticated Admin Route Access** | **Remove immediately** | Lines like `// Skipping authenticate middleware for local dev` in `admin.routes.ts` must be replaced with strict `authenticate` and `requireRole(Role.ADMIN)`. |
| **Mock Payment Simulator (`mockPaymentSuccess`)** | **Prune / Flag for Test Mode** | Segregate mock payment endpoints behind strict `NODE_ENV === 'test'` guards so production binaries cannot trigger fake payments. |
| **Monolithic `UserStateService`** | **Decompose** | Split the 600-line monolithic ChangeNotifier into focused domain stores: `AuthBloc`, `VehicleBloc`, `ProviderFacilityBloc`, and `BookingBloc`. |
| **Hardcoded Defaults & Fallbacks** | **Remove** | Strip out fallback strings like `'host@parksync.in'` or hardcoded demo vehicle lists in favor of database-driven user preferences. |
| **Client-Side Sensitive Computations** | **Shift to Backend** | Pricing calculations, platform commissions, and duration billings must be calculated strictly on the backend to prevent client tampering. |

---

## 4. Architectural Modifications & System Blueprint

```
┌────────────────────────────────────────────────────────────────────────┐
│                          CLIENT APPLICATIONS                           │
│  Flutter Mobile (Android / iOS)    │    Flutter Web / Admin Portal     │
└───────────────────┬────────────────────────────────┬───────────────────┘
                    │ HTTPS / WSS                    │ HTTPS / WSS
┌───────────────────▼────────────────────────────────▼───────────────────┐
│                    NGINX REVERSE PROXY & CLOUDFLARE                    │
│   SSL Termination • DDoS Shield • Geo-IP Routing • Rate Limiting       │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │
┌───────────────────────────────────▼────────────────────────────────────┐
│                    NODE.JS / EXPRESS ENTERPRISE CORE                   │
│  ┌───────────────────┐ ┌───────────────────┐ ┌──────────────────────┐  │
│  │   Auth & RBAC     │ │  Booking & Escrow │ │  Socket.io Realtime  │  │
│  │  (JWT + Refresh)  │ │  (Razorpay / UPI) │ │  (Events & Dispatch) │  │
│  └─────────┬─────────┘ └─────────┬─────────┘ └──────────┬───────────┘  │
│  ┌─────────▼─────────┐ ┌─────────▼─────────┐ ┌──────────▼───────────┐  │
│  │   Zod Validator   │ │   Notification    │ │  Access Control / IoT│  │
│  │    Middleware     │ │   (FCM Service)   │ │  (ANPR & QR Verify)  │  │
│  └───────────────────┘ └───────────────────┘ └──────────────────────┘  │
└───────────────────┬────────────────────────────────┬───────────────────┘
                    │                                │
┌───────────────────▼──────────────┐   ┌─────────────▼───────────────────┐
│       POSTGRESQL 16 + POSTGIS    │   │         REDIS CLUSTER           │
│  Spatial Index (GIST location)   │   │  Session Cache • Rate Limiting  │
│  Prisma ORM with Read Replicas   │   │  Geospatial Cache • Pub/Sub     │
└──────────────────────────────────┘   └─────────────────────────────────┘
```

---

## 5. Phased Implementation Roadmap

```mermaid
flowchart LR
    P1["Phase 1: Security & Engine Hardening"] --> P2["Phase 2: Payments & Real-time WebSockets"]
    P2 --> P3["Phase 3: IoT Gates & Hardware Integration"]
    P3 --> P4["Phase 4: Cloud Deploy & Store Launch"]
```

### Phase 1: Security, Validation & Engine Hardening (Weeks 1–2)
1. Implement **Zod Validation Middleware** across all backend routes.
2. Introduce **Refresh Token Rotation** and secure token revocation storage.
3. Enforce **RBAC Middleware** (`requireRole(Role.ADMIN)`) on all admin and verification endpoints.
4. Add **Redis Rate-Limiter** on `/api/auth/send-otp` and `/api/auth/login-password`.
5. Add **Database Indexes** on `ParkingSpace(providerId, status)`, `Booking(userId, status)`, and PostGIS spatial GIST index.

### Phase 2: Live Payments, Escrow & Real-Time Sync (Weeks 3–4)
1. Integrate **Razorpay / Cashfree SDK** for UPI intent and cards.
2. Build **Webhook Verification** (`/api/payments/webhook`) for idempotent payment settlement.
3. Configure **Socket.io Gateway** in backend and mobile for real-time booking alerts.
4. Set up **Firebase Cloud Messaging (FCM)** for background push notifications.
5. Create **Automated Payout Engine** for host wallet disbursements.

### Phase 3: Access Control, Dynamic QR & Navigation (Weeks 5–6)
1. Implement **TOTP-based Dynamic QR Gate Pass** with offline verification capability.
2. Build **Geofenced Check-in / Check-out** using background geolocator triggers.
3. Integrate **Turn-by-Turn Navigation** launch hooks (Google Maps, Apple Maps, Waze).
4. Add **ANPR Camera Webhook** for automated barrier opening in commercial parking facilities.

### Phase 4: DevOps, Cloud Deployment & App Store Readiness (Weeks 7–8)
1. Write **Multi-Stage Production Dockerfiles** for backend and web.
2. Configure **NGINX Reverse Proxy** with Let's Encrypt SSL and HTTP/2.
3. Set up **CI/CD Pipeline** (GitHub Actions) for automated testing, linting, and Docker container builds.
4. Deploy to **AWS (ECS Fargate + RDS Postgres + ElastiCache Redis)** or **GCP (Cloud Run + Cloud SQL)**.
5. Configure **Sentry APM** for backend and Flutter crash reporting.
6. Prepare Android App Bundle (`.aab`) and iOS (`.ipa`) with proper app store metadata and privacy disclosures.

---

## 6. Technical Debt & Immediate Code Modifications Checklist

| Layer | File / Area | Immediate Modification |
| :--- | :--- | :--- |
| **Backend** | `backend/src/middleware/auth.middleware.ts` | Add `requireRole(roles: Role[])` guard middleware. |
| **Backend** | `backend/src/modules/admin/admin.routes.ts` | Attach `authenticate` and `requireRole([Role.ADMIN])`. |
| **Backend** | `backend/src/modules/auth/auth.routes.ts` | Attach `rateLimiter` (max 3 attempts / 15m) on `send-otp`. |
| **Backend** | `backend/prisma/schema.prisma` | Add `@@index([latitude, longitude])`, `@@index([status])`, and `AuditLog` table. |
| **Backend** | `backend/src/index.ts` | Add centralized error handling middleware and graceful shutdown hooks (`SIGTERM`, `SIGINT`). |
| **Mobile** | `mobile/lib/core/api_client.dart` | Implement auto-refresh interceptor for expired JWT tokens. |
| **Mobile** | `mobile/lib/core/user_state_service.dart` | Decouple vehicle, facility, and auth logic into dedicated repositories. |
| **Mobile** | `mobile/lib/features/bookings/` | Implement dynamic QR animation for active gate tickets. |
