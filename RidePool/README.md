# RidePool

**School carpooling, made simple.**

RidePool is an iOS app that connects students and staff at the same school around shared events — making it easy to find or offer rides, earn credits, and reduce the number of cars on the road for school events.

---

## Features

### Authentication
- Sign in or create an account using your school email address (.edu or .k12 domains)
- Non-school emails are blocked with a clear message: *"Sorry, this platform is for students and staff members only"*
- Accounts are backed by Firebase Authentication and Firestore

### Roles
During sign-up, every user picks one of three roles:

| Role | Can post events? | Description |
|---|---|---|
| **Student** | No | Browse events, request and offer rides |
| **Staff / Faculty** | Yes | Post and manage school events |
| **Student Rep / Club Organizer** | Yes | Post events on behalf of clubs or organizations |

### Home Feed
- Browse upcoming school events in a clean card layout
- See event name, date, location, and colour-coded category tags
- Quick-tap any event to view full details

### Event Details & Rides
- View the full event description and date
- See all available ride offers from other users
- Request a seat in someone's car with one tap
- Register yourself as a driver and set the number of available seats and a note for riders

### Notifications
- Receive ride requests when another user wants a seat in your car
- Accept or decline requests directly from the notifications tab
- Accepting a request awards you credits

### My Rides
- View all your upcoming drives (as a driver) and outgoing ride requests (as a passenger)
- Track the status of each request — Pending, Accepted, or Declined

### Credits & Rewards Shop
- Earn credits every time you accept a rider
- Spend credits in the Rewards Shop on items like school hoodies, gift cards, sticker packs, and more

### Profile
- View your name, school, year, role, and current credit balance
- Sign out from the profile tab

---

## Tech Stack

| Layer | Technology |
|---|---|
| UI | SwiftUI (iOS 17+) |
| Auth | Firebase Authentication (email/password) |
| Database | Cloud Firestore |
| Architecture | `@EnvironmentObject` / `ObservableObject` state management |

---

## Project Structure

```
RidePool/
├── RidePoolApp.swift       # App entry point, Firebase setup, auth gate
├── AuthService.swift       # Firebase Auth + Firestore wrapper, email validation
├── AppState.swift          # Global state (events, offers, requests, credits)
├── Models.swift            # Data models: RPUser, RPEvent, RideOffer, RideRequest, ShopItem
├── DesignSystem.swift      # Colours, typography, and reusable view modifiers
├── Components.swift        # Shared UI components (cards, avatars, badges)
├── ContentView.swift       # Root tab bar
├── HomeView.swift          # Upcoming events feed
├── EventDetailView.swift   # Event info + ride offers
├── CreateEventView.swift   # Post a new event (staff/rep only)
├── NotificationsView.swift # Incoming ride requests
├── MyRidesView.swift       # Your drives and ride requests
├── ShopView.swift          # Credits rewards shop
├── ProfileView.swift       # User profile and sign-out
├── LoginView.swift         # Sign-in screen
└── SignUpView.swift        # Registration flow with role picker
```

---

## Setup

### Prerequisites
- Xcode 15 or later
- An Apple Developer account (for running on a physical device)
- A Firebase project

### Firebase Configuration

1. Go to the [Firebase Console](https://console.firebase.google.com) and create a new project (or open an existing one).
2. Add an **iOS app** using your bundle identifier (e.g. `com.yourname.RidePool`).
3. Download the `GoogleService-Info.plist` file and add it to the `RidePool/RidePool/` folder in Xcode. Make sure it is named exactly `GoogleService-Info.plist`.
4. In the Firebase Console, enable **Authentication → Sign-in method → Email/Password**.
5. In the Firebase Console, create a **Firestore Database** in production or test mode.

### Firestore Security Rules (recommended starting point)

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid} {
      allow read, write: if request.auth.uid == uid;
    }
  }
}
```

### Running the App

1. Clone the repository.
2. Open `RidePool.xcodeproj` in Xcode.
3. Select your target device or simulator.
4. Press **⌘R** to build and run.

---

## Email Domain Policy

RidePool restricts sign-up and sign-in to school-affiliated email addresses:

- `*.edu` — US colleges and universities
- `*.k12.*` — US public K-12 school districts
- `*.k12.us` — alternate K-12 TLD

Any other domain will be shown the access-denied message and prevented from creating an account.

---

## Credits System

| Action | Credits Earned |
|---|---|
| Accepting a ride request | +10 credits |

Credits can be redeemed in the Rewards Shop for merchandise and gift cards.

---

## Contributing

This project is a school carpooling platform built with SwiftUI. Pull requests and issue reports are welcome. Please keep contributions focused on improving safety, accessibility, or the core carpooling experience.

---

## License

MIT License. See `LICENSE` for details.
