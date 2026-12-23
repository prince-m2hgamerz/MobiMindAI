# MobiMind AI Privacy Policy

**Effective date:** 23 December 2026
**App:** MobiMind AI (`in.m2hwebsolution.mobimind`) for Android and iOS
**Publisher:** M2H Web Solution ("we", "us")

MobiMind AI is an offline-first AI chat app. The short version: your conversations are processed and stored on your device, and we do not collect, sell or share your personal data. An account and cloud sync are optional features you explicitly turn on.

> This document mirrors the policy shown in the app under **Settings → Privacy policy** (and `/privacy`). If you host this policy for Google Play, publish it at a public HTTPS URL and add that URL to the Play Console listing.

## 1. Information stored on your device

Everything you create in MobiMind AI is kept in a private SQLite database inside the app's storage on your device:

- Conversations, message text, timestamps, the model used and the system prompt.
- App settings: theme, generation parameters, selected model and sync preference.
- Metadata about installed models (name, size, checksum, install time).
- Download records and partly downloaded model files.

This local data stays on your device unless you enable cloud sync. You can delete chats at any time from Chat history, and deleting a model removes its file.

## 2. Information we do NOT collect

- No analytics, crash-reporting or advertising SDKs.
- No advertising identifiers, device fingerprints or location data.
- No push notifications or Firebase Cloud Messaging tokens.
- No prompts, replies, chat history or model interactions are sent to any AI cloud service — there is no cloud AI fallback. All inference runs on your device. Chats are only uploaded if you explicitly enable cloud sync or submit a response report.
- No contact lists, photos, microphone, camera or other sensitive permissions.

## 3. When MobiMind uses the internet

- **Model downloads:** when you choose to download a model, the app connects over HTTPS to `huggingface.co`. Hugging Face, as the file host, receives your IP address and standard request headers under its own privacy policy. We do not operate or proxy the download server.
- **Optional account:** if you sign in, the app connects to Google Firebase services (Firebase Authentication and Cloud Firestore) in the dedicated `mobimind-ai` Firebase project. No other app shares that project or its `(default)` Firestore database.
- **Optional response reports:** when you tap the flag icon on an AI reply and submit a report, the reason, optional note, model ID, and (only if checked) a short snippet of that reply are sent to the write-only Cloud Firestore `content_reports` inbox so we can review safety issues.
- **External links:** tapping a license or repository link opens your browser; the destination site's privacy policy applies.

Chatting with an installed model, browsing your history and changing settings work entirely without internet access.

## 4. Optional account and cloud sync

You can use MobiMind AI without an account. If you choose to sign in — with an email address and password or with Google Sign-In — Google Firebase Authentication processes your email address, display name (if provided), profile photo URL (if provided by Google) and a user identifier (UID) to create and secure your account.

If you turn on cloud sync, the app writes the following to Cloud Firestore under `users/{your UID}`:

- Profile: display name, email address, photo URL (if any), account creation and last sign-in timestamps, and the sync flag.
- Conversations and messages: chat title, model identifier, timestamps, message text, role and soft-delete markers.

Security rules restrict every document under `users/{your UID}` so only your authenticated account can read or write it. Sync uses last-write-wins. Synced data is encrypted in transit (TLS) and at rest by Google Cloud, **not end-to-end encrypted**. Installed models, partial downloads and app settings are never uploaded.

We do not use account data for advertising, profiling or any purpose other than providing sign-in and sync. Google processes this data as our service provider under the Google Privacy Policy.

## 5. Deleting your data and account

- **Local chats:** delete one chat, or all chats from Chat history. Uninstalling the app removes all local data, including downloaded models.
- **Cloud data:** turn off cloud sync at any time in Account. Turning it off stops uploading and downloading; existing cloud copies stay until you delete them (for example by deleting the account or individual chats while sync is on).
- **Account deletion:** use **Delete account** in the Account screen. The app deletes your synced Firestore data, deletes the Firebase Authentication account, then clears local chats and sync settings. Installed models remain on the device.
- If deletion asks you to sign in again, sign out and back in, then retry. You can also request deletion online at [https://mobimind.m2hwebsolution.in/delete-account](https://mobimind.m2hwebsolution.in/delete-account) or by emailing `help@m2hwebsolution.in`.

## 6. Sharing and retention

We do not sell your personal data and do not share it with third parties for marketing. Data is shared only with the infrastructure providers needed to run the optional online features you choose to use: Google Firebase (sign-in and sync) and Hugging Face (model file hosting).

Local data is kept on your device until you delete it or uninstall the app. Synced data is kept until you turn off and clear it or delete your account. Download records are removed when you clear finished downloads or delete the model.

## 7. Security

- Model downloads are restricted to allowlisted HTTPS URLs on `huggingface.co` and are verified with a SHA-256 checksum before use.
- Firestore access is restricted to the signed-in owner by deployed security rules; all other paths are denied.
- Data in transit uses HTTPS/TLS.
- No method of storage or transmission is completely secure; use a screen lock and keep your account password private.

## 8. Children

MobiMind AI is not directed to children under 13 (or the minimum age required in your country). We do not knowingly collect personal information from children. If you believe a child has created an account, contact us so we can delete it.

## 9. Your choices and rights

- Use the app fully offline without any account or network connection.
- Sign out or turn off cloud sync at any time without losing local chats.
- Delete individual chats, all local chats, synced data and your account from inside the app.
- Depending on your jurisdiction (for example under GDPR or India's DPDP Act), you may have additional rights to access, correct or erase your data. Contact us using the details below.

## 10. Changes to this policy

We may update this policy when features change. The updated version will appear in the app with a new effective date, and material changes will be reflected on the Google Play listing and our hosted policy.

## 11. Contact

MobiMind AI is developed by M2H Web Solution. For privacy questions or data deletion requests, email **help@m2hwebsolution.in** or visit `https://mobimind.m2hwebsolution.in/support`.
