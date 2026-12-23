# Firebase setup

MobiMind AI uses a **dedicated Firebase project and its own `(default)` Cloud Firestore database**. It does not read from or write to any other app's project or database.

## Project facts

| Item | Value |
| --- | --- |
| Firebase project ID | `mobimind-ai` |
| Display name | MobiMind AI |
| Project number | `151263336461` |
| Firestore database | `(default)` — Native mode, `asia-south1`, Standard edition, free tier |
| Android app | `in.m2hwebsolution.mobimind` — `1:151263336461:android:ae3b4a0a0ea75f222e1d44` |
| iOS app | `in.m2hwebsolution.mobimind` — `1:151263336461:ios:a93fcac27c3083362e1d44` |
| Android debug SHA-1 | `70:0C:2B:3F:1A:35:F9:3A:61:14:C5:EA:0E:E8:95:A2:77:23:C9:E7` |
| Android release SHA-1 | `53:A6:36:C8:53:F2:8F:EE:F0:27:C3:6B:FC:D4:B4:0B:1A:1B:7F:00` |
| Android release SHA-256 | `A7:AF:9A:D3:93:65:D3:C2:E8:12:35:49:35:27:22:CF:17:76:29:13:8D:3E:C1:FE:F4:45:BF:01:15:67:F4:53` |
| Release OAuth client (`client_type: 1`) | `151263336461-do9e0g0tm829h86aclbo8i8tpdmlvs3d.apps.googleusercontent.com` |
| Debug OAuth client (`client_type: 1`) | `151263336461-6nft8oq0jv1a4hg9b44ggrv555obuk9a.apps.googleusercontent.com` |
| Web / Server OAuth client (`client_type: 3`) | `151263336461-jns1ukumdiuqluhv5bp13antk3a6k215.apps.googleusercontent.com` |
| iOS OAuth client (`client_type: 2`) | `151263336461-4ikr8badl0qjtkhrbab21ubegt39nf75.apps.googleusercontent.com` |
| API key (Android) | stored in `android/app/google-services.json` |
| API key (iOS) | stored in `ios/Runner/GoogleService-Info.plist` |

Local files wired to this project (git-ignored to avoid secret-scanning alerts — redacted templates live alongside as `*.example`):

- `android/app/google-services.json` (download with `firebase apps:sdkconfig ANDROID --project mobimind-ai` or copy from `android/app/google-services.json.example`)
- `ios/Runner/GoogleService-Info.plist` (download with `firebase apps:sdkconfig IOS --project mobimind-ai` or copy from `ios/Runner/GoogleService-Info.plist.example`)
- `firebase.json`, `.firebaserc` (`default` → `mobimind-ai`)
- `firebase/firestore.rules`, `firebase/firestore.indexes.json`
- `lib/application/environment.dart` → `mobiMindFirestoreDatabaseId = '(default)'`

> **API key hardening:** Firebase mobile client API keys identify the project rather than granting admin access, and Firestore is enforced by owner-only security rules. Even so, keep these files out of git, restrict the Android key to package `in.m2hwebsolution.mobimind` + SHA-1 fingerprints and the iOS key to bundle ID `in.m2hwebsolution.mobimind` in **Google Cloud Console → APIs & Services → Credentials**, limit both keys to the Firebase APIs actually used, and enable **Firebase App Check** before wide public rollout.

The app opens Firestore explicitly against that database:

```dart
final firestore = FirebaseFirestore.instanceFor(
  app: app,
  databaseId: mobiMindFirestoreDatabaseId, // '(default)' for mobimind-ai
);
```

## No shared project or fallback database

MobiMind AI targets only its own project and database. `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`, `firebase.json`, `.firebaserc`, `lib/application/environment.dart`, `lib/data/auth/auth_service.dart` and `ios/Runner/Info.plist` were generated or written for `mobimind-ai` / `(default)`. No client ID, API key, database name or config from any other project remains in the source tree, and there is no fallback database ID, fallback project or shared rules file.

## Firestore security rules

`firebase/firestore.rules` is owner-only and deny-by-default:

```
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      function isOwner() { return request.auth != null && request.auth.uid == userId; }
      function validProfile() {
        return request.resource.data.keys().hasOnly([
          'displayName', 'email', 'photoURL', 'createdAt', 'lastLoginAt', 'syncEnabled'
        ])
        && request.resource.data.email is string
        && request.resource.data.email == request.auth.token.email;
      }
      allow read: if isOwner();
      allow create, update: if isOwner() && validProfile();
      allow delete: if isOwner();
      match /{document=**} { allow read, create, update, delete: if isOwner(); }
    }
    match /{document=**} { allow read, write: if false; }
  }
}
```

