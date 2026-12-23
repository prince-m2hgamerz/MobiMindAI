# MobiMind AI Privacy Policy

**Effective date:** 23 December 2026

This is the documentation copy of the policy. The canonical document for hosting is `../PRIVACY_POLICY.md` at the repository root; the same text is rendered in the app at **Settings → Privacy policy** (`/privacy`, `lib/presentation/screens/privacy_policy_screen.dart`).

## Summary

- Offline by default: chats, settings, installed models and download records stay in the app's private storage on the device.
- No analytics, ads, crash-reporting, tracking, FCM tokens or cloud AI calls.
- The only network use is (a) user-initiated model downloads from `huggingface.co` over HTTPS and (b) optional Firebase Authentication + Cloud Firestore sync in the dedicated `mobimind-ai` project.
- If you sign in and enable sync, the app stores display name, email, optional photo URL, timestamps, conversations and messages under `users/{your UID}`; Firestore rules allow only the owning account to read or write.
- **Delete account** removes synced Firestore documents, deletes the Firebase Auth user, then wipes local chats and sync state; installed models stay on the device.
- No personal data is sold or shared for marketing. Google Firebase and Hugging Face are the only infrastructure providers used by the online features.

See `../PRIVACY_POLICY.md` for the full policy text (sections 1–11 identical to the in-app screen).
