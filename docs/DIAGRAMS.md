# FairGo — University Submission Diagrams

## 1. System Architecture Diagram

```mermaid
flowchart TB
  subgraph Client["Flutter Mobile & Web Client (Riverpod + go_router)"]
    P["Passenger UI"]
    D["Driver UI + Earnings Chart"]
    A["Admin Console"]
    Chat["In-App Chat"]
  end

  subgraph OpenAPIs["Free Open APIs (Zero Billing)"]
    OSM["OpenStreetMap Tiles"]
    NOM["Nominatim Geocoding"]
    OSRM["OSRM Routing & ETA"]
  end

  subgraph Firebase["Firebase Spark Plan (No Cloud Functions)"]
    Auth["Firebase Auth (Email + Google)"]
    FS["Cloud Firestore (Offline Persistence + Transactions)"]
    Storage["Firebase Storage (Avatars & Driver Docs)"]
    FCM["Firebase Cloud Messaging"]
    Rules["Security Rules (firestore.rules / storage.rules)"]
  end

  Client --> OpenAPIs
  Client --> Auth
  Client --> FS
  Client --> Storage
  Client --> FCM
  Rules -.enforces.-> FS
  Rules -.enforces.-> Storage
```

## 2. Entity-Relationship / Data Model Diagram

```mermaid
erDiagram
  USERS ||--o{ RIDES : requests
  DRIVERS ||--o{ OFFERS : submits
  RIDES ||--o{ OFFERS : receives
  RIDES ||--o{ MESSAGES : contains
  RIDES ||--o{ RATINGS : generates
  RIDES ||--o{ SOS_EVENTS : logs
  USERS ||--o{ SAVED_PLACES : owns
  USERS ||--o{ WALLET_TRANSACTIONS : records

  USERS {
    string uid PK
    string email
    string name
    string phone
    string role
    double rating
    double walletBalancePkr
  }
  DRIVERS {
    string uid PK
    bool isOnline
    bool verified
    string verificationStatus
    string geohash
    double rating
  }
  RIDES {
    string id PK
    string passengerId FK
    string driverId FK
    string status
    string tripPin
    double suggestedFarePkr
    double proposedFarePkr
    double agreedFarePkr
  }
  OFFERS {
    string id PK
    string rideId FK
    string driverId FK
    double price
    int etaMinutes
    string status
    timestamp expiresAt
  }
  MESSAGES {
    string id PK
    string rideId FK
    string senderId
    string text
  }
  RATINGS {
    string id PK
    string rideId FK
    string fromUserId
    string toUserId
    int stars
  }
```

## 3. Use-Case Diagram

```mermaid
flowchart LR
  P((Passenger))
  D((Driver))
  A((Admin))

  P --> UC1["Propose Fair Fare"]
  P --> UC2["Compare & Accept Offers"]
  P --> UC3["Live Track & Share Trip / SOS"]
  P --> UC4["Chat, Rate, Wallet & History"]

  D --> UC5["Upload Docs & Go Online"]
  D --> UC6["Browse Nearby Requests"]
  D --> UC7["Accept or Counter-Offer"]
  D --> UC8["Verify Trip PIN & Complete Ride"]
  D --> UC9["View Weekly Earnings Chart"]

  A --> UC10["Approve / Reject Drivers"]
  A --> UC11["Monitor Rides & SOS Events"]
  A --> UC12["Configure Pricing Rules"]
```

## 4. Ride Negotiation Sequence Diagram

```mermaid
sequenceDiagram
  participant P as Passenger App
  participant FS as Firestore (Transactions)
  participant D1 as Driver 1 App
  participant D2 as Driver 2 App

  P->>FS: Create Ride (status: requested, proposedFare: PKR 300)
  FS-->>D1: Real-time stream notifies nearby request
  FS-->>D2: Real-time stream notifies nearby request
  D1->>FS: Submit Offer (PKR 320, ETA 4m, expires 60s)
  D2->>FS: Submit Offer (PKR 300, ETA 6m, expires 60s)
  FS-->>P: Live offers stream + Fair Price Meter
  P->>FS: Transaction: acceptOffer(D2)
  Note over FS: Atomically lock ride=accepted,<br/>assign D2, decline D1's offer
  FS-->>D2: Ride assigned + Trip PIN generated
  FS-->>D1: Offer declined (no race condition)
  D2->>FS: Update status: arriving -> verify PIN -> inProgress -> completed
  P->>FS: Submit immutable Rating + tags
```