Data model written by `lib/data/sync/sync_service.dart`:

```
users/{uid}                                         profile (displayName, email, photoURL, lastLoginAt, syncEnabled)
users/{uid}/conversations/{conversationId}          conversation metadata + LWW updatedAt / deletedAt tombstones
users/{uid}/conversations/{cid}/messages/{messageId} message content, role, timestamps, tombstones
```

Model binaries are **never** stored in Firestore.

### Indexes

`firebase/firestore.indexes.json` is intentionally empty. The sync queries only use single-field range filters (`where('updatedAt', isGreaterThan: lastPulledAt)`) on `conversations` and on the `messages` subcollection; Firestore serves them with automatic single-field indexes. Attempting to add the earlier `updatedAt DESC + __name__ DESC` composite index returns HTTP 400 “this index is not necessary”.

### Deploying rule/index changes

```powershell
node "C:\Users\m2h\AppData\Roaming\npm\node_modules\firebase-tools\lib\bin\firebase.js" deploy --only firestore:rules,firestore:indexes --project mobimind-ai --non-interactive
```

Expected output ends with `+ firestore: released rules firebase/firestore.rules to cloud.firestore` and `+ firebase: deployed indexes ... for (default) database`.

## Authentication status (live)

Firebase Authentication and Google OAuth clients are initialized and configured on `mobimind-ai`:

- **Web / Server OAuth client (`client_type: 3`)**: `151263336461-jns1ukumdiuqluhv5bp13antk3a6k215.apps.googleusercontent.com` (included in `android/app/google-services.json` and used as the default for `kGoogleServerClientId` in `lib/data/auth/auth_service.dart`, still overridable via `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`).
- **iOS OAuth client (`client_type: 2`)**: `151263336461-4ikr8badl0qjtkhrbab21ubegt39nf75.apps.googleusercontent.com` (configured in `ios/Runner/GoogleService-Info.plist` and `ios/Runner/Info.plist` with `GIDClientID`, `GIDServerClientID`, and the reversed URL scheme).
- **Authorized domains**: `localhost`, `mobimind-ai.firebaseapp.com`, `mobimind-ai.web.app`.
- **Android SHA-1 / SHA-256 fingerprints registered**: debug SHA-1 (`70:0C:2B:3F:1A:35:F9:3A:61:14:C5:EA:0E:E8:95:A2:77:23:C9:E7`), release SHA-1 (`53:A6:36:C8:53:F2:8F:EE:F0:27:C3:6B:FC:D4:B4:0B:1A:1B:7F:00`), and release SHA-256 (`A7:AF:9A:D3:93:65:D3:C2:E8:12:35:49:35:27:22:CF:17:76:29:13:8D:3E:C1:FE:F4:45:BF:01:15:67:F4:53`). Both `client_type: 1` Android OAuth clients are live in `android/app/google-services.json`.
- **Android R8/ProGuard**: `androidx.credentials.**` and `com.google.android.libraries.identity.googleid.**` keep rules are configured in `android/app/proguard-rules.pro`.

Ensure both **Email/Password** and **Google** sign-in providers remain enabled under **Firebase Console → `mobimind-ai` → Build → Authentication → Sign-in method**.

## Offline behavior when Firebase is unavailable

`buildEnvironment()` wraps Firebase initialization in a `try/catch`. If it fails (no Google Play services, misconfigured build, emulator without Play services, etc.):

- `AppEnvironment.firebaseWarning` records a short reason and `accountsAvailable` becomes `false`.
- The Sign-in screen shows the warning and a **Continue offline** button.
- Account screen shows the same warning and a **Back to chat** button.
- Chat, model management, downloads and settings work without Firebase.

## Sync semantics (once Auth is enabled)

- Sync is opt-in per device: sign in → Account → enable sync.
- Last-write-wins on `updatedAt` with soft-delete tombstones (`deletedAt`). Client-generated IDs prevent duplicates.
- Pull uses incremental `updatedAt` watermarks stored in `lastPulledAt`.
- Signing out disables sync but keeps local chats.
- Deleting the account: remote delete of the owner's Firestore documents → `deleteAuthAccount()` (may report `requires-recent-login`) → wipe local chat data and sync state. Installed model files are kept.

## Firestore rule test checklist (after Auth is enabled)

Use the Firestore Rules Playground or the emulator to confirm:

- Owner can read/write `users/{uid}` and nested conversations/messages.
- Another signed-in user is denied.
- An unauthenticated client is denied.
- Writing a profile document with extra fields or a different `email` is denied.
- Any path outside `/users/{userId}` (e.g. `/users2/...`) is denied.
