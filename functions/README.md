# CrisisLink Cloud Functions

## Setup

1. Install dependencies:
   npm install

2. Set Gemini API key as a Firebase Secret (never hardcode keys):
   firebase functions:secrets:set GEMINI_API_KEY

3. Deploy functions:
   firebase deploy --only functions

## Implemented Callable Functions

1. findNearbyVenues
2. createAlert
3. acknowledgeAlert
4. resolveAlert
5. joinVenue
6. approveStaff

## Important Behavior Guarantees

- `createAlert` writes to Firestore first, then Realtime Database, then sends FCM.
- Gemini API is called only from backend functions using `GEMINI_API_KEY` secret.
- Active alerts live in Realtime Database; resolution removes them from Realtime DB.
- Incident history remains in Firestore.
