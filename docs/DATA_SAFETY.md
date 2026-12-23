# Google Play Data safety guide

Use this as the answer key for **Play Console → App content → Data safety**. It matches the current code and the in-app privacy policy. Re-check it whenever features change.

## Overview answers

| Question | Answer | Why |
| --- | --- | --- |
| Does your app collect or share any of the required user data types? | **Yes** — but only via the optional account/sync feature, and only when the user signs in and enables sync. | Local-only usage requires no account and uploads nothing. |
| Is all of the user data collected by your app encrypted in transit? | **Yes** | HTTPS/TLS only (`usesCleartextTraffic=false`); Firebase SDKs use TLS. |
| Do you provide a way for users to request that their data is deleted? | **Yes** | In-app **Account → Delete account** removes Firestore data and the Auth user; local chats can be deleted individually or all at once. |
| Is any of the collected data shared with third parties? | **No** (Google Firebase is a service provider processing data on our behalf; it is not "shared" for advertising or analytics). | No ads/analytics SDKs, no data sales. |

## Data types

Declare these data types as **Collected** and **optional** (users can use the app fully without signing in). Purposes: **App functionality** and **Account management**. Do not mark any as shared.

| Category | Data type | Collected? | Purpose | Notes |
| --- | --- | --- | --- | --- |
| Personal info | Email address | Yes (optional) | App functionality, Account management | Firebase Auth password or Google Sign-In; also written to `users/{uid}.email` when sync is enabled. |
| Personal info | Name | Yes (optional) | App functionality, Account management | Display name from account/Google, written to profile on sync. |
| Personal info | User IDs | Yes (optional) | App functionality, Account management | Firebase Auth UID. |
| Photos and videos | Photos | No on device; the Google account photo URL (if present) is stored as text in the optional profile. If the form treats "Photos" strictly, declare **Photos: collected (optional, App functionality)** only if you keep the photo URL; otherwise omit. The app never reads device photos or uploads images. | — | Profile field `photoURL` is a string URL, not an uploaded photo. |
| Messages | Other in-app messages | Yes (optional) | App functionality | Conversations and message text, only when cloud sync is enabled. |
| App activity | Other user-generated content | Yes (optional) | App functionality | Chat titles, timestamps, soft-delete markers synced to Firestore. |
| App info and performance | Diagnostics / Crash logs | No | — | No crash-reporting SDK. |
| Device or other IDs | Device or other IDs | No | — | No advertising ID (`AD_ID` permission is absent). Firebase installations may use app-instance identifiers internally as a processor for Auth/Firestore; declare only if Play's Data safety form or SDK guidance requires it for the Firebase versions you ship. |
| Location, Contacts, Financial info, Health, Web browsing, Call/SMS logs, Files | — | No | — | No permissions or code paths access these. |

## Data usage and handling details

- **Encrypted in transit:** yes.
- **Deletion mechanism:** in-app account deletion plus email contact shown on the Play listing. Users can delete local chats in Chat history; account deletion removes synced documents from the `(default)` Firestore database in `mobimind-ai`, deletes the Firebase Auth user, clears local chat tables and sync state.
- **Data retention:** local data stays until deleted or the app is uninstalled. Synced data stays until deleted by the user or the account is deleted.
- **No data sold.**
- **No ads or ad personalization.**
- **No tracking across apps/websites.**

## Play Console declarations that must match

- **Ads:** No ads.
- **App access:** All functionality is available without special access. Reviewers can tap **Continue offline** on the sign-in screen to use the app without credentials. If you want reviewers to test account features (Email/Password and Google Sign-In are live on `mobimind-ai`), provide a dedicated test account in App access instructions.
- **Generative AI disclosure:** On-device open-weight models (`llama.cpp`); in-app disclaimer appears beneath the chat composer and in Model details / About, with guidance to switch models or report unexpected outputs via the Play listing.
- **Content rating:** No user-to-user public content; chat is private/on-device (optional private sync). No violence, sexual content, gambling, etc.
- **Target audience:** 13+ / adults (not designed for children).
- **News app:** No.
- **Government app:** No.
- **Health:** No health features.
- **Financial features:** No.
- **Data deletion URL:** optional when in-app deletion exists; add the hosted privacy policy URL and contact email.

## Permissions cross-check

Only these permissions are merged into the release manifest (see `docs/ANDROID_PERMISSIONS.md`): `INTERNET`, `ACCESS_NETWORK_STATE`, plus library-merged `USE_BIOMETRIC`, `USE_FINGERPRINT`, `com.google.android.providers.gsf.permission.READ_GSERVICES`, and the app's own `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. None request location, storage, camera, microphone, contacts or advertising ID.
