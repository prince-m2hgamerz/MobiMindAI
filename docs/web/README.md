# Hosted Legal & Deletion Pages

Google Play requires **public HTTPS URLs** for both:
1. **Privacy Policy** (`PRIVACY_POLICY.md` at the repo root)
2. **Account / Data Deletion** (`docs/web/delete-account.html`)

## Before publishing `delete-account.html`
1. Open `docs/web/delete-account.html` and replace the placeholder support-email text with your real Play Console developer support email address.
2. Host it over HTTPS using **Firebase Hosting** (in the dedicated `mobimind-ai` project), **GitHub Pages**, or your domain `m2hwebsolution.in`:
   - Example with Firebase Hosting:
     ```powershell
     firebase hosting:sites:list --project mobimind-ai
     ```
     Copy `delete-account.html` (and an HTML copy of `PRIVACY_POLICY.md`) into your hosting `public/` folder, add a `"hosting"` section in `firebase.json`, and run:
     ```powershell
     firebase deploy --only hosting --project mobimind-ai
     ```
3. Paste the live HTTPS URLs into **Google Play Console**:
   - **Policy & programs → App content → Privacy policy**
   - **Policy & programs → App content → Data safety → Delete account URL**
