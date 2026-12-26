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
| **Staff / Faculty** | After approval | Post and manage school events |
| **Student Rep / Club Organizer** | After approval | Post events on behalf of clubs or organizations |

### Home Feed
- Your next ride fills the top of the screen: the event's photo, who is driving, and the route there
- Below it, the next four events. "See all events" opens the full list, with search and filters
- Each event's photo is chosen from its name and kind

### Event Details & Rides
- View the full event description and date
- See the cars that still have room, pick one, and slide to ask for a seat (or tap twice)
- The route line is dashed while you wait and solid once the driver says yes
- Add the event to your calendar
- Register yourself as a driver and set the number of available seats and a note for riders

### Inbox
- Accept or decline people who want a seat in your car
- See what drivers answered when you asked
- Accepting a request awards you credits

### My Rides
- Your next ride with its route, then the ones after it, as a driver or a passenger
- Past rides are behind a button

### Credits & Rewards Shop
- Earn credits every time you accept a rider
- Spend credits in the Rewards Shop on items like school hoodies, gift cards, sticker packs, and more

### Profile
- View your name, school and year, and how many people you've driven
- Sign out from the profile tab

---

## Tech Stack

| Layer | Technology |
|---|---|
| UI | SwiftUI (iOS 26.4+) |
| Auth | Firebase Authentication (email/password, Google) |
| Database | Cloud Firestore |
| Architecture | `@EnvironmentObject` / `ObservableObject` state management |

---

## Project Structure

```
RidePool/
├── RidePoolApp.swift       # App entry point, Firebase setup, auth gate
├── Demo.swift              # Local testing against the demo on your Mac
├── AuthService.swift       # Firebase Auth + Firestore wrapper, email validation
├── AppState.swift          # Global state (events, offers, requests, credits)
├── Models.swift            # Data models: RPUser, RPEvent, RideOffer, RideRequest, ShopItem
├── DesignSystem.swift      # Colours, buttons, toast, and shared text styles
├── Components.swift        # Shared UI components (photos, event rows, fields)
├── RouteView.swift         # The route line, the seat dots and the logo mark
├── SlideToConfirm.swift    # Slide to ask for a seat or spend credits
├── MatchingService.swift   # Puts the best ride offers first
├── ContentView.swift       # Root tab bar
├── HomeView.swift          # Upcoming events feed
├── EventDetailView.swift   # Event info + ride offers
├── CreateEventView.swift   # Post a new event (staff/rep only)
├── InboxView.swift         # Ride requests to answer, and updates on yours
├── MyRidesView.swift       # Your drives and ride requests
├── ShopView.swift          # Credits rewards shop
├── ProfileView.swift       # User profile and sign-out
├── LoginView.swift         # Sign-in screen
├── OnboardingView.swift    # School, year and role after signing in with Google
└── SignUpView.swift        # Registration flow with role picker
```

---

## Testing with the demo

The demo is a made-up school that runs only on your Mac, with six test accounts. It never touches the live project.

1. In the `web` folder, start the demo and leave it running (needs Node and Java):
   `npx firebase-tools@16.0.1 emulators:exec --project project-ridepool --only auth,firestore "node dev/start.mjs"`
2. In Xcode, pick the **RidePool Demo** scheme and run it on a simulator, or on an iPhone plugged in with a cable.
3. On an iPhone, tap **Allow** when it asks to find devices on local networks.

The test accounts are at the top of the sign-in screen. The plain **RidePool** scheme uses the live project, so they don't appear there.

---

## Photos

Event and reward photos are from [Unsplash](https://unsplash.com/license), free to use in apps without attribution. The website uses the same set.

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

## License

MIT License. See `LICENSE` for details.
